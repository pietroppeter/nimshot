## The search of the page Changelog (docs/changelog.nim): a few letters, one kind of change or one kind of post leave only the lines that have them.
## While something is searched every fold with a line to show is open, and what has none is hidden; then the page is as it was.
import std/[dom, strutils]
import figures/controls

proc opened(e: Element): bool {.importjs: "#.open".}
proc open(e: Element; on: bool) {.importjs: "#.open = #".}
proc hide(e: Element; hidden: bool) {.importjs: "#.hidden = #".}
proc hides(e: Element): bool {.importjs: "#.hidden".}
proc nextOne(e: Element): Element {.importjs: "#.nextElementSibling".}
proc within(e: Element): Element {.importjs: "#.parentElement".}
proc typed(e: Element): cstring {.importjs: "#.value".}
proc empty(e: Element) {.importjs: "#.value = ''".}

func tag(kind, text: string; on: bool): string =
  "<li><button type=\"button\" class=\"kind ref " & kind & "\" data-post=\"" & kind & "\" aria-pressed=\"" & $on & "\">" & text & "</button></li>"

for app in document.querySelectorAll("[data-app=\"changes\"]"):
  closureScope:
    let app = app
    var kinds = @[("all", "everything")]
    for pair in ($app.getAttribute("data-kinds")).split(';'):
      let one = pair.split('=')
      kinds.add (one[0], one[1])
    app.innerHTML = cstring("<span class=\"app-field\"><input class=\"app-name\" type=\"text\" placeholder=\"svd, Nimony, home page…\" aria-label=\"Search the changes\"" &
      " autocomplete=\"off\" autocapitalize=\"off\" spellcheck=\"false\"><button type=\"button\" class=\"app-clear\" aria-label=\"Clear the search\" hidden>×</button></span>" &
      choice("sift", kinds, "all") & "<ul class=\"kinds\" aria-label=\"New and changed posts of one kind\"></ul>" & "<p class=\"app-note\" role=\"status\" data-said>Search every change and the notes of every release, or choose a kind of change, or of the post it is about.</p>")
    let field = app.querySelector("input")
    let clear = app.querySelector(".app-clear")
    let said = app.querySelector("[data-said]")
    let told = said.innerHTML

    # what follows the search on the page, and the lines in it with their text
    var after: seq[Element]
    var next = app.nextOne
    while next != nil:
      if next.nodeName != "SCRIPT": after.add next
      next = next.nextOne
    var lines: seq[tuple[line: Element, text, kind: string, fresh, changed: seq[string]]]
    var folds: seq[tuple[fold: Element, open: bool]]
    for block1 in after:
      for li in block1.querySelectorAll("li"):
        let kind = li.getAttribute("data-kind")
        proc list(name: cstring): seq[string] =
          let s = li.getAttribute(name)
          if s != nil: result = ($s).splitWhitespace
        lines.add (li, ($li.textContent).toLowerAscii, (if kind == nil: "notes" else: $kind), list("data-new"), list("data-changed"))
      if block1.nodeName == "DETAILS": folds.add (block1, block1.opened)

    # the kinds of post, as tags to press, each with how many changes it has
    var post = "all"
    var tags = tag("all", "all posts", true)
    for pair in ($app.getAttribute("data-codes")).split(';'):
      let one = pair.split('=')
      var n = 0
      for l in lines: (if one[0] in l.fresh or one[0] in l.changed: inc n)
      if n > 0: tags.add tag(one[0], one[1] & " " & $n, false)
    app.querySelector(".kinds").innerHTML = cstring(tags)

    var kind = "all"
    var sifted = false
    proc sift() =
      let words = ($field.typed).toLowerAscii.splitWhitespace
      let now = words.len > 0 or kind != "all" or post != "all"
      clear.hide(words.len == 0)
      if now and not sifted:
        for f in folds.mitems: f.open = f.fold.opened
      var nChanges, nNotes, nNew = 0
      for l in lines:
        var on = kind == "all" or l.kind == kind or (l.kind == "notes" and kind == "library" and words.len > 0)
        on = on and (post == "all" or post in l.fresh or post in l.changed)
        for w in words: on = on and w in l.text
        l.line.hide(not on)
        if on and now: (if l.kind == "notes": inc nNotes else: inc nChanges)
        if on and post in l.fresh: inc nNew
      # a heading stays when something under it does
      var heading: Element
      for e in after:
        if e.nodeName == "H2":
          heading = e
          e.hide(now)
          continue
        var some = false
        if now:
          for li in e.querySelectorAll("li"): some = some or not li.hides
        e.hide(now and not some)
        if some and heading != nil: heading.hide(false)
        if now and e.nodeName == "DETAILS": e.open(some)
        for part in e.children:      # the words around the lists, in the notes of a release
          let p = Element(part)
          if p.nodeName != "SUMMARY" and p.querySelector("li") == nil: p.hide(now)
      if sifted and not now:
        for f in folds: f.fold.open(f.open)
      sifted = now
      func count(n: int; what: string): string = $n & " " & what & (if n == 1: "" else: "s")
      said.innerHTML = if not now: told
                       elif nChanges + nNotes == 0: cstring"Nothing has these words. Try fewer letters, or everything."
                       elif post != "all": cstring(count(nChanges, "change") & ": " & $nNew & " with a new post of this kind, " & $(nChanges - nNew) & " to a post that was there.")
                       else: cstring(count(nChanges, "change") & (if nNotes > 0: ", and " & count(nNotes, "line") & " in the notes of the releases" else: "") & ".")
    field.addEventListener("input", proc (ev: Event) = sift())
    clear.addEventListener("click", proc (ev: Event) =
      field.empty()
      sift()
      field.focus())
    app.querySelector(".kinds").addEventListener("click", proc (ev: Event) =
      let pressed = Element(ev.target).closest("[data-post]")
      if pressed == nil: return
      post = pressed.attr("data-post")
      for b in app.querySelectorAll("[data-post]"): b.setAttribute("aria-pressed", if b == pressed: "true" else: "false")
      sift())
    app.whenChosen("sift", proc (value: string) =
      kind = value
      sift())
