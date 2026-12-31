// A little operetta in three acts, in TypeScript. Same film as operetta.nim and operetta.py.
import { W, H, type Color, Score, panel, disc, text, label, mix, ramp, easeOut, easeInOut, chime, riser, tick,
         film } from "nimshot"

const NIGHT: Color = "#0c0e1e", VELVET: Color = "#7a162c", FOLD: Color = "#5c0e20"
const CREAM: Color = "#f6eede", GOLD: Color = "#ffc45c", FLOOR: Color = "#1e1828"
const VOICES: Color[] = ["#ffe178", "#6eaaff", "#5cd6c4"] // Nim, Python, TypeScript

const title = label("nimshot", 64, "medium")
const subtitle = label("films for Bloodshot, in three voices", 18)
const names = ["Nim", "Python", "TypeScript"].map((n) => label(n, 26, "medium"))
const lines = ["film(score, draw)", "@film(score)", "film(score, draw)"].map((s) => label(s, 18, "mono"))
const finale = label("fin", 28, "medium")

const score = new Score()
score.act("I. Overture")
const curtainUp = score.scene("curtain up", 1.6)
const overture = score.scene("title", 2.2, { overlap: 0.4 })
score.act("II. Three voices")
const voice = [score.scene("Nim", 1.0), score.scene("Python", 1.0, { overlap: 0.4 }),
               score.scene("TypeScript", 1.0, { overlap: 0.4 })]
score.act("III. Finale")
const bow = score.scene("bow", 1.8, { gap: 0.4 })
const curtainDown = score.scene("curtain down", 1.4, { overlap: 0.2 })

const [CARD_W, CARD_H, CARD_Y] = [220, 150, 250]

/** Two velvet halves with a few folds. */
function curtain(t: number) {
  const opened = easeInOut(curtainUp.progress(t)) - easeInOut(curtainDown.progress(t))
  const half = (W / 2) * (1 - 0.92 * opened)
  for (let side = 0; side < 2; side++) {
    const x = side === 0 ? 0 : W - half
    panel(["curtain", side], { x, y: 0, w: half, h: H }, { fill: VELVET })
    for (let k = 0; k < 5; k++) {
      const fx = x + (half * (k + 0.5)) / 5
      panel(["fold", side * 5 + k], { x: fx - 3, y: 0, w: 6, h: H }, { fill: FOLD, alpha: 0.8 })
    }
  }
  panel(["valance", 0], { x: 0, y: 0, w: W, h: 34 }, { fill: FOLD })
  panel(["trim", 0], { x: 0, y: 34, w: W, h: 3 }, { fill: GOLD, alpha: 0.9 })
}

function card(i: number, t: number) {
  const s = voice[i]
  if (t < s.start) return
  const u = easeOut(s.progress(t))
  const dip = Math.sin(Math.PI * ramp(t, bow.at(0.25 * i), 0.6)) * 18 // each card bows in turn
  const fadeAll = 1 - ramp(t, curtainDown.start, 0.6)
  const x = W / 2 + (i - 1) * (CARD_W + 30) - CARD_W / 2
  const y = CARD_Y + 60 * (1 - u) + dip
  const a = u * fadeAll
  panel(["card", i], { x, y, w: CARD_W, h: CARD_H }, { fill: mix(NIGHT, VOICES[i], 0.16), alpha: a, radius: 14 })
  panel(["bar", i], { x, y, w: CARD_W, h: 5 }, { fill: VOICES[i], alpha: a, radius: 2.5 })
  text(`name${i}`, names[i], { x: x + CARD_W / 2, y: y + 34, center: true }, { fill: CREAM, alpha: a })
  text(`line${i}`, lines[i], { x: x + CARD_W / 2, y: y + 92, center: true }, { fill: CREAM, alpha: a })
}

film(score, (t) => {
  panel(["stage", 0], { x: 0, y: 0, w: W, h: H }, { fill: NIGHT })
  panel(["floor", 0], { x: 0, y: H - 70, w: W, h: 70 }, { fill: FLOOR })
  const d = CARD_W + 30 // the spotlight follows the voice that is singing
  const spot = W / 2 - d * easeInOut(voice[0].progress(t)) + d * easeInOut(voice[1].progress(t)) +
               d * easeInOut(voice[2].progress(t)) - d * easeInOut(bow.progress(t))
  const lit = overture.fade(t, 0.6, 0.6) + (1 - ramp(t, bow.stop, 0.4)) * ramp(t, voice[0].start, 0.4)
  disc(["spot", 0], spot, 310, 200, { fill: CREAM, alpha: 0.025 * Math.min(lit, 1) })
  overture.play(t, (local) => {
    const a = overture.fade(t, 0.5, 0.5)
    text("title", title, { x: W / 2, y: 150 + 14 * (1 - easeOut(Math.min(local / 0.8, 1))), center: true },
         { fill: CREAM, alpha: a })
    const grow = easeOut(ramp(local, 0.3, 0.6))
    panel(["line", 0], { x: W / 2 - 70 * grow, y: 238, w: 140 * grow, h: 2 }, { fill: GOLD, alpha: grow * a })
    text("subtitle", subtitle, { x: W / 2, y: 252, center: true }, { fill: CREAM, alpha: 0.8 * a * ramp(local, 0.5, 0.5) })
  })
  for (let i = 0; i < 3; i++) card(i, t)
  bow.play(t, () => text("fin", finale, { x: W / 2, y: 140, center: true }, { fill: GOLD, alpha: bow.fade(t, 0.4, 0.4) }))
  curtain(t)
})

const NOTES = [523.25, 659.25, 783.99]
tick(curtainUp.start + 0.1, 196.0, { db: -16 })
chime(overture.at(0.3), 392.0, { durMs: 1400, gain: 0.08 })
for (let i = 0; i < 3; i++) {
  chime(voice[i].at(0.1), NOTES[i], { pan: (i - 1) * 0.6, gain: 0.09 })
  chime(bow.at(0.25 * i + 0.3), NOTES[2 - i], { durMs: 700, pan: (i - 1) * 0.6, gain: 0.07 })
}
riser(curtainDown.start, { lead: 0.8 })
tick(curtainDown.stop - 0.1, 196.0, { db: -16 })
