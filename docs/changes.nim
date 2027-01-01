## Not a page: every pull request merged into `main`, read from git's history, for the page Changelog (changelog.nim). Nothing is
## written by hand and nothing can be forgotten: a merged pull request is a commit whose subject ends with its number, `(#412)`, or a merge
## commit. Its release is the first tag that holds it, and its kind follows from the files it changed. A commit that went to `main`
## without a pull request is in the list too, with its hash in place of a number.
##
## `docs/data/changelog.json` corrects what git cannot say: `titles` for a pull request whose title is missing or not clear, `kinds` where the files mislead,
## `notPosts` for one that touches the files of a post and changes nothing a reader of it would see.
import std/[algorithm, json, os, osproc, sequtils, sets, strutils, tables, times]
import blocks

type
  Change* = object
    number*: int           ## 0 for a commit without a pull request
    commit*: string        ## its hash
    title*, kind*: string
    at*: DateTime          ## when it was merged, in UTC
    brought*, edited*: seq[string]  ## the slugs of the posts it brought, and of the ones it changed
  Release* = object
    version*: string       ## `0.3.0`, or nothing for what no release holds yet
    changes*: seq[Change]  ## newest first

const changeKinds* = [
  ("library", "library", "The library"), ("posts", "new posts", "New posts"), ("edits", "post edits", "Posts corrected and improved"),
  ("site", "site", "The site"), ("tools", "tools", "Tools, tests and checks"), ("plans", "plans", "Plans and decisions")]
  ## The kinds of change, in the order the page shows them: the word in the data, a short name and a heading.
const claims* = "claims"
  ## The kind of a pull request that only reserves a step on the roadmap: the page counts them and leaves them out.

const mostEdited* = 4
  ## A pull request that edits more posts than these is a sweep, and none of them counts as changed.

proc git(args: string): string =
  let (output, code) = execCmdEx("git " & args, workingDir = repoDir)
  doAssert code == 0, "git " & args & "\n" & output
  output

func isPost(path: string): bool =
  path.startsWith("docs/devlog/") and path.endsWith(".nim") and path.count('/') == 2 and not path.endsWith("/index.nim")

func slugOf(path: string): string = path.extractFilename.changeFileExt("").replace('_', '-')

func postOf(path: string): string =
  ## The slug of the post a file belongs to, its notebook or its data folder, or nothing.
  if path.isPost: path.slugOf
  elif path.startsWith("docs/devlog/data/") and path.count('/') > 3: path.split('/')[3].replace('_', '-')
  else: ""

func isClaim(title: string): bool =
  let t = title.toLowerAscii
  t.startsWith("claim") or t.startsWith("roadmap: claim") or t.startsWith("roadmap: add and claim")

proc kindOf(title: string; files, added: seq[string]; posts: Table[string, Post]): string =
  ## What a pull request is about, from the files it changed. The first that fits.
  func under(paths: varargs[string]): bool =
    for f in files:
      for p in paths:
        if f.startsWith(p): return true
  if title.isClaim: return claims
  if title.startsWith("Decision"): return "plans"
  if under("src/", "python/", "examples/"): return "library"
  for f in added:
    if f.isPost: return (if posts.getOrDefault(f.slugOf).kind == "tooling": "tools" else: "posts")
  # every pull request may touch these beside its own work, so alone they say what it was about
  let rest = files.filterIt(not (it.startsWith("docs/data/roadmap") or it.startsWith("docs/data/human_decisions") or it.startsWith("docs/data/side_quests") or
    it.startsWith("docs/decisions/") or it in ["AGENTS.md", "stage/AGENTS.md", "CHANGELOG.md"]))
  if rest.len == 0: return "plans"
  if rest.allIt(it.startsWith("docs/devlog/") and it != "docs/devlog/index.nim"): return "edits"
  if under("tools/", "tests/", ".github/", "reference/") and not rest.anyIt(it.startsWith("docs/") and it.endsWith(".nim")): return "tools"
  "site"

proc numbered(subject, body: string): (int, string) =
  ## The number and the title of the pull request a commit merged; 0 for any other commit.
  if subject.startsWith("Merge pull request #"):
    return (parseInt(subject["Merge pull request #".len .. ^1].split(' ')[0]), body.strip.splitLines[0])
  let open = subject.rfind(" (#")
  if open > 0 and subject.endsWith(")"):
    let digits = subject[open + 3 .. ^2]
    if digits.len > 0 and digits.allCharsInSet(Digits): return (parseInt(digits), subject[0 ..< open])

func trimmed(title: string): string =
  ## Without what the line says elsewhere: the number of the post, ` (side.34)`, and the words `Side quest: ` before its name.
  result = title
  let open = result.rfind(" (")
  if open > 0 and result.endsWith(")"):
    let parts = result[open + 2 .. ^2].split('.')
    if parts.len == 2 and parts[1].len > 0 and parts[1].allCharsInSet(Digits) and postCodes.anyIt(it[1] == parts[0]): result.setLen open
  if result.startsWith("Side quest: "): result = capitalizeAscii(result["Side quest: ".len .. ^1])

proc straightToMain(): HashSet[string] =
  ## The commits on `main` that no pull request brought. While a branch is built, its own commits are not on `main` yet.
  var main = "HEAD"
  for line in git("for-each-ref refs/remotes").splitLines:
    if line.endsWith("/main"): main = line.split('\t')[^1]
  for line in git("log --first-parent --format=%H%x02%s " & main).splitLines:
    let parts = line.split('\x02')
    if parts.len == 2 and numbered(parts[1], "")[0] == 0: result.incl parts[0]

proc releases*(): seq[Release] =
  ## Every merged pull request in its release, the newest release first. The first is what no release holds yet.
  if execCmdEx("git rev-parse HEAD", workingDir = repoDir).exitCode != 0: return @[Release()]   # not a repository yet
  doAssert git("rev-parse --is-shallow-repository").strip == "false",
    "changes.nim: the page Changelog reads the whole history, and this checkout has only a part of it: git fetch --unshallow --tags"
  let corrected = parseFile(docsDir / "data" / "changelog.json")
  for _, kind in corrected["kinds"]: doAssert kind.getStr == claims or changeKinds.anyIt(it[0] == kind.getStr), "changelog.json: no kind of change is called " & kind.getStr
  var posts: Table[string, Post]
  for p in devlogPosts(): posts[p.slug] = p
  let direct = straightToMain()

  var releaseOf: Table[string, int]       # of a commit
  let tags = git("tag --list \"v*\" --sort=v:refname --merged HEAD").splitLines.filterIt(it.len > 0)
  for i in countdown(tags.high, 0): result.add Release(version: tags[i][1 .. ^1])
  result.insert Release(), 0
  for i, tag in tags:
    let since = if i == 0: "" else: tags[i - 1] & ".."
    for commit in git("rev-list " & since & tag).splitLines: releaseOf[commit] = tags.len - i

  var seen: seq[int]
  # a merge commit is compared with the main it was merged into
  let log = git("log --diff-merges=first-parent --name-status --format=%x01%H%x02%ct%x02%s%x02%b%x02 HEAD")
  for entry in log.split('\x01'):
    let parts = entry.split('\x02')
    if parts.len < 5: continue
    var (number, title) = numbered(parts[2], parts[3])
    if number == 0 and parts[0] notin direct: continue
    if number in seen: continue
    if number > 0: seen.add number else: title = parts[2]
    let key = if number > 0: $number else: parts[0][0 .. 6]
    if key in corrected["titles"]: title = corrected["titles"][key].getStr
    doAssert title.len > 0, "changes.nim: pull request #" & key & " has no title in its commit: write it in docs/data/changelog.json, under `titles`"
    var files, added: seq[string]
    for line in parts[4].splitLines:
      let f = line.split('\t')
      if f.len < 2: continue
      files.add f[^1]
      if f[0] == "A": added.add f[^1]
    var c = Change(number: number, commit: parts[0], title: title.trimmed, at: parts[1].parseInt.fromUnix.utc)
    c.kind = if key in corrected["kinds"]: corrected["kinds"][key].getStr else: kindOf(title, files, added, posts)
    c.brought = added.filterIt(it.isPost and it.slugOf in posts).mapIt(it.slugOf)
    let edited = files.mapIt(it.postOf).filterIt(it in posts and it notin c.brought).deduplicate
    # one that goes through many posts, for a new name or a new look, is about none of them
    if edited.len <= mostEdited and not corrected["notPosts"].getElems.anyIt(it.getInt == number): c.edited = edited
    result[releaseOf.getOrDefault(parts[0])].changes.add c
  for r in result.mitems: r.changes.sort(proc (a, b: Change): int = cmp(b.at.toTime, a.at.toTime))
