## The figures of the page The look (docs/look.nim): the controls of controls.nim at work on the look itself, a note through the
## loudspeaker, a line of Python in colour, and a floor of tiles that moves under a finger.
import std/[dom, math, strutils]
import controls, loudspeaker, fingers
import ../playground/pyeditor

proc drop(e: Element; name: cstring) {.importjs: "#.classList.remove(#)".}
proc put(e: Element; name: cstring) {.importjs: "#.classList.add(#)".}
proc hide(e: Element; hidden: bool) {.importjs: "#.hidden = #".}
proc give(e: Element; name, value: cstring) {.importjs: "#.style.setProperty(#, #)".}

const uses = [(4, "the shade under a table's head"), (14, "a line between two rows"), (20, "the paper of a note"), (65, "words that matter less")]

proc mixer(app: Element) =
  ## A colour of the look mixed into the paper, as theme.nim mixes all but six of them.
  var colour = "ink"
  var words = true
  var timer: Interval
  var playing = false
  app.innerHTML = cstring("<div class=\"app-mix\"><span>Tessere</span></div>" &
    choice("colour", [("ink", "ink"), ("primary", "primary"), ("secondary", "secondary"), ("warning", "warning"), ("success", "success")], colour) &
    slider("In the paper", 0, 100, 20, marks = [("shade", 4.0), ("soft", 20.0), ("muted", 65.0), ("full", 100.0)], left = "nothing", right = "nothing else") &
    "<div class=\"app-buttons\">" & switchButton("data-words", "words on it", words) & "<button type=\"button\" data-play>" & playName(false) & "</button></div>" &
    "<p class=\"app-note\" data-said></p>")
  let slide = app.querySelector("input")
  let box = app.querySelector(".app-mix")
  let play = app.querySelector("[data-play]")
  proc show() =
    let share = slide.wholeValue
    let mixed = "color-mix(in oklab, var(--" & colour & ") " & $share & "%, var(--paper))"
    box.give("--mixed", cstring(mixed))
    slide.say($share & "%")
    var use = ""
    for (at, what) in uses:
      if at == share: use = " In grey or in a colour, this is " & what & "."
    app.querySelector("[data-said]").innerHTML = cstring("<code>" & mixed & "</code>" & use)
  proc stop() =
    if playing: window.clearInterval(timer)
    playing = false
    play.innerHTML = cstring(playName(false))
  app.whenChosen("colour", proc (value: string) =
    colour = value
    show())
  slide.addEventListener("input", proc (e: Event) = show())
  app.querySelector("[data-words]").addEventListener("click", proc (e: Event) =
    words = not words
    app.querySelector("[data-words]").turn(words)
    app.querySelector(".app-mix span").hide(not words))
  play.addEventListener("click", proc (e: Event) =
    if playing: stop()
    else:
      playing = true
      play.innerHTML = cstring(playName(true))
      if slide.wholeValue == 100: slide.moveTo(0)
      timer = window.setInterval(proc () =
        slide.moveTo(slide.valueOf + 1)
        show()
        if slide.wholeValue == 100: stop(), 40))
  show()

proc floor(app: Element) =
  ## How many tiles, how round and how far apart: a slider with steps, and two on a line each.
  app.innerHTML = cstring("<div class=\"app-floor\"></div>" & slider("Tiles", 1, 14, 7, steps = true) &
    "<div class=\"app-knobs\">" & sliderLine("round", 0, 50, 18, data = "data-round") & sliderLine("apart", 0, 16, 4, data = "data-apart") & "</div>")
  let tiles = app.querySelector(".app-floor")
  let (many, round, apart) = (app.querySelector(".app-scale input"), app.querySelector("[data-round]"), app.querySelector("[data-apart]"))
  proc show() =
    tiles.innerHTML = cstring("<i></i>".repeat(many.wholeValue))
    tiles.give("--round", cstring($round.wholeValue & "%"))
    tiles.give("--gap", cstring($apart.wholeValue & "px"))
    many.say($many.wholeValue)
    round.say($round.wholeValue & "%")
    apart.say($apart.wholeValue & " px")
  app.addEventListener("input", proc (e: Event) = show())
  show()

proc note(app: Element) =
  ## A note of one second, computed here and played through the loudspeaker every page shares.
  const rate = 22050
  app.innerHTML = cstring(choice("pitch", [("262", "C"), ("294", "D"), ("330", "E"), ("392", "G"), ("440", "A")], "330") &
    "<div class=\"app-buttons\"><button type=\"button\" data-play>" & playName(false, "a note") & "</button></div>")
  var pitch = 330.0
  var sounding = false
  let play = app.querySelector("[data-play]")
  proc sound() =
    var samples = newSeq[float](rate)
    for i in 0 ..< rate:
      let t = i / rate
      samples[i] = 0.4 * exp(-4.0 * t) * min(1.0, t * 200.0) * (sin(TAU * pitch * t) + 0.3 * sin(2.0 * TAU * pitch * t))
    sounding = true
    play.innerHTML = cstring(playName(true))
    playSamples(@[samples], rate, proc (part: float) = discard, proc () =
      sounding = false
      play.innerHTML = cstring(playName(false, "a note")))
  app.whenChosen("pitch", proc (value: string) =
    pitch = parseFloat(value)
    if sounding: sound())
  play.addEventListener("click", proc (e: Event) =
    if sounding: silence() else: sound())

proc editor(app: Element) =
  ## A line or two of Python that a reader may change, in the colours of a block of code.
  app.innerHTML = "<textarea class=\"app-line app-program\" rows=\"3\" spellcheck=\"false\" autocapitalize=\"off\" autocorrect=\"off\" aria-label=\"Python\"></textarea>"
  let area = app.querySelector("textarea")
  area.innerHTML = "import narry as ny\n\na = ny.arange(6)      # type here"
  discard area.coloured()

proc moving(app: Element) =
  ## A floor larger than its window: a tap wakes it, then a finger moves it and two zoom.
  var tiles = ""
  for i in 0 ..< 24:
    for j in 0 ..< 24:
      let colour = ["primary", "secondary", "neutral-3", "secondary-soft", "neutral-2", "success", "primary-soft"][(i * 5 + j * 3 + i * j) mod 7]
      tiles.add "<rect x=\"" & $(j * 10 + 1) & "\" y=\"" & $(i * 10 + 1) & "\" width=\"8\" height=\"8\" rx=\"1\" fill=\"var(--" & colour & ")\"/>"
  app.innerHTML = cstring("<div class=\"app-photo app-moving\"><svg viewBox=\"0 0 120 72\" role=\"img\" aria-label=\"A floor of tiles\"><g>" & tiles &
    "</g></svg><span class=\"app-drag\">tap to move it with a finger</span></div>")
  let window = app.querySelector(".app-moving")
  let ground = app.querySelector("g")
  let hint = app.querySelector(".app-drag")
  var awake = false
  var (x, y, wide) = (120.0, 120.0, 120.0)     # the middle of the window, and its width, in the floor's own units
  proc show() =
    wide = clamp(wide, 30.0, 240.0)
    x = clamp(x, 0.0, 240.0)
    y = clamp(y, 0.0, 240.0)
    let zoom = 120.0 / wide
    ground.setAttribute("transform", cstring("translate(60 36) scale(" & $zoom & ") translate(" & $(-x) & " " & $(-y) & ")"))
  window.fingers(proc (m: Move) =
      x += m.right * wide
      y -= m.up * wide
      wide *= m.zoom
      show()
    , tapped = proc (right, up: float) =
      awake = not awake
      if awake: window.put("awake") else: window.drop("awake")
      hint.hide(awake)
    , awake = proc (): bool = awake)
  show()

for app in document.querySelectorAll(".app"):
  case $app.attr("data-app")
  of "look-mix": mixer(app)
  of "look-floor": floor(app)
  of "look-note": note(app)
  of "look-python": editor(app)
  of "look-moving": moving(app)
  else: discard
