## The controls every interactive figure shares: a slider whose marks point at its values, a row to choose one thing from, a row of
## switches, and the words of a button that plays.
##
## The first half makes HTML, when a page is built and in the browser alike; its rules are in `docs/theme.nim`. The second half is what
## happens in the browser, once for a page however many figures it has: a press on a mark, or on − and +, moves the slider and sends the
## same `input` event as a finger, so a figure listens to `input` and to nothing else. A program that moves a slider by itself calls `moveTo`.
import std/strutils

type Mark* = tuple[name: string, at: float]
  ## A value of a slider that has a name: `("glass", 1.5)`.

const
  narrow = 286.0        ## a slider's width on a phone 360 points wide: the marks are laid out for it, and a wider one only adds room between them
  thumb = 22.0          ## the width of the thumb, as in theme.nim
  between = 3.0         ## the least room between two marks
  beyond = 8.0          ## how far a mark may stand out at the ends of the slider: a figure has this much room at its sides

func spanOf(name: string): float =
  ## How wide a mark is with its frame. It is counted here, letter by letter, and written on the button, so that the line of a mark always
  ## meets its name.
  result = 14.0
  for c in name:
    result += (case c
      of 'i', 'l', 'j', '.', ',', '\'', ':', ' ': 4.0
      of 'f', 't', 'r', '1': 5.7
      of 'm', 'w', 'M', 'W': 11.4
      of '\x80' .. '\xBF': 0.0            # a letter of several bytes is one letter
      else: 8.0)

func fits(marks: seq[tuple[x, wide: float]]; width: float; left: var seq[float]): bool =
  ## Finds a place in one row for marks that are in order: each stays over its own x and off the next one, as near as it can to the
  ## middle of its x. `left` is where each begins.
  var least = newSeq[float](marks.len)
  var most = newSeq[float](marks.len)
  var edge = -beyond
  for i, m in marks:
    let inside = min(5.0, m.wide / 2.0)
    least[i] = max(edge, m.x + inside - m.wide)
    if least[i] > m.x - inside + 0.01: return false
    edge = least[i] + m.wide + between
  edge = width + beyond
  for i in countdown(marks.high, 0):
    let m = marks[i]
    most[i] = min(edge - m.wide, m.x - min(5.0, m.wide / 2.0))
    if most[i] < least[i] - 0.01: return false
    edge = most[i] - between
  left.setLen(marks.len)
  edge = -beyond
  for i, m in marks:
    left[i] = min(max(m.x - m.wide / 2.0, max(edge, least[i])), most[i])
    edge = left[i] + m.wide + between
  true

func laidOut*(marks: openArray[Mark]; least, most: float; width = narrow): seq[tuple[row: int, off: float]] =
  ## The row of each mark, and how far left of its line it begins, in points. The marks take as few rows as they can, and of the ways to do
  ## that, the one with most of them near the slider. A line of a lower row passes between the names above.
  var xs, wides: seq[float]
  for m in marks:
    xs.add thumb / 2.0 + (width - thumb) * (m.at - least) / (most - least)
    wides.add spanOf(m.name)
  result = newSeq[tuple[row: int, off: float]](marks.len)
  func place(xs, wides: seq[float]; rows: seq[int]; nRows: int; width: float; found: var seq[tuple[row: int, off: float]]): bool =
    for row in 0 ..< nRows:
      var here: seq[tuple[x, wide: float]]
      var who: seq[int]
      for i in 0 .. xs.high:
        if rows[i] < row: continue
        var j = here.len
        while j > 0 and here[j - 1].x > xs[i]: dec j
        here.insert((xs[i], (if rows[i] == row: wides[i] else: 3.0)), j)     # a line that passes takes a little room too
        who.insert(i, j)
      var left: seq[float]
      if not fits(here, width, left): return false
      for k, i in who:
        if rows[i] == row: found[i] = (row, left[k] - xs[i])
    true
  for nRows in 1 .. 4:
    var ways = 1
    for _ in marks: ways *= nRows
    var fewest = -1                       # how far down the marks are, all together, in the best way so far
    for way in 0 ..< ways:
      var rows = newSeq[int](marks.len)
      var (rest, down) = (way, 0)
      for r in rows.mitems:
        r = rest mod nRows
        rest = rest div nRows
        down += r
      if fewest >= 0 and down >= fewest: continue
      var found = newSeq[tuple[row: int, off: float]](marks.len)
      if place(xs, wides, rows, nRows, width, found): (fewest, result) = (down, found)
    if fewest >= 0: return
  doAssert false, "the marks of a slider find no room: give fewer, or shorter names"

func number(x: float): string =
  ## A value as an attribute: `5`, `0.05`.
  result = formatFloat(x, ffDecimal, 4)
  result.trimZeros

func attribute(s: string): string = s.multiReplace(("&", "&amp;"), ("\"", "&quot;"), ("<", "&lt;"))

func pressed(on: bool): string = (if on: " class=\"app-on\" aria-pressed=\"true\"" else: " aria-pressed=\"false\"")

func slider*(title: string; least, most, value: float; now = ""; step = 1.0; left = ""; right = ""; marks: openArray[Mark] = [];
             steps = false; spoken = ""; data = ""): string =
  ## A slider: its `title` and, on the right, where it stands (`now`, HTML that the figure keeps up to date in `[data-now]`); then the
  ## slider itself, between − and + when single `steps` matter; then what its ends are (`left`, `right`) and its `marks`, small buttons with a
  ## line up to the value they name. `spoken` is its name for a screen reader when it is not the title, `data` more attributes for the input.
  var under = ""
  if marks.len > 0:
    let places = laidOut(marks, least, most, (if steps: narrow - 104.0 else: narrow))
    var rows = 0
    for i, m in marks:
      let (row, off) = places[i]
      rows = max(rows, row + 1)
      let part = (m.at - least) / (most - least)
      under.add "<button type=\"button\" data-slide-to=\"" & number(m.at) & "\"" & pressed(abs(m.at - value) < 1e-9) & " style=\"--at:" & number(part) &
        ";--off:" & formatFloat(off, ffDecimal, 1) & "px;--wide:" & formatFloat(spanOf(m.name), ffDecimal, 1) & "px;--row:" & $row & "\"><span>" & m.name & "</span></button>"
    under = "<div class=\"app-marks\" style=\"--rows:" & $rows & "\">" & under & "</div>"
  if left.len + right.len > 0: under.add "<p class=\"app-ends\"><span>" & left & "</span><span>" & right & "</span></p>"
  func by(sign, name, step: string): string =
    "<button type=\"button\" class=\"app-by\" data-slide-by=\"" & step & "\" aria-label=\"" & name & "\">" & sign & "</button>"
  result = "<div class=\"app-scale" & (if steps: " app-stepped" else: "") & "\">"
  if title.len + now.len > 0: result.add "<p><b>" & title & "</b> <span data-now>" & now & "</span></p>"
  if steps: result.add by("−", "less", number(-step))
  result.add "<input type=\"range\" min=\"" & number(least) & "\" max=\"" & number(most) & "\" step=\"" & number(step) & "\" value=\"" & number(value) &
    "\" aria-label=\"" & attribute(if spoken.len > 0: spoken else: title) & "\"" & (if data.len > 0: " " & data else: "") & ">"
  if steps: result.add by("+", "more", number(step))
  result.add under & "</div>"

func sliderLine*(name: string; least, most, value: float; step = 1.0; now = ""; spoken = ""; data = ""): string =
  ## A slider on one line, for a figure that has several: its name, the slider and where it stands.
  "<label class=\"app-line-slider\"><b>" & name & "</b><input type=\"range\" min=\"" & number(least) & "\" max=\"" & number(most) & "\" step=\"" & number(step) &
    "\" value=\"" & number(value) & "\" aria-label=\"" & attribute(if spoken.len > 0: spoken else: name) & "\"" & (if data.len > 0: " " & data else: "") & ">" &
    "<span data-now>" & now & "</span></label>"

func choice*(key: string; names: openArray[(string, string)]; on: string; label = ""): string =
  ## One of several: the names lie in one tray, and the chosen one is lifted out of it. `names` pairs what a button says in its attribute
  ## `data-<key>` with what a reader sees, `label` is a word before them.
  result = "<div class=\"app-choice\" role=\"group\">" & (if label.len > 0: "<span>" & label & "</span>" else: "")
  for (value, name) in names:
    result.add "<button type=\"button\" data-" & key & "=\"" & attribute(value) & "\"" & pressed(value == on) & ">" & name & "</button>"
  result.add "</div>"

func switchButton*(attributes, name: string; on: bool): string =
  ## A part that is there or not: a button with a small tile, full when it is on. Several go in one `app-buttons` row.
  "<button type=\"button\" " & attributes & " class=\"app-switch" & (if on: " app-on" else: "") & "\" aria-pressed=\"" & $on & "\">" & name & "</button>"

func playName*(playing: bool; what = "play"): string =
  ## What the button of something that moves or sounds says: `▶ play`, and `■ stop` while it does.
  if playing: "■ stop" else: "▶ " & what

when defined(js):
  import std/dom

  proc valueOf*(e: Element): float {.importjs: "(+#.value)".}
    ## Where a slider stands.
  proc wholeValue*(e: Element): int {.importjs: "(+#.value)".}
    ## The same for a slider that moves by whole steps.
  proc closest*(e: Element; what: cstring): Element {.importjs: "#.closest(#)".}
    ## The element itself or the nearest one around it that `what` (a CSS selector) names, or nil.
  proc attr*(e: Element; name: string): string =
    ## The attribute `name` of the element, or of the nearest one around it that has it; nothing when there is none.
    let around = e.closest(cstring("[" & name & "]"))
    if around != nil: result = $around.getAttribute(cstring(name))
  proc setTo(e: Element; x: float) {.importjs: "#.value = #".}
  proc tell(e: Element) {.importjs: "#.dispatchEvent(new Event('input', {bubbles: true}))".}
  proc firstOnThePage(): bool {.importjs: "(window.figureControls ? false : (window.figureControls = true))".}

  proc mark*(row: Element; what: cstring; chosen: Element) =
    ## Lifts one button of a row out, and no other. `what` finds the buttons.
    for b in row.querySelectorAll(what):
      if b == chosen: b.classList.add("app-on") else: b.classList.remove("app-on")
      b.setAttribute("aria-pressed", if b == chosen: cstring"true" else: cstring"false")

  proc choose*(root: Element; key, value: string) =
    ## Marks the button of `choice` that says `value`.
    let what = cstring("[data-" & key & "]")
    for b in root.querySelectorAll(what):
      if $b.getAttribute(cstring("data-" & key)) == value: root.mark(what, b)

  proc turn*(b: Element; on: bool) =
    ## Fills the tile of a `switchButton`, or empties it.
    if on: b.classList.add("app-on") else: b.classList.remove("app-on")
    b.setAttribute("aria-pressed", if on: cstring"true" else: cstring"false")

  proc say*(slide: Element; html: string) =
    ## Writes where a slider stands, on the right of its title.
    slide.closest(".app-scale, .app-line-slider").querySelector("[data-now]").innerHTML = cstring(html)

  proc whenChosen*(root: Element; key: string; then: proc (value: string)) =
    ## When a button of the `choice` called `key` is pressed: lifts it out, and hands on what it says.
    root.addEventListener("click", proc (ev: Event) =
      let b = Element(ev.target).closest(cstring("[data-" & key & "]"))
      if b != nil:
        let value = $b.getAttribute(cstring("data-" & key))
        root.choose(key, value)
        then(value))

  proc settle(slide: Element) =
    ## The mark the slider stands on is the one that shows.
    let around = slide.closest(".app-scale")
    if around == nil: return
    var on: Element = nil
    for b in around.querySelectorAll("[data-slide-to]"):
      if abs(parseFloat($b.getAttribute("data-slide-to")) - slide.valueOf) < 1e-9: on = b
    around.mark("[data-slide-to]", on)

  proc moveTo*(slide: Element; x: float) =
    ## Moves a slider from the program: nobody hears an `input`.
    slide.setTo(x)
    slide.settle()

  if firstOnThePage():       # the first script of the page does it for all of them
    document.addEventListener("input", proc (ev: Event) =
      let e = Element(ev.target)
      if e.closest(".app-scale") != nil: e.settle())
    document.addEventListener("click", proc (ev: Event) =
      let b = Element(ev.target).closest("[data-slide-to], [data-slide-by]")
      if b == nil: return
      let slide = b.closest(".app-scale").querySelector("input")
      if b.hasAttribute("data-slide-to"): slide.setTo(parseFloat($b.getAttribute("data-slide-to")))
      else: slide.setTo(slide.valueOf + parseFloat($b.getAttribute("data-slide-by")))
      slide.tell())
