## A little operetta in three acts, laid out with a Score: the curtain opens on the title,
## three voices (Nim, Python, TypeScript) come on stage one by one, they bow, the curtain falls.
## Same film as operetta.py and operetta.ts. Preview: `nimshot preview examples/operetta.nim`.
import std/math
import nimshot

let
  night = rgb(12, 14, 30)
  velvet = rgb(122, 22, 44)
  fold = rgb(92, 14, 32)
  cream = rgb(246, 238, 222)
  floor = rgb(30, 24, 40)
  gold = rgb(255, 196, 92)
  voices = [rgb(255, 225, 120), rgb(110, 170, 255), rgb(92, 214, 196)]   # Nim, Python, TypeScript
  title = label("nimshot", 64, FaceMedium)
  subtitle = label("films for Bloodshot, in three voices", 18)
  names = [label("Nim", 26, FaceMedium), label("Python", 26, FaceMedium), label("TypeScript", 26, FaceMedium)]
  lines = [label("film(score, draw)", 18, FaceMono), label("@film(score)", 18, FaceMono),
           label("film(score, draw)", 18, FaceMono)]
  finale = label("fin", 28, FaceMedium)

var score = Score()
score.act("I. Overture")
let curtainUp = score.scene("curtain up", 1.6)
let overture = score.scene("title", 2.2, overlap = 0.4)
score.act("II. Three voices")
let voice = [score.scene("Nim", 1.0), score.scene("Python", 1.0, overlap = 0.4),
             score.scene("TypeScript", 1.0, overlap = 0.4)]
score.act("III. Finale")
let bow = score.scene("bow", 1.8, gap = 0.4)
let curtainDown = score.scene("curtain down", 1.4, overlap = 0.2)

const
  CardW = 220.0
  CardH = 150.0
  CardY = 250.0

proc curtain(t: Time) =
  ## Two velvet halves with a few folds: open is 0 (closed) ... 1 (open).
  let open = easeInOut(curtainUp.progress(t)) - easeInOut(curtainDown.progress(t))
  let half = StageW / 2 * (1 - 0.92 * open)
  for side in 0 .. 1:
    let x = if side == 0: 0.0 else: StageW - half
    panel("curtain", side, x, 0, half, StageH, velvet)
    for k in 0 ..< 5:
      let fx = x + half * (k.float + 0.5) / 5
      panel("fold", side * 5 + k, fx - 3, 0, 6, StageH, fold.alpha(0.8))
  panel("valance", 0, 0, 0, StageW, 34, fold)
  panel("trim", 0, 0, 34, StageW, 3, gold.alpha(0.9))

proc card(i: int; t: Time) =
  let s = voice[i]
  if t < s.start: return
  let u = easeOut(s.progress(t))
  # In the finale each card bows in turn: a dip and back.
  let dip = sin(PI * ramp(t, bow.at(0.25 * i.float), 0.6)) * 18
  let fadeAll = 1 - ramp(t, curtainDown.start, 0.6)
  let x = StageW / 2 + (i.float - 1) * (CardW + 30) - CardW / 2
  let y = CardY + 60 * (1 - u) + dip
  let a = u * fadeAll
  panel("card", i, x, y, CardW, CardH, mix(night, voices[i], 0.16).alpha(a), radius = 14)
  panel("bar", i, x, y, CardW, 5, voices[i].alpha(a), radius = 2.5)
  textCentered("name" & $i, names[i], x + CardW / 2, y + 34, cream.alpha(a))
  textCentered("line" & $i, lines[i], x + CardW / 2, y + 92, cream.alpha(a))

proc draw(t: Time) =
  panel("stage", 0, 0, 0, StageW, StageH, night)
  panel("floor", 0, 0, StageH - 70, StageW, 70, floor)
  # A spotlight that follows the voice that is singing, then comes back to the middle for the bow.
  let d = CardW + 30
  let spot = StageW / 2 - d * easeInOut(voice[0].progress(t)) + d * easeInOut(voice[1].progress(t)) +
             d * easeInOut(voice[2].progress(t)) - d * easeInOut(bow.progress(t))
  let lit = overture.fade(t, 0.6, 0.6) + (1 - ramp(t, bow.stop, 0.4)) * ramp(t, voice[0].start, 0.4)
  disc("spot", 0, spot, 310, 200, cream.alpha(0.025 * min(lit, 1.0)))
  overture.play(t):
    let a = overture.fade(t, 0.5, 0.5)
    textCentered("title", title, StageW / 2, 150 + 14 * (1 - easeOut(min(local / 0.8, 1.0))), cream.alpha(a))
    let grow = easeOut(ramp(local, 0.3, 0.6))
    panel("line", 0, StageW / 2 - 70 * grow, 238, 140 * grow, 2, gold.alpha(grow * a))
    textCentered("subtitle", subtitle, StageW / 2, 252, cream.alpha(0.8 * a * ramp(local, 0.5, 0.5)))
  for i in 0 .. 2: card(i, t)
  bow.play(t):
    textCentered("fin", finale, StageW / 2, 140, gold.alpha(bow.fade(t, 0.4, 0.4)))
  curtain(t)

# Sound: a chime as each voice comes on, a falling trio for the bow, a tick for each curtain.
const notes = [523.25, 659.25, 783.99]
tick(curtainUp.start + 0.1, 196.0, db = -16)
chime(overture.at(0.3), 392.0, durMs = 1400, gain = 0.08)
for i in 0 .. 2:
  chime(voice[i].at(0.1), notes[i], pan = (i.float - 1) * 0.6, gain = 0.09)
  chime(bow.at(0.25 * i.float + 0.3), notes[2 - i], durMs = 700, pan = (i.float - 1) * 0.6, gain = 0.07)
riser(curtainDown.start, lead = 0.8)
tick(curtainDown.stop - 0.1, 196.0, db = -16)

film(score, draw)
