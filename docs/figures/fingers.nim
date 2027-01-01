## A picture of the plane that moves with one finger and zooms with two: pointers, a pinch, the wheel and a double tap, turned into one
## kind of news. It knows nothing of the picture, and keeps no place: it says how the window moved, in fractions of its width, so the
## centre can be a float or a number with more digits.
##
##     fingers(canvas, proc (m: Move) =
##         centre.x += m.right * width       # with the width before the move
##         centre.y += m.up * width
##         width *= m.zoom
##         drawQuickly()
##       , rested = drawWell)
import std/[dom, tables]

type
  Move* = object
    right*, up*: float      ## where the centre goes, in widths of the window as it was before the move
    zoom*: float            ## what the width is multiplied by: less than 1 is closer
  Finger = tuple[x, y: float]

proc clientX(ev: Event): float {.importjs: "#.clientX".}
proc clientY(ev: Event): float {.importjs: "#.clientY".}
proc id(ev: Event): int {.importjs: "#.pointerId".}
proc deltaY(ev: Event): float {.importjs: "((e) => e.deltaY * (e.deltaMode ? 16 : 1))(#)".}
proc ctrl(ev: Event): bool {.importjs: "((e) => e.ctrlKey || e.metaKey)(#)".}
proc capture(e: Element; id: int) {.importjs: "#.setPointerCapture(#)".}
proc now(): float {.importjs: "performance.now(@)".}
proc exp(x: float): float {.importjs: "Math.exp(#)".}
proc hypot(x, y: float): float {.importjs: "Math.hypot(#, #)".}
proc onWheel(e: Element; f: proc (ev: Event)) {.importjs: "#.addEventListener('wheel', #, {passive: false})".}
proc onTouchMove(e: Element; f: proc (ev: Event)) {.importjs: "#.addEventListener('touchmove', #, {passive: false})".}
proc box(e: Element): tuple[left, top, wide, high: float] =
  proc part(e: Element; name: cstring): float {.importjs: "#.getBoundingClientRect()[#]".}
  (e.part("left"), e.part("top"), e.part("width"), e.part("height"))

proc fingers*(on: Element; moved: proc (m: Move); rested: proc () = nil; tapped: proc (right, up: float) = nil;
              awake: proc (): bool = nil; wheel: proc (): bool = nil) =
  ## Follows the fingers, or the mouse, on `on`. `moved` is called at every movement and `rested` when the last finger lets go.
  ## A double tap comes three times closer to that place. `tapped` gets a single tap, as a place counted from the middle, in widths.
  ## While `awake` says no, only taps are heard: a page can keep scrolling under a finger until its reader touches the picture
  ## (give the element `touch-action: pan-y` then, and `none` once it is awake). The wheel zooms when Ctrl is held, as a pinch on a
  ## trackpad does, or whenever `wheel` says yes.
  var down = initOrderedTable[int, Finger]()
  var travelled = 0.0
  var most = 0                       # how many fingers this touch has had
  var lastTap = (at: -1e9, x: 0.0, y: 0.0)

  proc place(ev: Event): Finger =
    ## Counted from the middle, in widths, up is up.
    let b = on.box
    ((ev.clientX - b.left - b.wide / 2.0) / b.wide, (b.high / 2.0 - (ev.clientY - b.top)) / b.wide)

  proc middle(): (Finger, float) =
    ## The middle of the fingers, and how far apart the first two are.
    var x, y = 0.0
    var ends: seq[Finger]
    for f in down.values:
      x += f.x
      y += f.y
      ends.add f
    let n = float(max(down.len, 1))
    (( x / n, y / n), if ends.len > 1: hypot(ends[0].x - ends[1].x, ends[0].y - ends[1].y) else: 0.0)

  proc towards(p: Finger; zoom: float) =
    ## Zooms, and what is at `p` stays there.
    moved Move(right: p.x * (1.0 - zoom), up: p.y * (1.0 - zoom), zoom: zoom)

  on.addEventListener("pointerdown", proc (ev: Event) =
    if down.len == 0:
      travelled = 0.0
      most = 0
    down[ev.id] = ev.place
    most = max(most, down.len)
    if awake == nil or awake(): on.capture(ev.id))

  on.addEventListener("pointermove", proc (ev: Event) =
    if not down.hasKey(ev.id): return
    let (before, apart) = middle()
    let p = ev.place
    travelled += hypot(p.x - down[ev.id].x, p.y - down[ev.id].y)
    down[ev.id] = p
    if awake != nil and not awake(): return
    let (after, apartNow) = middle()
    let zoom = (if apart > 0.0 and apartNow > 0.0: apart / apartNow else: 1.0)
    moved Move(right: before.x - after.x * zoom, up: before.y - after.y * zoom, zoom: zoom))

  proc up(ev: Event; cancelled: bool) =
    if not down.hasKey(ev.id): return
    let p = ev.place
    down.del ev.id
    if down.len > 0: return
    if not cancelled and most == 1 and travelled < 0.03:
      if awake == nil or awake():
        if now() - lastTap.at < 350.0 and hypot(p.x - lastTap.x, p.y - lastTap.y) < 0.12:
          lastTap.at = -1e9
          towards(p, 1.0 / 3.0)
        else:
          lastTap = (now(), p.x, p.y)
          if tapped != nil: tapped(p.x, p.y)
      elif tapped != nil: tapped(p.x, p.y)
    if rested != nil: rested()
  on.addEventListener("pointerup", proc (ev: Event) = up(ev, false))
  on.addEventListener("pointercancel", proc (ev: Event) = up(ev, true))

  # a browser may take a while to see that `touch-action` has changed, and scroll the page under the first finger: this it hears at once
  on.onTouchMove(proc (ev: Event) =
    if awake == nil or awake(): ev.preventDefault())

  on.onWheel(proc (ev: Event) =
    if (awake == nil or awake()) and (ev.ctrl or (wheel != nil and wheel())):
      ev.preventDefault()
      towards(ev.place, exp(min(max(ev.deltaY, -60.0), 60.0) * (if ev.ctrl: 0.01 else: 0.003)))
      if rested != nil: rested())
