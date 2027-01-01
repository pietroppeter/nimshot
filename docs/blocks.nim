## The blocks of the pages and the page itself (`usePage`, `usePost`).
##
## A page is Markdown in `nbText`, nimib's blocks, tabelline's `nbTable`, and the blocks here:
##
## - `nbTitle kicker, title, lede`: the top of a page (a post gets it from `usePost`)
## - `nbToc`: the contents, from the `##` and `###` headings
## - `nbBarIcons`: the icons of the bar at the top of every page, with what each does
## - `nbNote text, kind, title`: a sheet set apart (`nkPlain`, `nkInfo`, `nkReference`, `nkNim`,
##   `nkDone`, `nkWarning`, `nkQuestion`)
## - `nbCards what: nbCard(title, href, small, kind): ...`: a grid of cards; `nbPostCard` is the
##   card of a devlog post, `kindTag(kind)` the tag of its kind, `nbKinds` their legend
## - `nbKindFilter posts`: the kinds of post as tags to press, which show only the posts of one kind
## - `nbPostDays posts`: the posts day by day, a tile each, with its number, in the colour of its kind
## - `nbChanges changes`: pull requests, a line each; `nbChangeSearch kinds` is the field and the row that sift them
## - `nbFold label: ...`: blocks folded away under a line to press
## - `nbHumanDecisions phase`: the decisions Pietro took in a phase, for the post that ends it
## - `nb.builtWith(path, what)`: one more file in *Everything else this page was built with*, the
##   fold at the end of a post (its data folder is already there)
## - `nbSvg svg, caption`: a drawing the page made itself (SVG text), with a caption
## - `nbFigure caption: code`: a drawing, such as a narry array drawn by the library, and, joined under it, the code that drew it,
##   as written; `nbFigure(caption, code = false): code` shows the drawing alone
## - `nbHowMade text`: the fold *How this picture was made* under a drawing: the steps in words, the
##   code (`codeOf(file, names)` takes it from the file that has it) and the references
## - `nbShown code, printed`: Nim code and what it prints, run elsewhere (the user guide's examples)
## - `nbPipeline stages`: the parts of the library as tiles: purple while built, malachite when
##   done; with a link each, `(name, status, href)`, the whole tile is the link
## - `nbClips what, clips`: things built with narry as short films, each a link to the post that tells how it was made
## - `nbPhases phases`: the phases of the roadmap, a sheet each, with a small tile for every step; pressed,
##   it unfolds the posts of the phase and the steps to do
## - `status(s)`: a status as Markdown-safe text for a table cell
## - colour swatches: a small dot of the colour beside a CSS colour, written `#205ea6`
##   (or `rgb(...)`, `hsl(...)`...) as inline code in any Markdown of a page; in a tabelline
##   table, `fmtSwatch(t, "column")`; `swatch(colour)` is the dot itself
##
## No HTML in a page, no CSS, no colours: what is needed twice becomes a block here, and its CSS
## goes in `theme.nim`, from the tokens. Code fences in Markdown are highlighted at build time
## (Nim, Python, C, shell, TOML, YAML, JSON and more).

import std/[json, options, os, osproc, strutils, strformat, tables, times, algorithm, sequtils, base64, hashes, sets]
import nimib
from nimib/themes import headToHtml
import theme, library, highlighter
from bubble_star import bubbleStarTag
import tabelline
import nimaki
import narry/backend
import narry/draw
import ../tools/humandecisions
export theme, library, os   # os: every page builds paths with `/`

const
  docsDir* = currentSourcePath().parentDir
  repoDir* = docsDir.parentDir

func wholeNumber*(x: float): string =
  ## A float as a whole number in a sentence: `6`. Nim's `{x:.0f}` writes `6.`, with its point.
  let r = x + (if x < 0: -0.5 else: 0.5)
  $int(r)

# --------------------------------------------------------------------------------- colour swatches

const colourFunctions = ["rgb(", "rgba(", "hsl(", "hsla(", "hwb(", "lab(", "lch(", "oklab(", "oklch(", "color("]

func isColour*(s: string): bool =
  ## A CSS colour written out: `#fff`, `#1f1f1f`, `#1f1f1f80`, or a colour function of numbers
  ## (`rgb(32 94 166)`, `oklch(...)`). Not a name, not `var(...)`: what a swatch can show for sure.
  if s.len in [4, 5, 7, 9] and s[0] == '#':
    return s.allCharsInSet({'#'} + HexDigits) and s.count('#') == 1
  let lower = s.toLowerAscii
  for f in colourFunctions:
    if lower.startsWith(f) and lower.endsWith(")") and lower.count('(') == 1 and
       lower[f.len ..< ^1].anyIt(it in Digits) and
       lower.allCharsInSet(Letters + Digits + {'(', ')', ' ', ',', '.', '%', '/', '-', '+'}):
      return true

func swatch*(colour: string): string =
  ## A small dot of `colour` (a colour `isColour` accepts), to put before the colour's text.
  doAssert colour.isColour, "swatch: not a colour: " & colour
  "<span class=\"swatch\" style=\"--swatch:" & esc(colour) & "\" aria-hidden=\"true\"></span>"

func withSwatches*(text: string): string =
  ## Plain text with a swatch before each word that is a colour (`#fff #f58518`), escaped for HTML.
  for i, word in pairs(text.split(' ')):
    if i > 0: result.add ' '
    result.add (if word.isColour: swatch(word) & esc(word) else: esc(word))

func swatchCodes(html: string): string =
  ## Markdown's inline code that holds just a colour (`#205ea6`) gets its swatch, so a page
  ## never needs HTML or CSS to show one.
  var at = 0
  while true:
    let open = html.find("<code>", at)
    if open < 0: break
    let close = html.find("</code>", open)
    if close < 0: break
    result.add html[at ..< open]
    let inner = html[open + 6 ..< close]
    if inner.isColour: result.add swatch(inner)
    result.add html[open .. close + 6]
    at = close + 7
  result.add html[at .. ^1]

proc fmtSwatch*(t: sink Tabella, columns: ColSel, rows = allRows()): Tabella =
  ## A tabelline column whose text holds colours (one, or several apart by spaces) shows each with
  ## its swatch; other words are left as they are: `t.fmtSwatch("default")`.
  fmt(t, columns, proc (v: Value, ctx: RenderContext): string =
    (if ctx == rcHtml: withSwatches($v) else: $v), rows)

func inline(md: string): string =
  ## Markdown for one line: the text without its paragraph.
  markdownToHtml(md).strip.replace("<p>", "").replace("</p>", "")

# ----------------------------------------------------------------------------- headings and TOC

func slugify*(s: string): string =
  ## The anchor of a heading: lowercase words joined by `-`.
  var last = '-'
  for c in s.toLowerAscii:
    if c in {'a'..'z', '0'..'9'}:
      result.add c
      last = c
    elif last != '-':
      result.add '-'
      last = '-'
  result = result.strip(chars = {'-'})

func stripInline(s: string): string =
  ## Heading text without Markdown marks or tags, for anchors and the contents.
  var inTag = false
  for c in s:
    if c == '<': inTag = true
    elif c == '>': inTag = false
    elif not inTag and c notin {'*', '`', '_'}: result.add c

func headingsOf*(markdownText: string): seq[(int, string)] =
  ## The `##` and `###` headings of a Markdown text, with their level (outside code fences).
  var fence = false
  for line in markdownText.splitLines:
    if line.strip.startsWith("```"): fence = not fence
    if fence: continue
    if line.startsWith("## "): result.add (2, line[3 .. ^1].strip.stripInline)
    elif line.startsWith("### "): result.add (3, line[4 .. ^1].strip.stripInline)

func unescapeHtml(s: string): string =
  s.multiReplace(("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'"), ("&amp;", "&"))

func addHeadingIds(html: string, numbered = false): string =
  ## `<h2>Text</h2>` becomes `<h2 id="text">Text</h2>`, with a link to itself, which copies its own
  ## address when it is pressed (`bodyScript`), and its number on a `numbered` page: both drawn by CSS, so the heading's
  ## text stays the same for anchors and quotes. An `h2` keeps its three tiles, so its number is
  ## drawn in an empty span after them.
  result = html
  for tag in ["h2", "h3"]:
    var res = ""
    var i = 0
    let open = "<" & tag & ">"
    let close = "</" & tag & ">"
    while true:
      let a = result.find(open, i)
      if a < 0: break
      let b = result.find(close, a)
      if b < 0: break
      let inner = result[a + open.len ..< b]
      let id = slugify(unescapeHtml(stripInline(inner)))
      res.add result[i ..< a] & "<" & tag & (if numbered: " class=\"numbered\"" else: "") & " id=\"" & id & "\">" &
        (if numbered and tag == "h2": "<span class=\"num\"></span>" else: "") & inner &
        "<a class=\"here\" href=\"#" & id & "\" aria-label=\"Copy the link to this section\" title=\"Copy the link to this section\"></a>" & close
      i = b + close.len
    res.add result[i .. ^1]
    result = res

# --------------------------------------------------------------------------------- highlighting


func highlightFences(html: string): string =
  ## Code fences in Markdown, highlighted like the code that ran: Nim with nimib's highlighter,
  ## the others with `highlightOther`.
  result = html
  const openStart = "<pre><code class=\"language-"
  const close = "</code></pre>"
  var res = ""
  var i = 0
  while true:
    let a = result.find(openStart, i)
    if a < 0: break
    let q = result.find("\">", a + openStart.len)
    let b = result.find(close, a)
    if q < 0 or b < 0: break
    let lang = result[a + openStart.len ..< q]
    let code = unescapeHtml(result[q + 2 ..< b]).strip(leading = false, chars = {'\n'})
    res.add result[i ..< a]
    res.add "<pre><code class=\"nohighlight " & esc(lang) & " hljs\">" &
      (if lang == "nim": highlightNim(code) else: highlightOther(code, lang)) & close
    i = b + close.len
  res.add result[i .. ^1]
  result = res

func wrapTables(html: string): string =
  ## A Markdown table in a box of its own, so a wide one scrolls sideways inside it.
  html.replace("<table>", "<div class=\"md-table\"><table>").replace("</table>", "</table></div>")

# ------------------------------------------------------------------------------------- the title

newNbBlock(NbTitle):
  kicker: string
  title: string
  lede: string
  toHtml:
    (if blk.kicker.len > 0: &"""<p class="kicker">{blk.kicker}</p>""" & "\n" else: "") &
      &"<h1>{inline(blk.title)}</h1>\n" &
      (if blk.lede.len > 0: &"""<div class="lede">{markdownToHtml(blk.lede)}</div>""" else: "")

proc addTitle*(nb: var Nb, kicker, title: string, lede = "") =
  nb.add newNbTitle(kicker = esc(kicker), title = title, lede = lede)

template nbTitle*(tkicker, ttitle: string, tlede = "") =
  ## The top of a page: a small line above (the kicker: what kind of page, a date), the title,
  ## and the lede, a paragraph that says what the page is for. Title and lede in Markdown.
  nb.addTitle(tkicker, ttitle, tlede)

# ---------------------------------------------------------------------------------- the contents

newNbBlock(NbToc):
  title: string
  numbered: bool
  foldable: bool
  folded: bool
  toHtml:
    var items = ""
    var openSub = false
    var section, part = 0
    let numbered = blk.numbered or nb.doc.context{"numbered"}.getBool   # a post is numbered by `usePost`
    for b in nb.doc.blocksFlattened:
      if not (b of NbText): continue
      for (level, text) in headingsOf(b.NbText.text):
        if level == 2: (inc section; part = 0)
        else: inc part
        let number = if not numbered: ""
                     elif level == 2: &"""<span class="number">{section}</span> """
                     else: &"""<span class="number">{section}.{part}</span> """
        let link = &"""<a href="#{slugify(text)}">{number}{esc(text)}</a>"""
        if level == 2:
          if openSub: (items.add "</ol>"; openSub = false)
          if items.len > 0: items.add "</li>"
          items.add "<li>" & link
        else:
          if not openSub: (items.add "<ol>"; openSub = true)
          items.add "<li>" & link & "</li>"
    if openSub: items.add "</ol>"
    if items.len > 0: items.add "</li>"
    let sort = if numbered: " numbered" else: ""
    const foot = """<p class="toc-foot"><a href="#footer">Footer</a></p>"""   # from the bar to the end of the page in two presses
    if blk.foldable:   # the script of every page opens it for a reader who comes back by an arrow
      &"""<details class="toc{sort}" id="contents"{(if blk.folded: "" else: " open")}><summary class="toc-title">{blk.title}</summary><nav aria-label="{blk.title}"><ol>{items}</ol>{foot}</nav></details>"""
    else:
      &"""<nav class="toc{sort}" id="contents" aria-label="{blk.title}"><p class="toc-title">{blk.title}</p><ol>{items}</ol>{foot}</nav>"""

proc addToc*(nb: var Nb, title = "Contents", numbered = false, foldable = true, folded = false) =
  nb.doc.context["toc"] = %true   # the header gets its way to them (`pageHeader`)
  if numbered: nb.doc.context["numbered"] = %true
  nb.add newNbToc(title = title, numbered = numbered, foldable = foldable, folded = folded)

template nbToc*(ttitle = "Contents", tnumbered = false, tfoldable = true, tfolded = false) =
  ## The contents of the page: its `##` and `###` headings, found when the page is saved, each
  ## with its number (2, 2.1), as at its heading, and a link to the footer. Every page is numbered (`usePage`), so
  ## `tnumbered` no longer changes anything. With `tfoldable` a press on its
  ## title folds the list away, and another brings it back; `tfolded` starts with it folded.
  nb.addToc(ttitle, tnumbered, tfoldable, tfolded)

# ----------------------------------------------------------------------------------------- notes

type NoteKind* = enum
  ## What a note is about; its colour follows (`theme.nim`).
  nkPlain = "plain"        ## an aside
  nkInfo = "info"          ## information, a page to go to
  nkReference = "reference"  ## about the reference: what the Array API standard says, what NumPy does
  nkNim = "nim"            ## about Nim and Nimony: how the library does it, and why
  nkDone = "done"          ## what is done, what works, what was verified
  nkWarning = "warning"    ## something to watch out for
  nkQuestion = "question"  ## an open question, for Pietro or for a later step

newNbBlock(NbNote):
  text: string
  level: NoteKind
  title: string
  toHtml:
    &"""<div class="note {blk.level}">""" &
      (if blk.title.len > 0: &"""<span class="head">{inline(blk.title)}</span>""" else: "") &
      wrapTables(highlightFences(swatchCodes(markdownToHtml(blk.text)))) & "</div>"

proc addNote*(nb: var Nb, text: string, kind = nkPlain, title = "") =
  nb.add newNbNote(text = text, level = kind, title = title)

template nbNote*(ttext: string, tkind = nkPlain, ttitle = "") =
  ## A note beside the text, in Markdown, of a kind: `nbNote "Still to decide.", nkQuestion`.
  nb.addNote(ttext, tkind, ttitle)

# ----------------------------------------------------------------------------------------- cards

newNbBlock(NbCards of NbContainer):
  label: string
  toHtml:
    &"""<div class="cards" role="list" aria-label="{esc(blk.label)}">""" & nbContainerToHtml(blk, nb) & "</div>"

newNbBlock(NbCard of NbContainer):
  title: string
  href: string
  small: string
  level: NoteKind
  toHtml:
    let title = if blk.href.len > 0: &"""<a href="{blk.href}">{inline(blk.title)}</a>""" else: inline(blk.title)
    &"""<div class="note {blk.level}" role="listitem">""" &
      (if blk.small.len > 0: &"""<span class="num">{esc(blk.small)}</span>""" else: "") &
      &"""<span class="head">{title}</span>""" & nbContainerToHtml(blk, nb) & "</div>"

func kindTag*(kind: string): string =
  ## The kind of a post or of a step (`research`, `plan`, `build`, `tooling`, `performance`, `side`, `release`)
  ## as a small tag: its word, and a tile in the colour of the kind. For a table cell or a
  ## sentence, as `status`.
  &"""<span class="kind {kind}">{kind}</span>"""

const postCodes* = [("research", "research"), ("plan", "plan"), ("build", "build"), ("tooling", "tool"),
  ("performance", "perf"), ("side", "side"), ("release", "release")]
  ## Each kind of post and its code, the word before the dot in a post's number (`perf.3`; decision 0098).

func kindCode*(kind: string): string =
  ## The code of a kind: `tool` for `tooling`.
  for (k, code) in postCodes:
    if k == kind: return code

func kindOf(code: string): string =
  for (k, c) in postCodes:
    if c == code: return k

func refTag*(reference, kind: string): string =
  ## The number of a post as a tag, `perf.3`, in the colour of its code. A post that changed kind
  ## keeps its number, so the tag of its kind follows. A post without a number has its kind alone.
  if reference.len == 0: return kindTag(kind)
  let numbered = kindOf(reference.split('.')[0])
  &"""<span class="kind ref {numbered}">{reference}</span>""" & (if numbered == kind: "" else: " " & kindTag(kind))

newNbBlock(NbPostCard):
  title: string
  href: string
  reference: string
  stamp: string
  postKind: string
  lede: string
  toHtml:
    let id = if blk.reference.len > 0: &""" id="{blk.reference}"""" else: ""
    &"""<div class="note post {blk.postKind}" role="listitem"{id}>""" &
      &"""<span class="num">{refTag(blk.reference, blk.postKind)}<span>{esc(blk.stamp)}</span></span>""" &
      &"""<span class="head"><a href="{blk.href}">{inline(blk.title)}</a></span><p>{inline(blk.lede)}</p></div>"""

template nbPostCard*(tpost: untyped, tfolder: string) =
  ## The card of a devlog post (a `Post`), inside `nbCards`: its number as a tag (`refTag`), its date, its
  ## title as a link and its lede. The card's edge has the colour of the kind, and its number is
  ## an anchor (`devlog/#side.16`). `tfolder` is the way from the page to the devlog, such as `"../devlog/"`.
  nb.add newNbPostCard(title = tpost.title, href = tfolder & tpost.slug & "/", reference = tpost.reference,
                       stamp = tpost.stamp, postKind = tpost.kind, lede = tpost.lede)

template nbCards*(what: string, body: untyped) =
  ## A grid of cards (`nbCard`), such as the pages on the home page. `what` names it for a
  ## screen reader.
  let cards = newNbCards(label = what)
  nb.withContainer(cards):
    body
  nb.add cards

template nbCard*(heading, link, tsmall: string, tkind: NoteKind, body: untyped) =
  ## A card: a title (a link when `link` is not empty), a small line above it (or ""), a kind
  ## and blocks inside.
  let card = newNbCard(title = heading, href = link, small = tsmall, level = tkind)
  nb.withContainer(card):
    body
  nb.add card

template nbCard*(heading, link: string, body: untyped) =
  ## A card of kind `nkInfo` with a link.
  nbCard(heading, link, "", nkInfo, body)

# ------------------------------------------------------------------------------------------ fold

newNbBlock(NbOldAnchor):
  heading: string
  toHtml:
    &"""<span id="{slugify(blk.heading)}"></span>"""

template nbOldAnchor*(theading: string) =
  ## The anchor that a heading had before it was reworded, put above it, so that links made then still lead there.
  nb.add newNbOldAnchor(heading = theading)

newNbBlock(NbFold of NbContainer):
  label: string
  toHtml:
    &"""<details class="fold"><summary>{inline(blk.label)}</summary>""" & nbContainerToHtml(blk, nb) & "</details>"

template nbFold*(tlabel: string, body: untyped) =
  ## Blocks folded away under a line to press: long listings, raw data, the detail of a proof.
  let fold = newNbFold(label = tlabel)
  nb.withContainer(fold):
    body
  nb.add fold

proc phaseDecisions(phase: int, until = ""): tuple[shown, folded: string, nFolded: int] =
  let all = readDecisions().filterIt(until.len == 0 or it.at <= until)
  let n = all.count(phase = phase)
  doAssert n > 0, "no human decision is recorded for phase " & $phase
  let (own, chose, ok, handed) = (all.count(phase = phase, weight = dwOwn), all.count(phase = phase, weight = dwChose),
                                  all.count(phase = phase, weight = dwOk), all.count(phase = phase, weight = dwHanded))
  const href = "../../decisions/"
  result.shown = &"Phase {phase} has {n} [human decisions](../../human-decisions/): {own} of Pietro's own, " &
    &"{chose} chosen among options, {ok} accepted as recommended, {handed} left to the agents.\n"
  if own + chose > 0: result.shown.add "\n**Decided by Pietro**\n\n" & all.ofPhase(phase, {dwOwn, dwChose}, href)
  if handed > 0: result.shown.add "\n**Left to the agents**\n\n" & all.ofPhase(phase, {dwHanded}, href)
  (result.folded, result.nFolded) = (all.ofPhase(phase, {dwOk}, href), ok)

template nbHumanDecisions*(tphase: int, tuntil = "") =
  ## The human decisions of a phase, one line each, read from the record: his own and the ones he
  ## left to the agents in sight, the ones he accepted as recommended folded. For the post that
  ## ends the phase, which adds in words what they say together (decision 0044). `tuntil`, such as "2026-12-31 05:48"
  ## in UTC, leaves out the later ones: for the post of a milestone after which its phase goes on.
  let decided = phaseDecisions(tphase, tuntil)
  nbText decided.shown
  if decided.nFolded > 0:
    nbFold "Accepted as recommended (" & $decided.nFolded & ")":
      nbText decided.folded

# ------------------------------------------------------------------------------------- diagrams

proc nextFigure*(nb: var Nb): int =
  ## The number of the figure about to be added, on a page whose figures are numbered (every
  ## page: `usePage`), and 0 on any other. Figures are counted straight through the page, 1, 2, 3.
  if not nb.doc.context{"numbered"}.getBool: return 0
  result = nb.doc.context{"figures"}.getInt + 1
  nb.doc.context["figures"] = %result

func figureOpen(class: string, number: int): string =
  ## The opening tag of a figure; a numbered one can be linked to, `#figure-3`.
  if number > 0: &"""<figure class="{class}" id="figure-{number}">""" else: &"""<figure class="{class}">"""

func figureCaption(caption: string, number: int): string =
  ## The caption of a figure, after its number when it has one: *Figure 3*, a link to the figure itself.
  ## A numbered figure without a caption still shows its number.
  let name = if number > 0: &"""<a class="figure-number" href="#figure-{number}">Figure {number}</a>""" else: ""
  if name.len == 0 and caption.len == 0: ""
  else: "<figcaption>" & name & (if name.len > 0 and caption.len > 0: " " else: "") & inline(caption) & "</figcaption>"

newNbBlock(NbSvg):
  svg: string
  caption: string
  code: string
  number: int
  toHtml:
    figureOpen("diagram", blk.number) & blk.svg & figureCaption(blk.caption, blk.number) & "</figure>" &
      (if blk.code.len > 0: "<pre class=\"drawn\"><code class=\"nohighlight nim hljs\">" & highlightNim(blk.code) & "</code></pre>" else: "")

proc hiddenNames(code, source: string): seq[string] =
  ## The names in a figure's code that the notebook declares out of the reader's sight: at the start of a line, and so in no block of code.
  var hidden, shown: seq[string] = @[]
  for line in source.splitLines:
    let start = line.strip(trailing = false)
    for word in ["let ", "var ", "const "]:
      if start.startsWith(word):
        for name in start[word.len .. ^1].split({'=', ':'})[0].split({'(', ')', ',', ' ', '*'}):
          if name.len > 0: (if start.len == line.len: hidden.add name else: shown.add name)
  for token in code.split(AllChars - IdentChars):
    if token in hidden and token notin shown and token notin result: result.add token

proc addSvg*(nb: var Nb, svg: string, caption = "", code = "") =
  doAssert svg.strip.startsWith("<svg"), "nbSvg: the text must be one <svg> element"
  doAssert "<script" notin svg.toLowerAscii, "nbSvg: no scripts in a drawing"
  nb.add newNbSvg(svg = svg.strip, caption = caption, code = code.strip, number = nb.nextFigure)

template nbSvg*(tsvg: string, tcaption = "", tcode = "") =
  ## A drawing made by the page itself: SVG text written by code, shown inline with a caption in
  ## Markdown. A drawing takes its colours from the tokens (`currentColor`, `var(--primary)`).
  ## `tcode` is the Nim that drew it, shown under the figure and joined to it.
  nb.addSvg(tsvg, tcaption, tcode)

proc photoSvg*(file, label: string; wide, high: int): string =
  ## A photograph for `nbSvg`: a JPEG file of `docs/devlog/data/`, inside an SVG. `label` says what it shows, for who cannot see it.
  let jpeg = readFile(docsDir / "devlog" / "data" / file)
  &"<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 {wide} {high}\" width=\"{wide}\" role=\"img\" aria-label=\"{label}\">" &
    &"<image width=\"{wide}\" height=\"{high}\" href=\"data:image/jpeg;base64,{encode(jpeg)}\"/></svg>"

let media = (if fileExists(docsDir / "data" / "media.json"): parseFile(docsDir / "data" / "media.json")["files"] else: newJObject())

proc mediaSize*(file: string): int =
  ## The bytes of a file of the repository with the films (`mediaUrl`), or 0 when docs/data/media.json does not name it.
  media{file}.getInt

proc addFilm*(nb: var Nb, file, label, caption: string, wide: int, loops: bool) =
  doAssert '"' notin label, "nbFilm: no quotes in what it shows"
  let up = if "devlog" in nb.doc.filename.string: "../" else: "../devlog/"
  proc here(name: string): bool = fileExists(docsDir / "devlog" / "data" / name)
  proc address(name: string): string =
    if mediaSize(name) > 0: mediaUrl & name
    elif here(name): up & "data/" & name
    else: ""
  let src = address(file)
  doAssert src.len > 0, "nbFilm: no file " & file & " in docs/data/media.json, nor in docs/devlog/data/"
  let still = file.changeFileExt("jpg")
  let poster = if address(still).len > 0: " poster=\"" & address(still) & "\"" else: ""
  let how = if loops: "autoplay muted loop playsinline" else: "controls playsinline preload=\"none\""
  let el = if file.endsWith(".mp4"): &"""<video src="{src}" width="{wide}" aria-label="{label}"{poster} {how}></video>"""
           else: &"""<img src="{src}" width="{wide}" alt="{label}" loading="lazy">"""
  nb.add newNbSvg(svg = el, caption = caption, number = nb.nextFigure)

template nbFilm*(tfile, tlabel: string, tcaption = "", twide = 420, tloops = false) =
  ## A film or a picture in a file of its own: a GIF, a PNG or an MP4, `twide` pixels wide or as wide as the page. Films and GIFs are in
  ## the repository narry-media, and `docs/data/media.json` lists them (decision 0135); a picture may also be in `docs/devlog/data/`.
  ## A JPEG of the same name beside an MP4 is what shows before it is played.
  ## `tloops`: an MP4 that plays by itself, silent, again and again, as a GIF does, and weighs a fifth of one.
  ## `tlabel` says what it shows, for who cannot see it.
  nb.addFilm(tfile, tlabel, tcaption, twide, tloops)

proc siteDrawing*(options = drawOptions()): DrawOptions =
  ## The options of a drawing of an array on this site: the pages have the colours, so the
  ## drawing carries none of its own.
  result = options
  result.style = false

template nbFigure*(tcaption: string, code: bool, body: untyped) =
  ## A drawing with its caption and, joined under it, the code that drew it, as it is written in the page. `code = false` shows
  ## the drawing alone, for a page that is not about drawing. The code is Nim whose last line gives the SVG text of a drawing, such as
  ## `draw(a, memory = true)`; the page takes the drawing's own colours away and gives it the
  ## colours of the look (`withoutStyle`). A name in code that is shown is declared there, or in code the page
  ## shows: a reader cannot follow `draw(a)` without `a`, and the page does not build.
  let figureCode = if code: getCode(body) else: ""
  let unseen = hiddenNames(figureCode, readFile(nb.doc.thisFile.string))
  doAssert unseen.len == 0, "nbFigure: the reader cannot see " & unseen.join(", ") & ": declare it in the figure or in a block of code"
  let figureSvg: string = block:
    body
  nb.addSvg(withoutStyle(figureSvg), tcaption, figureCode)

template nbFigure*(tcaption: string, body: untyped) =
  ## `nbFigure` with its code.
  nbFigure(tcaption, true, body)

proc declares(line, name: string): bool =
  ## Whether a line without indentation starts the declaration of `name`, or starts with `name` itself.
  var rest = line
  for word in ["proc ", "func ", "template ", "macro ", "iterator ", "let ", "const ", "var ", "type "]:
    if line.startsWith(word):
      rest = line[word.len .. ^1]
      break
  rest.startsWith(name) and (rest.len == name.len or rest[name.len] notin IdentChars or name[^1] notin IdentChars)

proc declaration(lines: seq[string]; name, file: string): string =
  ## A declaration of a Nim file, as it is written there, with the lines indented under it.
  var i = 0
  while i < lines.len and not lines[i].declares(name): inc i
  doAssert i < lines.len, "codeOf: " & file & " has no " & name
  result = lines[i]
  for j in i + 1 ..< lines.len:
    if lines[j].len > 0 and lines[j][0] notin {' ', ')', ']', '}'}: break
    result.add "\n" & lines[j]
  result = result.strip(leading = false)

proc codeFrom*(notebook, file: string; names: varargs[string]): string =
  ## What `codeOf` gives, for the notebook at the path `notebook`.
  let data = notebook.parentDir / "data" / notebook.splitFile.name / file
  let full = if file.len == 0: notebook elif fileExists(data): data else: repoDir / file
  doAssert fileExists(full), "codeOf: no file " & file
  let path = full.relativePath(repoDir).replace('\\', '/')
  let lines = readFile(full).splitLines
  var parts: seq[string] = @[]
  for name in names: parts.add declaration(lines, name, path)
  let where = if file.len == 0: "In the notebook of this page" else: "In"
  &"\n{where} [`{path.extractFilename}`]({repoUrl}/blob/main/{path}):\n\n```nim\n" & parts.join("\n\n") & "\n```\n"

template codeOf*(file: string; names: varargs[string]): string =
  ## Declarations of a Nim file as Markdown: a link to the file and their code, read when the page
  ## is built, so it is the code that ran. `file` is in the post's data folder, or a path from the
  ## root of the repository; `""` is the notebook itself. A name is a procedure, a type or a value
  ## declared at the start of a line.
  codeFrom(nb.doc.thisFile.string, file, names)

template nbHowMade*(ttext: string) =
  ## The fold under an interesting picture that says how it was made (Pietro, 25 December 2026):
  ## Markdown with the steps in words, the code (`codeOf`) and the references. A picture of
  ## `nbFigure` shows its code already.
  nbFold "How this picture was made":
    nbText ttext

newNbBlock(NbShown):
  code: string
  printed: string
  toHtml:
    (if blk.code.len > 0: "<pre><code class=\"nohighlight nim hljs\">" & highlightNim(blk.code) & "</code></pre>" else: "") &
      (if blk.printed.len > 0: "<pre class=\"nb-output\">" & esc(blk.printed) & "</pre>" else: "")

template nbShown*(tcode, tprinted: string) =
  ## Nim code and what it prints, for code that was run somewhere else than in the page: the
  ## examples of the user guide, which `tools/guide.nim` runs on the three targets. It looks
  ## as `nbCode` does.
  nb.add newNbShown(code = tcode.strip, printed = tprinted.strip(leading = false))

proc mathsHead(pageFile: string): string =
  ## What a page with formulas adds to its head: KaTeX, from `docs/assets/katex/` (nothing remote), and a few lines
  ## that draw each formula once the page is read. With `-d:singleFile`, all of it inlined, the fonts too.
  const draw = """<script>document.addEventListener("DOMContentLoaded",function(){document.querySelectorAll(".maths-tex").forEach(function(el){try{katex.render(el.getAttribute("data-tex"),el,{displayMode:true,throwOnError:false})}catch(e){}})})</script>"""
  let dir = assetsDir / "katex"
  when singleFile:
    var css = readFile(dir / "katex.min.css")
    for kind, file in walkDir(dir / "fonts"):
      let name = "fonts/" & file.extractFilename
      if name in css: css = css.replace("url(" & name & ")", "url(data:font/woff2;base64," & encode(readFile(file)) & ")")
    "<style>" & css & "</style>\n<script>" & readFile(dir / "katex.min.js") & "</script>\n" & draw
  else:
    &"""<link rel="stylesheet" href="{assetHref("katex/katex.min.css", pageFile)}">""" & "\n" &
      &"""<script defer src="{assetHref("katex/katex.min.js", pageFile)}"></script>""" & "\n" & draw

newNbBlock(NbMath):
  tex: string
  caption: string
  toHtml:
    "<figure class=\"maths\"><div class=\"maths-tex\" data-tex=\"" & esc(blk.tex) & "\"><code>" & esc(blk.tex) & "</code></div>" &
      (if blk.caption.len > 0: "<figcaption>" & inline(blk.caption) & "</figcaption>" else: "") & "</figure>"

template nbMath*(ttex: string, tcaption = "") =
  ## A formula on a line of its own, written in LaTeX and drawn by KaTeX in the reader's browser, from the site's own
  ## assets (Pietro, 25 December 2026: nimib's `useLatex` takes KaTeX from another site). Without JavaScript the
  ## reader sees the LaTeX. `tcaption`, in Markdown, says what the letters are. The first formula of a page adds
  ## KaTeX to its head.
  if nb.doc.context{"maths"}.isNil:
    nb.doc.context["maths"] = %true
    nb.doc.context["stylesheet"] = %(nb.doc.context["stylesheet"].getStr & "\n" & mathsHead(nb.doc.filename))
  nb.add newNbMath(tex = ttex.strip, caption = tcaption)

template nbAppScriptJs*(tjs: string) =
  ## The script of an interactive figure, as JavaScript that was already compiled from Nim
  ## (`nbAppScript` compiles a file beside the notebook).
  nb.add newNbAppScript(js = tjs)

template nbMermaid*(text: string, caption = "") =
  ## A diagram drawn by nimaki from Mermaid text when the page is built, in the colours of the
  ## look (`.pele` in theme.nim), with its caption, and its text folded under it.
  let drawing = try: nimaki.render(text).svg
                except CatchableError as e: raiseAssert "nbMermaid: nimaki cannot draw it: " & e.msg & "\n" & text
  nbSvg drawing, caption
  nbFold "The Mermaid text of this diagram":
    nbText "```mermaid\n" & text.strip & "\n```\n"

proc plainTimeline*(text: string): string =
  ## A Mermaid timeline as a plain line: years on the left, a mark for each on the line, and on the right a name in bold
  ## with a phrase under it. nimaki draws it as it draws every timeline; `.plain` in theme.nim hides its boxes and moves
  ## the texts, and here the mark typed before a year becomes a class, and the space where the boxes were is cut.
  const
    wide = 528   ## how wide nimaki draws a timeline that runs down the page
    cut = 144    ## what is empty on its left once the boxes are hidden, and
    keep = 376   ## what is left of it
  let bad = "nbTimeline: "
  doAssert text.strip.startsWith("timeline TD"), bad & "the text must start with `timeline TD`"
  let drawing = try: nimaki.render(text, RenderOptions(fontSize: some(15.0)))
                except CatchableError as e: raiseAssert bad & "nimaki cannot draw it: " & e.msg & "\n" & text
  let size = " 0 " & $wide & " " & $drawing.height.int & "\" width=\"" & $wide & "\""
  doAssert "viewBox=\"0" & size in drawing.svg, bad & "nimaki draws another width now: look at `wide`, `cut` and `.plain` in theme.nim"
  result = drawing.svg.replace("viewBox=\"0" & size, "viewBox=\"" & $cut & " 0 " & $keep & " " & $drawing.height.int & "\" width=\"" & $keep & "\"")
  result = result.replace("class=\"pele pele-timeline\"", "class=\"pele pele-timeline plain\"")
  for (mark, name) in [("■", "square"), ("◆", "diamond"), ("○", "ring")]:
    result = result.replace("pele-period\" data-id=\"" & mark & " ", "pele-period is-" & name & "\" data-id=\"").replace(">" & mark & " ", ">")
  doAssert result.count("pele-period is-") == result.count("pele-period"), bad & "every year needs its mark before it: ■, ◆ or ○"

template nbTimeline*(text: string, caption = "") =
  ## A timeline written as Mermaid text and drawn by nimaki as a plain line that fits a phone. Its first line is
  ## `timeline TD`, then one line for each event: a mark, a year, a name and a phrase, `■ 1956 : Fortran<br>DIMENSION`.
  ## The mark is a square (■), a diamond (◆) or a ring (○), and the caption says what each means. No `section`.
  nbSvg plainTimeline(text), caption
  nbFold "The Mermaid text of this diagram":
    nbText "```mermaid\n" & text.strip & "\n```\n"

# --------------------------------------------------------------------------- interactive figures
#
# A figure that answers when it is pressed. Its code is Nim, compiled with `nim js` when the
# page is built and inlined in the page (no remote assets, and it works in a single file): the
# code fills every `<div class="app" data-app="NAME">` it knows. What the figure shows before
# the script runs (or without JavaScript) is `still`, a drawing made at build time.

newNbBlock(NbInteractive):
  app: string
  still: string
  caption: string
  number: int
  toHtml:
    figureOpen("interactive", blk.number) & &"""<div class="app" data-app="{esc(blk.app)}">{blk.still}</div>""" &
      figureCaption(blk.caption, blk.number) & "</figure>"

template nbInteractive*(tapp: string, tstill = "", tcaption = "") =
  ## An interactive figure, filled by the script of `nbAppScript`: `tapp` is the name the script
  ## looks for, `tstill` what is shown until it runs, `tcaption` a caption in Markdown.
  nb.add newNbInteractive(app = tapp, still = tstill, caption = tcaption, number = nb.nextFigure)

newNbBlock(NbAppScript):
  js: string
  toHtml:
    "<script>\n" & blk.js.replace("</script", "<\\/script") & "\n</script>"

func jsOf(nimFile: string): string =
  ## Where the JavaScript of a program goes: a name of its own, because most of them are called app.nim.
  getTempDir() / (libraryName & "_" & toHex(hash(nimFile.normalizedPath)) & "_" & nimFile.extractFilename.changeFileExt("js"))

proc jsCommand(nimFile: string): string =
  "nim js -d:release --hints:off --warnings:off --nimcache:" & quoteShell(jsOf(nimFile) & ".cache") &
    " --out:" & quoteShell(jsOf(nimFile)) & " " & quoteShell(nimFile.normalizedPath)

var compiledJs: HashSet[string]   ## the programs that `compileAllJs` compiled in this build

proc compileJs*(nimFile: string): string =
  ## The JavaScript of a Nim program, compiled now with `nim js -d:release`, unless `compileAllJs` has just done it.
  if nimFile.normalizedPath notin compiledJs:
    let (output, code) = execCmdEx(jsCommand(nimFile))
    doAssert code == 0, "nbAppScript: nim js failed on " & nimFile & "\n" & output
  result = readFile(jsOf(nimFile))

proc compileAllJs*(docs: string) =
  ## Compiles the program of every `nbAppScript "..."` under `docs` at once, one for each core, before the pages ask for them one
  ## at a time. One that fails is left to its page, which compiles it again and says what is wrong.
  var programs: seq[string]
  for page in walkDirRec(docs):
    if not page.endsWith(".nim"): continue
    for line in lines(page):
      if not line.startsWith("nbAppScript"): continue
      let parts = line.split('"')
      if parts.len < 3: continue
      let program = normalizedPath(page.parentDir / parts[1])
      if fileExists(program) and program notin programs: programs.add program
  discard execProcesses(programs.mapIt(jsCommand(it) & " > /dev/null 2>&1"), options = {poUsePath, poEvalCommand}, n = countProcessors(),
    afterRunEvent = proc (i: int, p: Process) =
      if p.peekExitCode == 0: compiledJs.incl programs[i])

template nbAppScript*(nimFile: string) =
  ## Compiles `nimFile` (a path beside the notebook) with `nim js` and puts its JavaScript in
  ## the page, once, after the figures it fills.
  nb.add newNbAppScript(js = compileJs(nb.doc.thisFile.string.parentDir / nimFile))

newNbBlock(NbAppLater):
  source: string
  toHtml:
    "<div><i hidden data-later=\"" & blk.source & "\"></i></div>"

template nbAppScriptLater*(nimFile, name: string) =
  ## `nbAppScript` for a large figure on a page that many open: its JavaScript goes in a file of its own, `docs/assets/apps/<name>.js`
  ## (not committed), which the page asks for when the reader comes near. It goes right after its figure.
  when defined(singleFile): nbAppScript(nimFile)
  else:
    createDir(docsDir / "assets" / "apps")
    let program = compileJs(nb.doc.thisFile.string.parentDir / nimFile)
    writeFile(docsDir / "assets" / "apps" / name & ".js", program)
    nb.add newNbAppLater(source = assetHref("apps/" & name & ".js", nb.doc.filename.string, program))
    nb.add newNbAppScript(js = compileJs(docsDir / "later_app.nim"))

# --------------------------------------------------------------------------- the visitors

newNbBlock(NbVisitors):
  shared: string
  toHtml:
    let address = blk.shared & (if '?' in blk.shared: "&" else: "?") & "embed=true&background=transparent&theme="
    &"""<div class="visitors"><iframe plausible-embed title="The dashboard of this site's visitors" scrolling="no" data-src="{esc(address)}"></iframe></div>""" & """<script>
(function () {
  var frame = document.querySelector('.visitors iframe'), root = document.documentElement, shown = '';
  function show() {
    var look = root.dataset.look === 'dark' ? 'dark' : 'light';
    if (look !== shown) frame.src = frame.dataset.src + (shown = look);
  }
  show();
  new MutationObserver(show).observe(root, { attributes: true, attributeFilter: ['data-look'] });
})();
</script><script async src="https://plausible.io/js/embed.host.js"></script>"""

template nbVisitors*() =
  ## The dashboard of the site's visitors on Plausible, in the light or the dark mode of the page. It needs `plausibleShared` (docs/library.nim), a
  ## shared link without a password, because Plausible lets no other site show its public address.
  nb.add newNbVisitors(shared = plausibleShared)

# ------------------------------------------------------------------------ a look beside another
#
# The blocks of the post *The look, iterated*: a look is data (`LookCandidate`, theme.nim), shown
# as a small page in a frame, in light and in dark, whatever the page itself wears.

func looksStyle(looks: openArray[LookCandidate]): string =
  ## The classes that give an element a look's colours, shapes or fonts, and the faces of its
  ## fonts: the page that shows looks carries them itself, so it does not depend on the theme.
  result = "<style>\n"
  for (family, file, weight, style) in postFaces:
    result.add &"@font-face{{font-family:'{family}';src:url(FONTS/{file}) format('woff2');" &
      &"font-weight:{weight};font-style:{style};font-display:swap}}\n"
  for c in looks:
    result.add &".colours-{c.id} {{ {c.coloursCss} }}\n.colours-{c.id}.dark {{ {c.coloursCss(dark = true)} }}\n"
    result.add &".shapes-{c.id} {{ {c.shapesCss} }}\n.fonts-{c.id} {{ {c.fontsCss} }}\n"
  result.add "</style>"

newNbBlock(NbLooksStyle):
  styleText: string
  toHtml:
    blk.styleText

template nbLooks*(looks: openArray[LookCandidate]) =
  ## Once in a page that shows looks, before the first of them: what `nbLookSpecimen` and
  ## `nbFontSample` need (it shows nothing itself).
  nb.add newNbLooksStyle(styleText = looksStyle(looks).replace("FONTS", assetHref("fonts", nb.doc.filename)))

func specimenPage(c: LookCandidate, mode: string): string =
  let nimCode = highlightNim("let a = arange(6).reshape(2, 3)\necho a.sum(axis = 0)  # [3, 5, 7]")
  &"""<div class="specimen colours-{c.id} shapes-{c.id} fonts-{c.id}{(if mode == "dark": " dark" else: "")}">""" &
    &"""<div class="masthead"><span class="wordmark">{c.wordmark}{libraryName}</span>""" &
    &"""<span class="section">{esc(c.name)}</span><span class="cadence">{mode}</span></div>""" &
    "<h2>Two shapes become one</h2>" &
    "<p>Broadcasting stretches a shape of <code>(3, 1)</code> over one of <code>(1, 4)</code>, " &
    "as <a>the standard</a> says.</p>" &
    """<div class="note reference"><span class="head">The reference</span><p>NumPy answers with a shape of (3, 4).</p></div>""" &
    """<div class="note nim"><span class="head">Nim</span><p>The same code on Nim 2 and on Nimony.</p></div>""" &
    """<ol class="pipeline"><li class="done">creation</li><li class="started">broadcasting</li><li>linear algebra</li></ol>""" &
    &"""<pre><code class="nohighlight nim hljs">{nimCode}</code></pre>""" &
    """<div class="md-table"><table><thead><tr><th>function</th><th>Nim 2</th><th>Nimony</th></tr></thead><tbody>""" &
    """<tr><td><code>sum</code></td><td><span class="status done">done</span></td><td><span class="status done">done</span></td></tr>""" &
    """<tr><td><code>matmul</code></td><td><span class="status started">started</span></td><td><span class="status">planned</span></td></tr>""" &
    "</tbody></table></div><hr></div>"

newNbBlock(NbLookSpecimen):
  id: string
  name: string
  light: string
  dark: string
  toHtml:
    &"""<div class="looks-pair" role="img" aria-label="A small page in the look {esc(blk.name)}, in light and in dark">""" &
      &"""<div aria-hidden="true" style="display:contents">{blk.light}{blk.dark}</div></div>""" &
      &"""<p class="looks-caption">{esc(blk.name)}, light and dark.</p>"""

template nbLookSpecimen*(c: LookCandidate) =
  ## A look as a small page in a frame: its wordmark, a heading, text, two notes, three steps,
  ## code and a table, once in light and once in dark. Needs `nbLooks` before it.
  nb.add newNbLookSpecimen(id = c.id, name = c.name, light = specimenPage(c, "light"), dark = specimenPage(c, "dark"))

newNbBlock(NbFontSample):
  id: string
  who: string
  toHtml:
    &"""<div class="font-sample fonts-{blk.id}"><p class="who">{esc(blk.who)}</p>""" &
      """<p class="big">A 3 by 4 array holds 12 numbers</p>""" &
      """<p class="text">The text of a post is set like this: <em>emphasis is italic</em>, <strong>strong is heavier</strong>, """ &
      """and figures sit in a line, 0 1 2 3 4 5 6 7 8 9. Is the l of float64 a 1, and is O a 0?</p>""" &
      """<pre><code>a[1, 0:3] = [0.5, 1e-3, 100]  # Il1 O0 -> != </code></pre></div>"""

template nbFontSample*(c: LookCandidate) =
  ## The three typefaces of a look (headings, text, code) in the colours the page wears.
  nb.add newNbFontSample(id = c.id, who = c.name & ": " & c.fontNames.join(", "))

# ------------------------------------------------------------------------ the look, shown on its page

type PaletteRow* = object
  ## A colour of the look for `nbPalette`: its name in the rules (`primary` is `var(--primary)`), what it is for, and its value in each mode
  ## as a CSS colour, such as `light.primary` of `theme.nim`.
  name*, what*, light*, dark*: string

newNbBlock(NbPalette):
  rows: seq[PaletteRow]
  toHtml:
    var items = ""
    for r in blk.rows:
      items.add "<li><span class=\"chips\">"
      for (mode, value) in [("light", r.light), ("dark", r.dark)]:
        items.add &"""<i class="{mode}" style="--chip:{esc(value)}"></i>"""
      items.add &"""</span><span class="words"><b>{esc(r.name)}</b> {inline(r.what)} """
      if r.light.startsWith("#"): items.add &"""<code>{esc(r.light)}</code> <code>{esc(r.dark)}</code>"""
      items.add "</span></li>"
    &"""<ul class="palette" style="{lookCss(theme.light).replace("--", "--light-")}{lookCss(theme.dark).replace("--", "--dark-")}">{items}</ul>"""

template nbPalette*(trows: seq[PaletteRow]) =
  ## Colours, a row each: the one of the light mode and the one of the dark mode side by side, whatever the page itself wears, the name and what
  ## it is for. In a value, `var(--light-ink)` is the ink of the light mode and `var(--dark-ink)` the one of the dark.
  nb.add newNbPalette(rows = trows)

newNbBlock(NbTypefaces):
  rows: seq[tuple[variable, name, what, sample: string]]
  toHtml:
    var items = ""
    for r in blk.rows:
      items.add &"""<li><p class="face" style="font-family:var(--{esc(r.variable)})">{esc(r.sample)}</p><p class="who"><b>{esc(r.name)}</b> {inline(r.what)}</p></li>"""
    &"""<ul class="typefaces">{items}</ul>"""

template nbTypefaces*(trows: seq[tuple[variable, name, what, sample: string]]) =
  ## Typefaces, one under the other: a line set in each (`variable` is `display`, `font` or `mono`), its name and what it is for.
  nb.add newNbTypefaces(rows = trows)

# -------------------------------------------------------------------------------------- pipeline

type Status* = enum
  ## How far a step, a stage or a module is.
  stPlanned = "planned", stStarted = "started", stDone = "done", stBlocked = "blocked",
  stLeftOut = "left out"  ## of a name of the standard: not here, by a decision

func toStatus*(s: string): Status =
  ## A status from its word; anything unknown is `planned`.
  for st in Status:
    if $st == s.strip.toLowerAscii: return st
  stPlanned

func status*(s: Status): string =
  ## A status as a table cell or a word in a sentence: `<span class="status done">done</span>`.
  &"""<span class="status {($s).replace(' ', '-')}">{s}</span>"""

newNbBlock(NbPipeline):
  stages: seq[string]
  states: seq[string]
  hrefs: seq[string]
  label: string     # a caption above the tiles, such as "Creation functions · 16"
  group: string     # a class for the list, or ""
  toHtml:
    var items = ""
    for i, s in blk.stages:
      let href = if i < blk.hrefs.len: blk.hrefs[i] else: ""
      if href.len > 0:
        items.add &"""<li class="{blk.states[i]} linked" title="{blk.states[i]}"><a href="{esc(href)}">{esc(s)}</a></li>"""
      else:
        items.add &"""<li class="{blk.states[i]}" title="{blk.states[i]}">{esc(s)}</li>"""
    let cls = if blk.group.len > 0: "pipeline " & blk.group else: "pipeline"
    let aria = if blk.label.len > 0: blk.label else: "The parts of the library and how far each is"
    let caption = if blk.label.len > 0: &"""<p class="pipeline-label">{esc(blk.label)}</p>""" else: ""
    &"""{caption}<ol class="{cls}" aria-label="{esc(aria)}">{items}</ol>"""

proc addPipeline*(nb: var Nb, stages: openArray[(string, Status)]) =
  var names, states: seq[string]
  for (name, st) in stages:
    names.add name
    states.add $st
  nb.add newNbPipeline(stages = names, states = states)

template nbPipeline*(tstages: openArray[(string, Status)]) =
  ## The steps, in order, as tiles: grey (planned), glowing purple (started), malachite
  ## (done). `nbPipeline [("concepts", stStarted), ("creation", stPlanned)]`.
  nb.addPipeline(tstages)

proc addPipeline*(nb: var Nb, stages: openArray[(string, Status, string)], label = "", kind = "") =
  var names, states, hrefs: seq[string]
  for (name, st, href) in stages:
    names.add name
    states.add $st
    hrefs.add href
  nb.add newNbPipeline(stages = names, states = states, hrefs = hrefs, label = label, group = kind)

template nbPipeline*(tstages: openArray[(string, Status, string)], label = "", kind = "") =
  ## The same tiles, each a link: `nbPipeline [("creation", stDone, "../coverage/#creation")]`,
  ## with a caption above them (`label`); `kind` is a class for the list.
  nb.addPipeline(tstages, label, kind)

# ---------------------------------------------------------------------------------------- phases

const postKinds* = ["research", "plan", "build", "tooling", "performance", "side", "release"]
  ## `side` is a side quest (the page Side quests has the guidelines)

type PhaseTile* = object
  ## A phase of the roadmap at a glance: `atAGlance` in `site.nim` makes them.
  title*, gives*, href*: string
  status*: Status
  steps*: seq[tuple[kind: string, status: Status, post, title, gives: string]]
    ## one for each step, in the order of the roadmap; the kind is its post's, `post` the post's slug or "",
    ## `gives` what a step that is not done will give, in a line, or ""
  quests*: seq[tuple[status: Status, post, title, gives: string]]
    ## the side quests, counted apart: the ones that ran beside the phase and, in the phase under way, the ones that come next
  ideas*: tuple[text, href: string]  ## a second link at the end of the sheet, to the side quests nobody has picked yet, or ""
  now*: seq[string]     ## the titles of the steps under way
  posts*: seq[tuple[slug, title, lede, kind, reference: string]]
    ## what the sheet unfolds, in the order they were written, before the steps that are not done
  unfolds*: bool        ## or the sheet is a link to `href`

func count(n: int, what: string): string = $n & " " & what & (if n == 1: "" else: "s")

newNbBlock(NbPhases):
  phases: seq[PhaseTile]
  devlog: string
  toHtml:
    var items = ""
    var met: seq[string]   # the kinds the legend names
    var waiting = false
    for p in blk.phases:
      let slugs = p.posts.mapIt(it.slug)
      func tile(kind: string, status: Status, row: string): string =
        ## `row` names the row of the list that the tile flies to.
        let link = if row.len > 0: &""" data-row="{esc(row)}"""" else: ""
        &"""<i class="{kind} {($status).replace(' ', '-')}"{link}></i>"""
      func rowOf(post: string): string = (if post in slugs: post else: "")
      func aheadRow(row, kind, title, gives: string, status: Status): string =
        ## What is not done yet: its square, its title and, pressed, what it will give.
        let words = &"""<i class="{kind} {($status).replace(' ', '-')}"></i><span class="words"><span class="ref">{kind}</span> {inline(title)}</span>"""
        &"""<li class="ahead" data-row="{row}">""" & (
          if gives.len > 0: &"""<details><summary>{words}</summary><p>{inline(gives)}</p></details></li>"""
          else: &"""<div class="row">{words}</div></li>""")
      var tiles, quests, ahead = ""
      var done = 0
      for i, s in p.steps:
        if s.status == stDone: inc done
        else: waiting = true
        if s.kind notin met: met.add s.kind
        if p.unfolds and s.status != stDone and not p.posts.anyIt(it.slug == s.post):   # a step under way may have its post already
          let row = "step-" & $(i + 1)
          tiles.add tile(s.kind, s.status, row)
          ahead.add aheadRow(row, s.kind, s.title, s.gives, s.status)
        else: tiles.add tile(s.kind, s.status, rowOf(s.post))
      if p.quests.len > 0:
        if "side" notin met: met.add "side"
        var ran = 0
        for i, q in p.quests:
          if q.status == stDone: inc ran
          else: waiting = true
          if p.unfolds and q.status != stDone:
            let row = "quest-" & $(i + 1)
            quests.add tile("side", q.status, row)
            ahead.add aheadRow(row, "side", q.title, q.gives, q.status)
          else: quests.add tile("side", q.status, rowOf(q.post))
        let counted = (if ran < p.quests.len: $ran & " of " else: "") & count(p.quests.len, "side quest")
        quests = &"""<span class="steps"><span class="mosaic" aria-hidden="true">{quests}</span>""" &
          &"""<span class="count">{counted}</span></span>"""
      let now = if p.now.len > 0: &"""<span class="now">Now: {esc(p.now.join("; "))}</span>""" else: ""
      let name = if p.unfolds: esc(p.title) else: &"""<a href="{esc(p.href)}">{esc(p.title)}</a>"""
      let sheet = &"""<span class="name">{name}</span><span class="gives">{esc(p.gives)}</span>{now}""" &
        &"""<span class="steps"><span class="mosaic" aria-hidden="true">{tiles}</span>""" &
        &"""<span class="count">{done} of {p.steps.len} steps</span></span>{quests}"""
      if p.unfolds:
        let ideas = if p.ideas.text.len > 0: &""" <a href="{esc(p.ideas.href)}">{esc(p.ideas.text)}</a>""" else: ""
        var rows = ""
        for post in p.posts:
          rows.add &"""<li data-row="{post.slug}"><details><summary><i class="{post.kind} done"></i>""" &
            &"""<span class="words"><span class="ref">{post.reference}</span> {inline(post.title)}</span></summary>""" &
            &"""<p>{inline(post.lede)} <a href="{blk.devlog}{post.slug}/">Read the post</a></p></details></li>"""
        items.add &"""<li class="{p.status}"><details><summary>{sheet}</summary><ul class="posts" aria-label="The posts of this phase, in the order they were written, then the steps and the side quests under way and to do">{rows}{ahead}</ul>""" &
          &"""<p class="more"><a href="{esc(p.href)}">This phase in the roadmap</a>{ideas}</p></details></li>"""
      else: items.add &"""<li class="{p.status}">{sheet}</li>"""
    var legend = ""
    for kind in postKinds:
      if kind in met: legend.add &"""<li><i class="{kind} done"></i>{(if kind == "side": "side quest" else: kind)}</li>"""
    if waiting: legend.add """<li><i class="planned"></i>todo</li>"""
    &"""<ul class="phase-kinds" aria-label="What the colours of the tiles mean">{legend}</ul>""" &
      &"""<ol class="phases" aria-label="The phases of the work and how far each is">{items}</ol>"""

# -------------------------------------------------------------------------------- the band of the home page

type Tile* = object
  ## A picture of the band at the top of the home page: `docs/assets/band/<name>.webp`, what it shows, a sentence or two that say what the reader finds
  ## there (at most 150 characters: they stand beside the picture on a phone), and the post it leads to. One that `moves` plays the film `band/<name>.mp4` of narry-media over its picture, when its turn comes.
  name*, title*, what*, href*: string
  moves*: bool

newNbBlock(NbHero):
  title: string
  sub: string
  hint: string
  tiles: seq[Tile]
  folder: string
  toHtml:
    var tiles = ""
    for t in blk.tiles:
      let film = if t.moves: &"""<video src="{mediaUrl}band/{t.name}.mp4" muted playsinline preload="none" aria-hidden="true" tabindex="-1"></video>""" else: ""
      tiles.add &"""<li><a href="{t.href}" title="{esc(t.title)}" data-title="{esc(t.title)}" data-what="{esc(t.what)}"><img src="{blk.folder}/{t.name}.webp" width="360" height="360" alt="{esc(t.title)}">{film}</a></li>"""
    &"""<div class="hero"><h1>{inline(blk.title)}</h1><div class="sub">{markdownToHtml(blk.sub)}</div></div>""" &
      &"""<div class="band"><ul aria-label="Made with narry">{tiles}</ul>""" &
      """<div class="card" hidden aria-live="polite"><div class="picture"><img alt=""><video muted loop playsinline preload="none" aria-hidden="true" tabindex="-1" hidden></video></div><div class="words"><b></b><p></p><a href="">Open the page</a></div></div></div>""" &
      &"""<p class="band-hint"><em>{inline(blk.hint)}</em> <button type="button" hidden>pause</button></p>"""

template nbHero*(ttitle, tsub, thint: string, ttiles: seq[Tile]) =
  ## The top of the home page: a title, a line under it, and a band as wide as the window, two rows of squares that move slowly
  ## sideways. A press makes a square as tall as the band, with its words and the way to its page; `thint`, in italics under
  ## the band, says so. `nbAppScript "band_app.nim"` does the moving. Its page asks for `nbVersion` where the version line may stand.
  for t in ttiles:
    doAssert t.what.len in 1 .. 150, "nbHero: the words of " & t.name & " are " & $t.what.len & " characters"
    doAssert not t.moves or mediaSize("band/" & t.name & ".mp4") > 0, "nbHero: docs/data/media.json has no film band/" & t.name & ".mp4"
  nb.add newNbHero(title = ttitle, sub = tsub, hint = thint, tiles = ttiles, folder = assetHref("band", nb.doc.filename.string))

template nbPhases*(tphases: seq[PhaseTile], tdevlog = "devlog/") =
  ## The phases, a sheet each: its name, what it gives, the steps under way, and a mosaic with a
  ## small tile for every step, in the colour of its kind (full when done, half full under way, an
  ## outline before), under a legend of the kinds. A sheet that `unfolds` shows its posts when pressed, a row
  ## each, which unfolds the post's lede and its link (`tdevlog` is the way to the devlog), then the steps and side quests that are not done, with what each will give, and `nbAppScript "phases_app.nim"` makes the
  ## tiles fly to their rows; any other sheet is a link. `nbPhases loadRoadmap().atAGlance("roadmap/", unfold = true)`.
  nb.add newNbPhases(phases = tphases, devlog = tdevlog)

# ---------------------------------------------------------------------------------- devlog posts

type Post* = object
  ## A devlog post, read from the first lines of its source:
  ## `## devlog: 12 Nov 2026 17:45 research.14 | Title | Lede.` and `## kind: research`.
  slug*, date*, title*, lede*, kind*, file*: string
  reference*: string  ## `research.14`: the code of its kind and its number; never changes (decision 0098)
  hour*: string       ## what orders the posts of a day, never shown: `17:45` (UTC), or the letter of a post of the first three days
  day*: DateTime

newNbBlock(NbGallery):
  label: string
  folder: string
  shown: seq[tuple[picture, slug, tag, title, lede: string]]
  devlog: string
  toHtml:
    var items = ""
    for (picture, slug, tag, title, lede) in blk.shown:
      items.add &"""<li><a href="{blk.devlog}{slug}/"><img src="{blk.folder}/{picture}.webp" width="360" height="360" alt="" loading="lazy"><span>{tag}<b>{inline(title)}</b><span class="says">{inline(lede)}</span></span></a></li>"""
    &"""<ul class="gallery" aria-label="{esc(blk.label)}">{items}</ul>"""

template nbGallery*(what: string, tshown: seq[tuple[picture, slug, tag, title, lede: string]], tdevlog = "../devlog/") =
  ## Posts with a picture each: a square of `docs/assets/band/`, its number (`tag`, by `refTag`), the title and the lede of the post, all of it a link. The
  ## page Side quests shows its shelves so (`docs/made.nim`).
  nb.add newNbGallery(label = what, shown = tshown, devlog = tdevlog, folder = assetHref("band", nb.doc.filename.string))

const firstLine = "the first line must be `## devlog: 26 Dec 2026 17:45 side.17 | title | lede`: the day, the hour (UTC) and the post's number"
let lastLettered = parse("25 Dec 2026", "d MMM yyyy")
  ## until this day a letter ordered the posts, and pull requests were open with one

proc readPost*(path: string): Post =
  ## The post in a source file; `slug` is empty when the file is not a post.
  let lines = readFile(path).splitLines
  if lines.len == 0 or not lines[0].startsWith("## devlog:"): return
  let parts = lines[0]["## devlog:".len .. ^1].split('|')
  doAssert parts.len >= 3, path & ": " & firstLine
  let stamp = parts[0].strip.splitWhitespace
  doAssert stamp.len in 4 .. 5, path & ": " & firstLine
  result = Post(slug: path.splitFile.name.replace('_', '-'), date: stamp[0 .. 2].join(" "),
                title: parts[1].strip, lede: parts[2 .. ^1].join("|").strip, file: path,
                day: parse(stamp[0 .. 2].join(" "), "d MMM yyyy"),
                hour: stamp[3], reference: (if stamp.len > 4: stamp[4] else: ""), kind: "research")
  if lines.len > 1 and lines[1].startsWith("## kind:"):
    result.kind = lines[1]["## kind:".len .. ^1].strip
    doAssert result.kind in postKinds, path & ": kind must be one of " & postKinds.join(", ")
  let timed = result.hour.len == 5 and result.hour[2] == ':' and result.hour[0 .. 1].allCharsInSet(Digits) and
              result.hour[3 .. 4].allCharsInSet(Digits)
  let lettered = result.day <= lastLettered and result.hour.allCharsInSet({'A' .. 'Z'})
  doAssert timed or lettered, path & ": " & firstLine
  if result.reference.len == 0:   # a letter alone: a post begun before there were numbers
    doAssert lettered, path & ": " & firstLine
  else:
    let named = result.reference.split('.')
    doAssert named.len == 2 and kindOf(named[0]).len > 0 and named[1].len > 0 and named[1].allCharsInSet(Digits) and
      named[1][0] != '0', path & ": the number of a post is a code and a number, such as " & kindCode(result.kind) & ".7"

func number(p: Post): int =
  ## The 14 of `research.14`.
  parseInt(p.reference.split('.')[1])

func dayOrder(p: Post): (string, int, string, string) =
  ## The key that orders the posts: the day, then a letter (AA comes after Z) before an hour, then the number.
  (p.day.format("yyyyMMdd"), (if ':' in p.hour: 3 else: p.hour.len), p.hour, p.reference)

proc devlogPosts*(): seq[Post] =
  ## Every post of `docs/devlog/`, newest first (same day: by hour, latest first). Two posts with
  ## one number fail the build, which says the next free one.
  for kind, path in walkDir(docsDir / "devlog"):
    if kind != pcFile or not path.endsWith(".nim") or path.splitFile.name == "index": continue
    let p = readPost(path)
    if p.slug.len > 0: result.add p
  result.sort(proc (a, b: Post): int = cmp(b.dayOrder, a.dayOrder))
  var files: Table[string, string]
  var last: CountTable[string]
  for p in result:
    if p.reference.len > 0:
      let code = p.reference.split('.')[0]
      last[code] = max(last.getOrDefault(code), p.number)
  for p in result:
    if p.reference.len == 0: continue
    let code = p.reference.split('.')[0]
    doAssert p.reference notin files, p.file & " and " & files[p.reference] & " are both " & p.reference &
      ": the next free one here is " & code & "." & $(last[code] + 1) & " (count the open pull requests too)"
    files[p.reference] = p.file

func stamp*(p: Post): string =
  ## `12 Nov 2026`, the date beside the post's number; a post still without one shows its letter.
  p.date & (if p.reference.len > 0: "" else: " " & p.hour)

newNbBlock(NbKinds):
  items: string
  inputs: string
  toHtml:
    &"""{blk.inputs}<ul class="kinds" aria-label="The kinds of post">{blk.items}</ul>"""

const kindMeanings* = [("research", "what exists, and what it teaches"), ("plan", "what comes next"),
  ("build", "a piece of the library"), ("tooling", "what the work stands on"),
  ("performance", "how fast it is, and why"),
  ("side", "a side quest"), ("release", "a version to install")]
  ## The kinds a post can have (`postKinds`), each with what it means, in a few words.

template nbKinds*() =
  ## The legend of the kinds of post: each code as a tag, with what it means.
  var items = ""
  for (k, meaning) in kindMeanings: items.add "<li><span class=\"kind ref " & k & "\">" & kindCode(k) & "</span> " & esc(meaning) & "</li>"
  nb.add newNbKinds(items = items)

func filterTag(kind, text: string): string =
  ## A tag to press: it shows only the posts of `kind` (`all` shows every post). It is the label of a radio button.
  "<label class=\"kind ref " & kind & "\" for=\"only-" & kind & "\">" & text & "</label>"

proc addKindFilter*(nb: var Nb, posts: seq[Post], legend: bool) =
  var count: CountTable[string]
  for p in posts: count.inc p.kind
  var items = "<li>" & filterTag("all", "all " & $posts.len) & "</li>"
  var inputs = ""
  if legend:   # the radio buttons are in the page once; every tag, here and further down, is a label of one
    inputs = "<input class=\"only\" type=\"radio\" name=\"only\" id=\"only-all\" checked aria-label=\"Show every post\">"
    for k in postKinds:
      if k in count: inputs.add "<input class=\"only\" type=\"radio\" name=\"only\" id=\"only-" & k & "\" aria-label=\"Show only the posts of kind " & k & "\">"
  for (k, meaning) in kindMeanings:
    if k notin count: continue
    items.add "<li>" & filterTag(k, kindCode(k) & (if legend: "" else: " " & $count[k])) & (if legend: " " & esc(meaning) else: "") & "</li>"
  for k in postKinds:   # a kind with posts and no line in the legend still has its tag
    var listed = false
    for (known, _) in kindMeanings: listed = listed or known == k
    if k in count and not listed: items.add "<li>" & filterTag(k, kindCode(k) & (if legend: "" else: " " & $count[k])) & "</li>"
  nb.add newNbKinds(items = items, inputs = inputs)

template nbKindFilter*(tposts: seq[Post], legend = false) =
  ## The codes of the posts as tags to press: pressing `side` leaves only the side quests among the
  ## cards (`nbPostCard`) and the tiles (`nbPostDays`) of the page, and `all` brings every post back.
  ## It needs no script: the tags are labels of radio buttons, and the rules are CSS. A page calls it once with
  ## `legend = true`, which also says what each kind means, and then again wherever the tags help, with how many posts each has.
  nb.addKindFilter(tposts, legend)

newNbBlock(NbPostDays):
  items: string
  toHtml:
    &"""<ol class="days" aria-label="The posts, day by day">{blk.items}</ol>"""

proc addPostDays*(nb: var Nb, posts: seq[Post]) =
  var items = ""
  var i = posts.high               # the posts come newest first, a timeline goes the other way
  while i >= 0:
    let day = posts[i].day
    if i < posts.high:
      let quiet = (day - posts[i + 1].day).inDays - 1
      if quiet > 0: items.add "<li class=\"quiet\">" & (if quiet == 1: "a day" else: $quiet & " days") & " without a post</li>"
    var tiles = ""
    var n = 0
    while i >= 0 and posts[i].day == day:
      let p = posts[i]
      let (code, shown) = if p.reference.len > 0: (kindOf(p.reference.split('.')[0]), $p.number) else: (p.kind, p.hour)
      let name = if p.reference.len > 0: p.reference & " · " & p.title else: p.title
      tiles.add &"""<a class="kind-tile {code}" href="{p.slug}/" title="{esc(name)}" aria-label="{esc(name)}">{esc(shown)}</a>"""
      inc n
      dec i
    items.add &"""<li><span class="day">{posts[i + 1].date}<b>{n}</b></span><span class="tiles">{tiles}</span></li>"""
  nb.add newNbPostDays(items = items)

template nbPostDays*(tposts: seq[Post]) =
  ## The posts as a timeline, for the devlog page: a row per day, the oldest first, and a tile per
  ## post with its number, in the colour of its kind and a link to it. Days without a post are one line.
  nb.addPostDays(tposts)

# ----------------------------------------------------------------------------- the pull requests

type ChangeLine* = object
  ## A pull request, or a commit that went to `main` without one, as a line of the page Changelog.
  number*: int                    ## 0 for a commit without a pull request
  commit*: string
  title*, kind*, date*: string    ## `kind` is what the row of `nbChangeSearch` chooses by
  brought*, edited*: seq[tuple[href, reference, kind, title: string]]   ## the posts it brought, and the ones it changed

newNbBlock(NbChanges):
  items: string
  toHtml:
    &"""<ul class="changes">{blk.items}</ul>"""

proc titleHtml(title: string): string =
  ## A title with its Markdown. What stands between backticks is escaped by the Markdown too, so it is escaped once here.
  inline(esc(title)).multiReplace(("&amp;quot;", "&quot;"), ("&amp;lt;", "&lt;"), ("&amp;gt;", "&gt;"), ("&amp;amp;", "&amp;"))

template nbChanges*(tchanges: seq[ChangeLine]) =
  ## Pull requests, a line each: what changed, then its number (a link to it on GitHub), its day, and the posts that are new
  ## with it or changed by it. A new post is there by its title too, so the line above says only what changed.
  var items = ""
  for c in tchanges:
    items.add "<li data-kind=\"" & c.kind & "\"" & " data-new=\"" & c.brought.mapIt(it.kind).join(" ") & "\" data-changed=\"" & c.edited.mapIt(it.kind).join(" ") & "\">" & titleHtml(c.title) & " <span class=\"of\">" &
      (if c.number > 0: "<a href=\"" & repoUrl & "/pull/" & $c.number & "\">#" & $c.number & "</a>"
       else: "<a href=\"" & repoUrl & "/commit/" & c.commit & "\">" & c.commit[0 .. 6] & "</a> · no pull request") & " · " & c.date
    for (what, posts) in [("new", c.brought), ("changed", c.edited)]:
      if posts.len > 0: items.add " · <b>" & what & "</b>"
      for p in posts: items.add " <a href=\"" & p.href & "\">" & refTag(p.reference, p.kind) & "</a>"
    for p in c.brought:   # the post by its own name, unless the line above has it already
      if p.title.multiReplace(("`", ""), ("?", "")).toLowerAscii notin c.title.multiReplace(("`", ""), ("?", "")).toLowerAscii:
        items.add " <a class=\"post\" href=\"" & p.href & "\">" & titleHtml(p.title) & "</a>"
    items.add "</span></li>"
  nb.add newNbChanges(items = items)

newNbBlock(NbChangeSearch):
  kinds: string
  codes: string
  toHtml:
    &"""<div class="app change-search" data-app="changes" data-kinds="{esc(blk.kinds)}" data-codes="{esc(blk.codes)}"></div>"""

template nbChangeSearch*(tkinds: openArray[(string, string)]) =
  ## A field to search the lists after it on the page, a row to choose one kind of change, each `(kind, name)`, and the kinds of
  ## post as tags to press, as in `nbKindFilter`, for the changes that brought or edited a post of that kind. Its program is
  ## docs/changelog_app.nim, so the page calls `nbAppScript` too; without JavaScript nothing is shown here, and the lists are whole.
  nb.add newNbChangeSearch(kinds = tkinds.mapIt(it[0] & "=" & it[1]).join(";"),
    codes = kindMeanings.mapIt(it[0] & "=" & kindCode(it[0])).join(";"))

# -------------------------------------------------------------------------------------- the page

const visitScript = when plausibleSite.len == 0: "" else: """<!-- Privacy-friendly analytics by Plausible -->
<script>
(function () {
  if (location.href.indexOf('""" & siteUrl & """') !== 0) return;   // only the site itself: no preview, no copy, no build on a laptop
  // Plausible's own lines, as it gives them for this site
  window.plausible=window.plausible||function(){(plausible.q=plausible.q||[]).push(arguments)},plausible.init=plausible.init||function(i){plausible.o=i||{}};
  // The address without what follows #: the playground keeps a reader's program there. Some figures are forms: a press on one is not a message sent
  plausible.init({ formSubmissions: false, transformRequest: function (sent) { sent.u = sent.u.split('#')[0]; return sent; } });
  // A film that a reader starts, once for each film and visit to the page. The ones that play by themselves have no controls
  var played = {};
  document.addEventListener('play', function (e) {
    var film = e.target;
    if (film.tagName !== 'VIDEO' || !film.controls || played[film.currentSrc]) return;
    played[film.currentSrc] = true;
    plausible('Film', { props: { film: film.currentSrc.split('/').slice(-2).join('/') } });
  }, true);
  var s = document.createElement('script');
  s.async = true;
  s.src = '""" & plausibleScript & """';
  document.head.appendChild(s);
})();
</script>"""
  ## At the end of the head of every page: Plausible's script, which counts a visit without cookies (decision 0140).

func headOther(blk: JsonNode, nb: Nb): string = visitScript
  ## What the site adds to nimib's head: the partial `head_other`, the name that nimib's own sites use for it.

func pageHead(blk: JsonNode, nb: Nb): string =
  ## nimib's head with the partial `head_other` at its end. Up to nimib 0.3 nimib looked for one by itself, as a file `head_other.mustache`;
  ## 0.4 has no place for it (the page Upstream debt).
  let head = headToHtml(blk, nb)
  let at = head.rfind("</head>")
  head[0 ..< at] & nb.renderPartial("head_other", blk) & "\n" & head[at .. ^1]

const lookHeadScript = """<script>
(function () {
  var look = 'light';
  try {
    var q = new URLSearchParams(location.search).get('look');
    if (q === 'light' || q === 'dark') localStorage.setItem('""" & libraryName & """-look', q);
    var kept = localStorage.getItem('""" & libraryName & """-look');
    look = q || kept ||
      (window.matchMedia && matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light');
  } catch (e) {}
  document.documentElement.dataset.look = (look === 'dark') ? 'dark' : 'light';
})();
</script>"""

const bodyScript = """<script>
(function () {
  var root = document.documentElement;
  var b = document.querySelector('button.look');
  if (!b) return;
  function show() {
    var dark = root.dataset.look === 'dark';
    b.title = dark ? 'Switch to the light look' : 'Switch to the dark look';
    b.setAttribute('aria-label', b.title);
  }
  b.hidden = false;
  b.addEventListener('click', function () {
    root.dataset.look = root.dataset.look === 'dark' ? 'light' : 'dark';
    try { localStorage.setItem('""" & libraryName & """-look', root.dataset.look); } catch (e) {}
    show();
  });
  show();
})();
(function () {
  // a link to something inside a closed fold (nbFold), or to the folded contents, opens it, then goes there
  var folds = 'details.fold, details.toc';
  function reveal() {
    var id = decodeURIComponent(location.hash.slice(1));
    var el = id && document.getElementById(id);
    if (!el) return;
    var shut = false;
    for (var d = el.closest(folds); d; d = d.parentElement && d.parentElement.closest(folds)) {
      if (!d.open) { d.open = true; shut = true; }
    }
    if (shut) el.scrollIntoView();
  }
  window.addEventListener('hashchange', reveal);
  reveal();
})();
(function () {
  // the link after the title of a section copies its address, and the page stays where it is
  document.addEventListener('click', function (e) {
    var a = !e.defaultPrevented && e.target.closest && e.target.closest('a.here');   // in Bubble Star, a link is pointed at, not pressed
    if (!a || e.ctrlKey || e.metaKey || e.shiftKey || e.altKey) return;
    e.preventDefault();
    var address = location.href.split(/[?#]/)[0] + a.getAttribute('href');
    try { history.replaceState(null, '', a.getAttribute('href')); } catch (e) {}   // in the address bar too
    function said(word) {
      a.dataset.said = word;
      clearTimeout(a.saying);
      a.saying = setTimeout(function () { delete a.dataset.said; }, 2000);
    }
    function byHand() {   // a browser that does not let a page write to the clipboard
      var area = document.createElement('textarea'), ok = false;
      area.value = address;
      area.style.cssText = 'position:fixed;top:0;opacity:0';
      document.body.appendChild(area);
      area.select();
      try { ok = document.execCommand('copy'); } catch (e) {}
      area.remove();
      said(ok ? 'link copied' : 'link in the address bar');
    }
    if (navigator.clipboard) navigator.clipboard.writeText(address).then(function () { said('link copied'); }, byHand);
    else byHand();
  });
})();
</script>"""

func pageText(blk: JsonNode, nb: Nb): string =
  wrapTables(highlightFences(swatchCodes(addHeadingIds(markdownToHtml(blk{"text"}.getStr), nb.doc.context{"numbered"}.getBool))))

func pageHeader(blk: JsonNode, nb: Nb): string =
  ## One line, always in sight: the mark and the name, a link home on every page but home; the part of the site,
  ## a link to its page when the page is inside it (a post); then an icon each for the contents, on a page that has them,
  ## Bubble Star (its script finds the button), the light or the dark mode, and GitHub.
  let c = nb.doc.context
  func linked(class, href, inner: string): string =
    if href.len > 0: &"""<a class="{class}" href="{href}">{inner}</a>"""
    else: &"""<span class="{class}">{inner}</span>"""
  let section = c{"section"}.getStr
  "<header>\n<nav class=\"masthead\">" &
    linked("wordmark", c{"home_href"}.getStr, wordmarkSvg & libraryName) &   # the mark: four tiles, a 2 by 2 array (theme.nim)
    (if section.len > 0: linked("section", c{"section_href"}.getStr, esc(section)) else: "") &
    "<span class=\"grow\"></span>" &
    (if c{"toc"}.getBool: """<a class="tool contents" href="#contents" title="Contents" aria-label="Contents"></a>""" else: "") &
    (if c{"review"}.getBool: """<button type="button" class="tool review" data-bubble-star hidden></button>""" else: "") &
    """<button type="button" class="tool look" hidden></button>""" &
    &"""<a class="tool repo" href="{repoUrl}" title="GitHub" aria-label="The repository on GitHub"></a></nav>""" &
    "\n</header>"

newNbBlock(NbBarIcons):
  toHtml:
    const icons = [
      ("contents", "Contents", "goes to the contents of the page. A page without contents does not have it."),
      ("review", "Bubble Star", "opens a review of the page, to comment on it, and closes it. It is purple while the review is open."),
      ("look", "Moon or sun", "changes to the dark mode, or back to the light one."),
      ("repo", "GitHub", "leads to the repository.")]
    var items = ""
    for (class, name, what) in icons:
      items.add &"""<li><span class="tool {class}" aria-hidden="true"></span><span><b>{name}</b> {what}</span></li>"""
    &"""<ul class="bar-icons">{items}</ul>"""

template nbBarIcons*() =
  ## The four icons of the bar at the top of every page (`pageHeader`), each with what it does.
  nb.add newNbBarIcons()

# ------------------------------------------------------------------------------------ built with
# Every post ends with everything else it was built with (Pietro, 24 December 2026; yammy's docs
# do it with their page *How docs are made*): the files of its data folder, and any other file
# the post names with `nb.builtWith`, each folded, read from the repository when the page is
# built. `usePost` finds the folder: a post has nothing to do for it.

const
  builtShownLines = 400     # a longer file shows its first lines and links the rest
  builtFirstLines = 40

func firstSentence(text: string): string =
  ## The first sentence of a comment: up to a full stop that ends a line or is followed by a space.
  let t = text.splitWhitespace.join(" ")
  for i, c in t:
    if c in {'.', ':'} and (i == t.high or t[i + 1] == ' '):
      return t[0 ..< i] & "."
  t

proc aboutFile*(path, text: string): string =
  ## What a file says it is: the first sentence of the comment at its top (`##` in Nim, `#` in a
  ## script, `//` in JavaScript, the docstring in Python, `"about"` in JSON), or "".
  let ext = path.splitFile.ext
  var lines: seq[string] = @[]
  case ext
  of ".json":
    try:
      let j = parseJson(text)
      if j.kind == JObject: return firstSentence(j{"about"}.getStr)
    except CatchableError: discard
    return ""
  of ".nim", ".nims":
    for line in text.splitLines:
      if line.startsWith("## port-") or line.startsWith("## devlog:") or line.startsWith("## kind:"): continue
      if line.startsWith("##") and line.len > 2: lines.add line[2 .. ^1]
      elif lines.len > 0 or not line.startsWith("##"): break
  of ".py", ".sh":
    var inScript = false   # the block `# /// script` ... `# ///` of a uv script is not a comment
    var inDoc = false
    for line in text.splitLines:
      if inDoc:
        if "\"\"\"" in line:
          lines.add line.split("\"\"\"")[0]
          break
        lines.add line
      elif line.startsWith("#!"): continue
      elif line.startsWith("# ///"): inScript = not inScript
      elif inScript: continue
      elif line.startsWith("\"\"\""):
        let rest = line[3 .. ^1]
        if "\"\"\"" in rest:
          lines.add rest.split("\"\"\"")[0]
          break
        lines.add rest
        inDoc = true
      elif line.startsWith("#") and line.strip.len > 1: lines.add line[1 .. ^1]
      elif lines.len > 0 or line.strip.len > 0: break
  of ".js", ".cjs", ".mjs":
    for line in text.splitLines:
      if line.startsWith("//") and line.strip.len > 2: lines.add line[2 .. ^1]
      elif lines.len > 0 or line.strip.len > 0: break
  else: discard
  firstSentence(lines.join(" "))

proc builtFileHtml(path, what: string): string =
  ## One file, folded: its name, what it is, and its text (highlighted where the page knows how).
  let full = repoDir / path
  doAssert fileExists(full), "builtWith: no file " & path
  let url = &"{repoUrl}/blob/main/{path}"
  let name = path.extractFilename
  let ext = path.splitFile.ext.toLowerAscii
  if ext in [".png", ".jpg", ".jpeg", ".gif", ".webp", ".pdf", ".woff2", ".wav", ".mp4", ".whl"]:
    return &"""<p class="built-file"><a href="{url}"><code>{esc(name)}</code></a>""" &
      (if what.len > 0: " " & inline(what) else: "") & "</p>"
  let text = readFile(full)
  let about = if what.len > 0: what else: aboutFile(path, text)
  var lines = text.strip(leading = false).splitLines
  let total = lines.len
  let cut = total > builtShownLines
  if cut: lines.setLen builtFirstLines
  let code = lines.join("\n")
  let lang = case ext
    of ".nim", ".nims": "nim"
    of ".py": "python"
    of ".sh": "sh"
    of ".json": "json"
    else: ""
  let shown = if lang == "nim": highlightNim(code)
              elif lang.len > 0: highlightOther(code, lang)
              else: esc(code)
  let count = if total == 1: "1 line" else: $total & " lines"
  &"""<details class="fold built-file"><summary><code>{esc(name)}</code><span class="lines">{count}</span></summary>""" &
    "<p>" & (if about.len > 0: inline(about) & " " else: "") & &"""<a href="{url}">{esc(path)}</a></p>""" &
    &"""<pre><code class="nohighlight {lang} hljs">{shown}</code></pre>""" &
    (if cut: &"""<p>The first {builtFirstLines} lines of {total}: <a href="{url}">the whole file</a>.</p>""" else: "") &
    "</details>"

proc renderBuiltWith(nb: var Nb) =
  ## Writes the fold of the footer from the list in the page's context.
  let items = nb.doc.context{"built_items"}
  if items.isNil or items.len == 0:
    nb.doc.context["built_html"] = %""
    return
  var html = ""
  for item in items:
    html.add builtFileHtml(item["path"].getStr, item["what"].getStr)
  let count = if items.len == 1: "1 file" else: $items.len & " files"
  nb.doc.context["built_html"] = %(
    &"""<details class="fold built" id="built-with"><summary>Everything else this page was built with ({count})</summary>""" &
    "<p>Data, scripts and code beside the notebook, read from the repository when the page was built. " &
    &"""The blocks and the look every page shares are in <a href="{repoUrl}/blob/main/docs/blocks.nim">docs/blocks.nim</a> """ &
    &"""and <a href="{repoUrl}/blob/main/docs/theme.nim">docs/theme.nim</a>, and what figures share, such as a slider, in """ &
    &"""<a href="{repoUrl}/tree/main/docs/figures">docs/figures</a>.</p>""" &
    html & "</details>")

proc builtWith*(nb: var Nb, path: string, what = "") =
  ## Adds a file to *Everything else this page was built with*, the fold at the end of a page:
  ## `path` from the root of the repository, or a folder for every file in it; `what` says what
  ## it is when the file's first comment does not (or should not) say it. A post's own data
  ## folder is already there: call this for what lives elsewhere, such as a tool in `tools/`.
  var paths: seq[string] = @[]
  if dirExists(repoDir / path):
    for file in walkDirRec(repoDir / path):
      paths.add file.relativePath(repoDir).replace('\\', '/')
    paths.sort()
  else: paths.add path
  if nb.doc.context{"built_items"}.isNil: nb.doc.context["built_items"] = newJArray()
  for p in paths:
    var found = false
    for item in nb.doc.context["built_items"]:
      if item["path"].getStr == p:
        found = true
        if what.len > 0: item["what"] = %what
    if not found: nb.doc.context["built_items"].add %*{"path": p, "what": what}
  nb.renderBuiltWith()

func pageFooter(blk: JsonNode, nb: Nb): string =
  let source = nb.doc.context{"source_path"}.getStr
  let highlighted = nb.doc.context{"source_highlighted"}.getStr   # the notebook itself, set by nbInit
  "<footer id=\"footer\"><p>Written in Nim with <a href=\"https://github.com/pietroppeter/nimib\">nimib</a> 🐳, tables by " &
    "<a href=\"https://github.com/pietroppeter/tabelline\">tabelline</a>. The code on this page ran when it was built" &
    (if source.len > 0: &""" from <a href="{repoUrl}/blob/main/{source}">{source}</a>.""" else: ".") & "</p>" &
    markdownToHtml(measuredAgainst) & markdownToHtml(whoMakesIt) &
    (if plausibleSite.len == 0: "" else: "<p>We count visits without cookies, and <a href=\"" & nb.doc.context{"visitors_href"}.getStr &
      "/\">everybody can see the count</a>.</p>") &
    nb.doc.context{"built_html"}.getStr &
    (if highlighted.len == 0: "" else:
      """<details class="fold source"><summary>Show the nimib source of this page</summary>""" &
      """<pre><code class="nohighlight nim hljs">""" & highlighted & "</code></pre></details>") &
    "</footer>" & bodyScript

func emptyPartial(blk: JsonNode, nb: Nb): string = ""

const bubbleStarSrc = when singleFile: "" else: "https://pietroppeter.github.io/bubble-star/bubble-star.js"
  ## The script of Bubble Star: always the newest one, from its own site, while it changes often (decision 0142). With `-d:singleFile`
  ## the script goes inside the page, from the commit of `deps.lock`.

newNbBlock(NbVersion):
  toHtml:
    """<p data-bubble-star-revision></p>"""

template nbVersion*() =
  ## Where the line with the page's revision goes, when not under the lede or the title: Bubble Star writes it here.
  nb.add newNbVersion()

newNbBlock(NbBubbleStar):
  script: string
  toHtml: blk.script

proc agentLinks(pageFile, markdown: string): string =
  ## The two links of the llms.txt proposal in a page's head: `describedby` names the
  ## `llms.txt` that covers the page, `alternate` its twin in Markdown, when it has one. A page
  ## that must work alone (`-d:singleFile`) names the one on the site.
  let llms = when singleFile: siteUrl & "llms.txt"
             else: relativePath(docsDir / "llms.txt", absolutePath(pageFile).parentDir).replace('\\', '/')
  result = &"""<link rel="describedby" type="text/markdown" href="{llms}" title="llms.txt">""" & "\n"
  if markdown.len > 0:
    result.add &"""<link rel="alternate" type="text/markdown" href="{markdown}">""" & "\n"

proc reviewHelp(nb: Nb): string =
  ## Where the small window of Bubble Star leads: the page of this site that explains it, or the address of another site.
  when "://" in reviewHelpUrl: reviewHelpUrl
  elif singleFile: siteUrl & reviewHelpUrl
  else: relativePath(docsDir / reviewHelpUrl, absolutePath(nb.doc.filename).parentDir).replace('\\', '/')

proc usePage*(nb: var Nb, section = "", title = "", description = "",
              homeHref = "", sectionHref = "", review = true,
              reviewPage = "", markdown = "", library = "") =
  ## The page: the look (`theme.nim`), the header, in one line (the wordmark,
  ## `section`, the part of the site the page belongs to, in a word or two, and the icons of `pageHeader`), and the footer. `homeHref` makes the wordmark the way home, and `sectionHref` the
  ## section a link, for a page inside it. Every page has [Bubble Star](https://github.com/pietroppeter/bubble-star),
  ## with which a reader comments on it: the page's revision under the lede and its button in the header; `review = false` leaves
  ## it out, `reviewPage` keeps the key its comments are stored under when the file is renamed.
  ## `library`, such as `"narry " & narryVersion`, adds *Written for narry 0.1.0* beside
  ## the page's revision, on a page that sets it.
  ## The head names the `llms.txt` that covers the page and, when the page has a twin in
  ## Markdown, `markdown`: the twin's file, beside the page (decision 0031).
  ## Set `nb.doc.filename` before calling it.
  let desc = if description.len > 0: "<meta name=\"description\" content=\"" & esc(description) & "\">\n" else: ""
  nb.doc.context["title"] = %(if title.len > 0: title else: libraryName)
  nb.doc.context["stylesheet"] = %(desc & agentLinks(nb.doc.filename, markdown) &
    """<link rel="icon" href="data:image/svg+xml,<svg xmlns=%22http://www.w3.org/2000/svg%22 viewBox=%220 0 100 100%22><text y=%22.9em%22 font-size=%2280%22>""" & libraryIcon & """</text></svg>">""" &
    "\n" & lookHeadScript & "\n" & siteCss(nb.doc.filename))
  nb.doc.context["highlight"] = %""
  nb.doc.context["nb_style"] = %""
  nb.doc.context["disableHighlightJs"] = %true
  let file = nb.doc.thisFile.string
  if file.isRelativeTo(repoDir):
    nb.doc.context["source_path"] = %file.relativePath(repoDir).replace('\\', '/')
  for (key, value) in [("section", section), ("section_href", sectionHref), ("home_href", homeHref)]:
    nb.doc.context[key] = %value
  nb.doc.context["visitors_href"] = %relativePath(docsDir / "visitors", absolutePath(nb.doc.filename.string).parentDir).replace('\\', '/')
  nb.doc.context["review"] = %review
  nb.doc.context["numbered"] = %true   # every section of every page has its number: Roadmap, section 2.1
  nb.backend.partials["head"] = pageHead
  nb.backend.partials["head_other"] = headOther
  nb.backend.partials["header"] = pageHeader
  nb.backend.partials["footer"] = pageFooter
  nb.backend.partials["nbText"] = pageText
  nb.backend.partials["left"] = emptyPartial
  nb.backend.partials["right"] = emptyPartial
  if review:
    let page = if reviewPage.len > 0: reviewPage else: nb.doc.context{"source_path"}.getStr(file.extractFilename)
    # comments are kept in the browser under the library's name and the page's, because all the sites of one GitHub account share a
    # storage; `oldPage` is the name before Bubble Star, so that what a reader wrote and never copied comes along
    nb.add newNbBubbleStar(script = bubbleStarTag(file, src = bubbleStarSrc, page = libraryName & "/" & page, oldPage = page,
      title = nb.doc.context["title"].getStr, library = library, help = reviewHelp(nb), talkLanguages = "en-US it-IT", send = repoUrl & "/issues/new"))

func longDate*(p: Post): string =
  ## `12 November 2026`
  p.day.format("d MMMM yyyy")

proc usePost*(nb: var Nb, toc = true) =
  ## A devlog post: reads the first lines of the notebook (`## devlog: ...`, `## kind: ...`),
  ## writes the page to `docs/devlog/<slug>/index.html`, and adds the title (number and date,
  ## title, lede) and, unless `toc = false`, the contents. Call it right after `nbInit`.
  let p = readPost(nb.doc.thisFile.string)
  doAssert p.slug.len > 0, nb.doc.thisFile.string & ": " & firstLine
  nb.doc.filename = docsDir / "devlog" / p.slug / "index.html"
  nb.usePage(section = "Devlog", title = p.title & " · " & libraryName,
             description = p.lede, homeHref = "../../", sectionHref = "../")
  nb.add newNbTitle(kicker = &"""{refTag(p.reference, p.kind)} · {p.longDate}""",
                    title = p.title, lede = p.lede)
  if toc: nb.addToc()   # with numbers, as on every page: `side.19`, section 2.1
  let data = "docs/devlog/data" / nb.doc.thisFile.string.splitFile.name
  if dirExists(repoDir / data): nb.builtWith(data)   # everything else the post was built with
