## nimshot: one command for films in Nim, Python and TypeScript.
##
##   nimshot preview FILM [--out x.mp4|x.png] [--at SECONDS] [--fps 30] [--scale 1] [--sheet sheet.jpg]
##   nimshot render  FILM [--out x.mp4] [--no-verify]      (needs Bloodshot)
##   nimshot verify  FILM                                  (Bloodshot's motion and layout checks)
##   nimshot still   FILM --at f120 [--out DIR]            (Bloodshot stills)
##   nimshot new     FILM                                  (a starter film; .nim, .py or .ts)
##   nimshot doctor                                        (what is installed, what is missing)
##
## FILM is a .nim, .py or .ts file. `preview` needs only Nim and ffmpeg (plus Python 3 or bun for
## those languages); the others need a Bloodshot checkout in $BLOODSHOT, built once (see docs/bloodshot.md),
## and clang-19 as $BLOOD_CC. Python and TypeScript dependencies (nimpy, QuickJS-ng) are fetched at
## pinned commits into $NIMSHOT_CACHE (default ~/.cache/nimshot).
import std/[os, osproc, strutils, sequtils, times]

const
  root = currentSourcePath().parentDir.parentDir.parentDir   ## the nimshot checkout
  deps = [
    ("nimpy", "yglukhov/nimpy", "b95e7cad8a40a2a3a6d2bb71b53669be684b63b1"),
    ("quickjs", "quickjs-ng/quickjs", "3c9afc9943323ee9c7dbd123c0cd991448f4b6c2")]   # v0.10.1
  usage = """nimshot: films for Bloodshot in Nim, Python and TypeScript

  nimshot preview FILM [--out x.mp4|x.png] [--at SECONDS] [--fps 30] [--scale 1] [--sheet sheet.jpg]
  nimshot render  FILM [--out x.mp4] [--no-verify]
  nimshot verify  FILM
  nimshot still   FILM --at f120 [--out DIR]
  nimshot new     FILM
  nimshot doctor

FILM is a .nim, .py or .ts file. preview needs no Bloodshot; render, verify and still
need $BLOODSHOT (a Bloodshot checkout) and $BLOOD_CC (clang-19)."""

type Lang = enum nim, python, typescript

proc die(msg: string) {.noreturn.} =
  stderr.writeLine "nimshot: ", msg
  quit 1

proc run(cmd: string; env: openArray[(string, string)] = []) =
  for (k, v) in env: putEnv(k, v)
  if execShellCmd(cmd) != 0: die "failed: " & cmd

proc cache(): string = getEnv("NIMSHOT_CACHE", getHomeDir() / ".cache/nimshot")

proc dep(name: string): string =
  ## A pinned dependency, fetched once into the cache.
  for (n, repo, commit) in deps:
    if n == name:
      result = cache() / "deps" / n
      if execCmdEx("git -C " & quoteShell(result) & " rev-parse HEAD").output.strip != commit:
        removeDir(result)
        createDir(result)
        run "git init -q " & quoteShell(result)
        run "git -C " & quoteShell(result) & " fetch -q --depth 1 https://github.com/" & repo & " " & commit
        run "git -C " & quoteShell(result) & " checkout -q FETCH_HEAD"
      return
  die "unknown dependency " & name

proc langOf(film: string): Lang =
  case film.splitFile.ext
  of ".nim": nim
  of ".py": python
  of ".ts", ".js": typescript
  else: die "a film is a .nim, .py or .ts file, not " & film

proc buildDir(film: string): string =
  result = cache() / "build" / (film.splitFile.name & "_" & film.splitFile.ext.strip(chars = {'.'}))
  createDir(result)

const nimFlags = "--mm:arc -d:release --hints:off --warnings:off"

proc bundle(film, dir: string): string =
  ## TypeScript to one plain script QuickJS can run. Films import from "nimshot": put a
  ## tsconfig.json next to them that maps it to typescript/nimshot.ts (see examples/).
  result = dir / "film.js"
  if film.endsWith(".js"):
    copyFile(film, result)
  else:
    run "bun build " & quoteShell(film) & " --format=iife --outfile=" & quoteShell(result) & " > /dev/null"

proc pythonModule(dir: string): string =
  ## nimshotpy.so, the nimpy extension module that Python films draw through.
  result = dir / "nimshotpy.so"
  run "nim c --app:lib " & nimFlags & " --path:" & quoteShell(root / "src") & " --path:" &
      quoteShell(dep("nimpy")) & " --nimcache:" & quoteShell(dir / "nc-py") & " -o:" & quoteShell(result) &
      " " & quoteShell(root / "python/nimshotpy.nim")

proc pyPath(dir: string): string = [root / "python", dir].join($PathSep)

# ------------------------------------------------------------------ preview
proc preview(film: string; args: seq[string]) =
  let film = film.absolutePath
  let dir = buildDir(film)
  var args = args
  if "--out" notin args: args.add ["--out", film.splitFile.name & ".mp4"]
  let i = args.find("--out")
  args[i + 1] = args[i + 1].absolutePath
  case langOf(film)
  of nim:
    let main = dir / "preview_main.nim"
    writeFile(main, "import \"" & film.changeFileExt("") & "\"\nimport nimshot/preview\n" &
                    "import std/os\npreviewFromArgs(commandLineParams())\n")
    run "nim c " & nimFlags & " --path:" & quoteShell(root / "src") & " --path:" & quoteShell(film.parentDir) &
        " --nimcache:" & quoteShell(dir / "nc-preview") & " -o:" & quoteShell(dir / "preview") & " " & quoteShell(main)
    run quoteShell(dir / "preview") & " " & args.map(quoteShell).join(" ")
  of python:
    discard pythonModule(dir)
    proc pyList(xs: seq[string]): string = "[" & xs.mapIt("r'" & it & "'").join(", ") & "]"
    let code = "import sys; sys.path[:0] = " & pyList(@[film.parentDir, root / "python", dir]) &
               "; import importlib; importlib.import_module('" & film.splitFile.name & "'); " &
               "import nimshotpy; nimshotpy.preview(" & pyList(args) & ")"
    run "python3 -c " & quoteShell(code)
  of typescript:
    let js = bundle(film, dir)
    run "nim c " & nimFlags & " -d:nimshotPreview --path:" & quoteShell(root / "src") & " -d:qjsDir=" &
        quoteShell(dep("quickjs")) & " --nimcache:" & quoteShell(dir / "nc-tspreview") & " -o:" &
        quoteShell(dir / "preview") & " " & quoteShell(root / "typescript/bridge.nim")
    run quoteShell(dir / "preview") & " " & args.map(quoteShell).join(" "), [("NIMSHOT_FILM", js)]

# ------------------------------------------------------------------ Bloodshot
proc bloodshot(): string =
  result = getEnv("BLOODSHOT")
  if result.len == 0 or not fileExists(result / "scripts/bloodshot"):
    die "set BLOODSHOT to a Bloodshot checkout (see docs/bloodshot.md), or use `nimshot preview`"

proc prepare(film: string): seq[(string, string)] =
  ## Build the film as libnimfilm.a, put the generic Blood player next to Bloodshot's films and
  ## make Bloodshot link the library. Returns the environment the film needs at run time.
  let film = film.absolutePath
  let dir = buildDir(film)
  let shot = bloodshot()
  let lib = cache() / "lib"
  createDir(lib)
  let a = lib / "libnimfilm.a"
  case langOf(film)
  of nim:
    run "nim c --app:staticlib --noMain " & nimFlags & " --path:" & quoteShell(root / "src") &
        " --nimcache:" & quoteShell(dir / "nc-lib") & " -o:" & quoteShell(a) & " " & quoteShell(film)
  of python:
    discard pythonModule(dir)
    run "nim c --app:staticlib --noMain " & nimFlags & " --path:" & quoteShell(dep("nimpy")) &
        " --nimcache:" & quoteShell(dir / "nc-pylib") & " -o:" & quoteShell(a) & " " & quoteShell(root / "python/bridge.nim")
    result = @[("NIMSHOT_FILM", film), ("NIMSHOT_PYPATH", pyPath(dir))]
  of typescript:
    let js = bundle(film, dir)
    run "nim c --app:staticlib --noMain " & nimFlags & " --path:" & quoteShell(root / "src") & " -d:qjsDir=" &
        quoteShell(dep("quickjs")) & " --nimcache:" & quoteShell(dir / "nc-tslib") & " -o:" & quoteShell(a) &
        " " & quoteShell(root / "typescript/bridge.nim")
    result = @[("NIMSHOT_FILM", js)]
  # Bloodshot links from the system library directory only (a package may not point outside
  # itself), so the library goes to /usr/local/lib, with sudo when it is not writable.
  let sys = getEnv("NIMSHOT_LIBDIR", "/usr/local/lib")
  try: copyFile(a, sys / "libnimfilm.a")
  except OSError: run "sudo cp " & quoteShell(a) & " " & quoteShell(sys / "libnimfilm.a")
  # The player; copying it also makes Blood relink against the new library.
  let player = shot / "src/examples/flagship/nimfilm.blood"
  copyFile(root / "blood/nimfilm.blood", player)
  setLastModificationTime(player, getTime())
  # Link libnimfilm.a: add it to the first (Linux) host's libs in src/package.blood.
  let pkg = shot / "src/package.blood"
  var s = readFile(pkg)
  if "\"nimfilm\"" notin s:
    s = s.replace("\"wgpu_native\", \"m\"]", "\"wgpu_native\", \"nimfilm\", \"m\"]")   # first one is Linux
    if "\"nimfilm\"" notin s: die "could not add nimfilm to " & pkg & " (Bloodshot changed?)"
  writeFile(pkg, s)
  if getEnv("BLOOD_CC").len == 0: echo "nimshot: BLOOD_CC is not set; Bloodshot needs clang-19 (docs/bloodshot.md)"

proc inBloodshot(cmd: string; env: seq[(string, string)]) =
  run "cd " & quoteShell(bloodshot()) & " && " & cmd, env

proc render(film: string; args: seq[string]) =
  let env = prepare(film)
  var outp = film.splitFile.name & ".mp4"
  let i = args.find("--out")
  if i >= 0 and i + 1 < args.len: outp = args[i + 1]
  let extra = if "--no-verify" in args: " --no-verify" else: ""
  inBloodshot "./scripts/bloodshot render nimfilm " & quoteShell(outp.absolutePath) & extra, env

proc still(film: string; args: seq[string]) =
  let env = prepare(film)
  let i = args.find("--at")
  if i < 0 or i + 1 >= args.len: die "still needs --at (a frame like f120, or a time like 2.5s)"
  let j = args.find("--out")
  let dir = if j >= 0 and j + 1 < args.len: args[j + 1].absolutePath else: getCurrentDir() / film.splitFile.name & "_stills"
  inBloodshot "./scripts/bloodshot build nimfilm > /dev/null && ./target/nimfilm --stills " & quoteShell(dir) &
              " --at " & quoteShell(args[i + 1]), env

# ------------------------------------------------------------------ new, doctor
proc newFilm(film: string) =
  if fileExists(film): die film & " exists already"
  let src = root / "examples/starter" & film.splitFile.ext
  if not fileExists(src): die "no starter for " & film.splitFile.ext
  copyFile(src, film)
  if langOf(film) == typescript and not fileExists(film.parentDir / "tsconfig.json"):
    writeFile(film.parentDir / "tsconfig.json", readFile(root / "examples/tsconfig.json").replace(
      "../typescript/nimshot.ts", root / "typescript/nimshot.ts"))
  echo "nimshot: wrote ", film, "; now `nimshot preview ", film, "`"

proc doctor() =
  proc have(tool, why: string) =
    let p = findExe(tool)
    echo (if p.len > 0: "  ok    " else: "  MISS  "), tool.alignLeft(10), (if p.len > 0: p else: why)
  echo "nimshot checkout: ", root
  have "nim", "Nim 2.2: every film"
  have "ffmpeg", "nimshot preview"
  have "python3", "Python films"
  have "bun", "TypeScript films (bundling)"
  have "git", "fetching nimpy and QuickJS-ng"
  let shot = getEnv("BLOODSHOT")
  echo (if shot.len > 0 and fileExists(shot / "scripts/bloodshot"): "  ok    BLOODSHOT  " & shot
        else: "  MISS  BLOODSHOT  a Bloodshot checkout, for render/verify/still (docs/bloodshot.md)")
  let cc = getEnv("BLOOD_CC")
  echo (if cc.len > 0: "  ok    BLOOD_CC   " & cc else: "  MISS  BLOOD_CC   clang-19, for Bloodshot (docs/bloodshot.md)")

when isMainModule:
  let args = commandLineParams()
  if args.len == 0 or args[0] in ["-h", "--help", "help"]:
    echo usage
    quit 0
  let rest = if args.len > 2: args[2 .. ^1] else: @[]
  case args[0]
  of "doctor": doctor()
  else:
    if args.len < 2: die "which film?\n\n" & usage
    let film = args[1]
    if args[0] != "new" and not fileExists(film): die "no such film: " & film
    case args[0]
    of "preview": preview(film, rest)
    of "render": render(film, rest)
    of "verify":
      let env = prepare(film)
      inBloodshot "./scripts/bloodshot verify nimfilm", env
    of "still": still(film, rest)
    of "new": newFilm(film)
    else: die "unknown command " & args[0] & "\n\n" & usage
