"""A new nimshot film. Preview it with `nimshot preview FILE`, render it with `nimshot render FILE`."""
from nimshot import *

NIGHT, CREAM, GOLD = "#0c0e1e", "#f6eede", "#ffc45c"
hello = label("hello, Bloodshot", 48, face="medium")

score = Score()
enter = score.scene("enter", 1.5)
hold = score.scene("hold", 1.5)


@film(score)
def draw(t):
    panel("sky", 0, 0, 0, W, H, NIGHT)
    u = ease_out(enter.progress(t))
    text("hello", hello, W / 2, 220 + 30 * (1 - u), CREAM, alpha=u, center=True)
    if hold.on(t):
        grow = ease_out(hold.progress(t))
        panel("line", 0, W / 2 - 90 * grow, 300, 180 * grow, 3, GOLD, radius=1.5)


chime(enter.at(0.2), 523.25)
chime(hold.at(0.0), 783.99)
