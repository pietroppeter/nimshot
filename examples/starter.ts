// A new nimshot film. Preview it with `nimshot preview FILE`, render it with `nimshot render FILE`.
import { W, H, type Color, Score, panel, text, label, easeOut, chime, film } from "nimshot"

const NIGHT: Color = "#0c0e1e", CREAM: Color = "#f6eede", GOLD: Color = "#ffc45c"
const hello = label("hello, Bloodshot", 48, "medium")

const score = new Score()
const enter = score.scene("enter", 1.5)
const hold = score.scene("hold", 1.5)

film(score, (t) => {
  panel(["sky", 0], { x: 0, y: 0, w: W, h: H }, { fill: NIGHT })
  const u = easeOut(enter.progress(t))
  text("hello", hello, { x: W / 2, y: 220 + 30 * (1 - u), center: true }, { fill: CREAM, alpha: u })
  hold.play(t, (_, progress) => {
    const grow = easeOut(progress)
    panel(["line", 0], { x: W / 2 - 90 * grow, y: 300, w: 180 * grow, h: 3 }, { fill: GOLD, radius: 1.5 })
  })
})

chime(enter.at(0.2), 523.25)
chime(hold.at(0.0), 783.99)
