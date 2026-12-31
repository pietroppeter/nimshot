## A new nimshot film. Preview it with `nimshot preview FILE`, render it with `nimshot render FILE`.
import nimshot

let
  night = rgb(12, 14, 30)
  cream = rgb(246, 238, 222)
  gold = rgb(255, 196, 92)
  hello = label("hello, Bloodshot", 48, FaceMedium)

var score = Score()
let enter = score.scene("enter", 1.5)
let hold = score.scene("hold", 1.5)

proc draw(t: Time) =
  panel("sky", 0, 0, 0, StageW, StageH, night)
  let u = easeOut(enter.progress(t))
  textCentered("hello", hello, StageW / 2, 220 + 30 * (1 - u), cream.alpha(u))
  hold.play(t):
    let grow = easeOut(progress)
    panel("line", 0, StageW / 2 - 90 * grow, 300, 180 * grow, 3, gold, radius = 1.5)

chime(enter.at(0.2), 523.25)
chime(hold.at(0.0), 783.99)
film(score, draw)
