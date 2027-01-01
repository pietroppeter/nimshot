## The movement of the phases on the Roadmap: press a phase, and each of its small squares flies to
## its post, or its step, in the list that unfolds; press again, and they fly back. Compiled with `nim js` when the page
## is built. The list itself is a `<details>`, so without this script, or for a reader who asked for
## less motion, it opens and closes at once.
import std/dom
import std/jsffi except `&`

type Box = object
  x, y, width, height: float

proc box(el: Element): Box =
  let r = el.getBoundingClientRect()
  Box(x: r.left, y: r.top, width: r.width, height: r.height)

proc stillness(): bool {.importjs: "matchMedia('(prefers-reduced-motion: reduce)').matches@".}
proc canMove(el: Element): bool {.importjs: "!!#.animate".}
proc animate(el: Element, frames, timing: JsObject): JsObject {.importjs: "#.animate(#, #)".}
proc onceDone(movement: JsObject, then: proc()) {.importjs: "#.finished.then(#, () => {})".}
proc cancelAll(el: Element) {.importjs: "#.getAnimations({subtree: true}).forEach(a => a.cancel())".}
proc isOpen(el: Element): bool {.importjs: "#.open".}
proc setOpen(el: Element, value: bool) {.importjs: "#.open = #".}
proc attr(el: Element, name: cstring): cstring {.importjs: "#.getAttribute(#)".}

const
  flight = 620.0    ## how long a square flies, in milliseconds
  spread = 420.0    ## between the first square that leaves and the last
  swift = "cubic-bezier(.3, .75, .25, 1)"

proc move(el: Element, frames: JsObject, wait, lasts: float, back: bool): JsObject {.discardable.} =
  ## Coming back is the same movement read from its end, a little faster.
  let pace = if back: 0.6 else: 1.0
  el.animate(frames, js{delay: wait * pace, duration: lasts * pace, easing: cstring(swift), fill: cstring"both",
                        direction: (if back: cstring"reverse" else: cstring"normal")})

proc play(sheet: Element, back: bool, then: proc()) =
  ## Every place is measured first, with the list open and nothing moving, and then all moves at once.
  sheet.cancelAll()
  let list = sheet.querySelector(".posts")
  let tiles = sheet.querySelectorAll(".mosaic i[data-row]")
  let rows = sheet.querySelectorAll(".posts li")
  let height = list.box.height
  var starts, ends: seq[Box]
  for row in rows:
    var start = Box()
    for tile in tiles:
      if tile.attr("data-row") == row.attr("data-row"):
        start = tile.box
        break
    starts.add start
    ends.add row.querySelector("i").box
  let top = list.box.y
  for i, row in rows:
    let (a, b) = (starts[i], ends[i])
    let wait = spread * i.float / max(rows.len, 8).float
    if a.width > 0:
      let far = "translate(" & $(a.x - b.x) & "px, " & $(a.y - b.y) & "px)"
      let half = row.querySelector("i.started") != nil   # half full: it lands on its feet only after a whole turn
      let turned = "translate(" & $((a.x - b.x) * 0.45 + 26) & "px, " & $((a.y - b.y) * 0.45) & "px) rotate(" & (if half: "180" else: "90") & "deg) scale(1.5)"
      row.querySelector("i").move(js{transform: [cstring(far), cstring(turned), (if half: cstring"rotate(360deg)" else: cstring"rotate(180deg)")]}, wait, flight, back)
    # the words of a row come when its square is about to land, and never before the sheet has reached them
    let reached = flight * 0.5 * (b.y - top) / max(height, 1)
    row.querySelector(".words").move(js{opacity: [0, 1]}, max(wait + flight * 0.45, reached), flight * 0.5, back)
  let foot = sheet.querySelector(".more")
  foot.move(js{opacity: [0, 1]}, spread + flight * 0.5, flight * 0.5, back)
  list.move(js{height: [cstring"0px", cstring($height & "px")]}, 0, flight + spread * 0.5, back)
  # the end of the longest movement: the last row's words
  let whole = list.move(js{outlineColor: [cstring"transparent", cstring"transparent"]}, 0, flight * 1.1 + spread, back)
  whole.onceDone(proc() =
    sheet.cancelAll()
    then())

proc wire(sheet: Element) =
  var closing = false
  sheet.querySelector("summary").addEventListener("click", proc(e: Event) =
    if stillness() or not sheet.canMove: return
    e.preventDefault()
    if closing or not sheet.isOpen:
      closing = false
      sheet.setOpen(true)
      sheet.classList.remove("closing")
      sheet.play(back = false, then = proc() = discard)
    else:
      closing = true
      sheet.classList.add("closing")
      sheet.play(back = true, then = proc() =
        closing = false
        sheet.setOpen(false)
        sheet.classList.remove("closing")))

for sheet in document.querySelectorAll(".phases > li > details"): wire(sheet)
