"""A little operetta in three acts, in Python. Same film as operetta.nim and operetta.ts."""
from math import sin, pi
from nimshot import *

NIGHT, VELVET, FOLD, CREAM, GOLD = "#0c0e1e", "#7a162c", "#5c0e20", "#f6eede", "#ffc45c"
VOICES = ["#ffe178", "#6eaaff", "#5cd6c4"]  # Nim, Python, TypeScript
FLOOR = "#1e1828"

title = label("nimshot", 64, face="medium")
subtitle = label("films for Bloodshot, in three voices", 18)
names = [label(n, 26, face="medium") for n in ("Nim", "Python", "TypeScript")]
lines = [label(s, 18, face="mono") for s in ("film(score, draw)", "@film(score)", "film(score, draw)")]
finale = label("fin", 28, face="medium")

score = Score()
score.act("I. Overture")
curtain_up = score.scene("curtain up", 1.6)
overture = score.scene("title", 2.2, overlap=0.4)
score.act("II. Three voices")
voice = [score.scene("Nim", 1.0), score.scene("Python", 1.0, overlap=0.4),
         score.scene("TypeScript", 1.0, overlap=0.4)]
score.act("III. Finale")
bow = score.scene("bow", 1.8, gap=0.4)
curtain_down = score.scene("curtain down", 1.4, overlap=0.2)

CARD_W, CARD_H, CARD_Y = 220.0, 150.0, 250.0


def curtain(t):
    """Two velvet halves with a few folds."""
    opened = ease_in_out(curtain_up.progress(t)) - ease_in_out(curtain_down.progress(t))
    half = W / 2 * (1 - 0.92 * opened)
    for side in range(2):
        x = 0.0 if side == 0 else W - half
        panel("curtain", side, x, 0, half, H, VELVET)
        for k in range(5):
            fx = x + half * (k + 0.5) / 5
            panel("fold", side * 5 + k, fx - 3, 0, 6, H, FOLD, alpha=0.8)
    panel("valance", 0, 0, 0, W, 34, FOLD)
    panel("trim", 0, 0, 34, W, 3, GOLD, alpha=0.9)


def card(i, t):
    s = voice[i]
    if t < s.start:
        return
    u = ease_out(s.progress(t))
    dip = sin(pi * ramp(t, bow.at(0.25 * i), 0.6)) * 18  # each card bows in turn
    fade_all = 1 - ramp(t, curtain_down.start, 0.6)
    x = W / 2 + (i - 1) * (CARD_W + 30) - CARD_W / 2
    y = CARD_Y + 60 * (1 - u) + dip
    a = u * fade_all
    panel("card", i, x, y, CARD_W, CARD_H, mix(NIGHT, VOICES[i], 0.16), alpha=a, radius=14)
    panel("bar", i, x, y, CARD_W, 5, VOICES[i], alpha=a, radius=2.5)
    text(f"name{i}", names[i], x + CARD_W / 2, y + 34, CREAM, alpha=a, center=True)
    text(f"line{i}", lines[i], x + CARD_W / 2, y + 92, CREAM, alpha=a, center=True)


@film(score)
def draw(t):
    panel("stage", 0, 0, 0, W, H, NIGHT)
    panel("floor", 0, 0, H - 70, W, 70, FLOOR)
    d = CARD_W + 30  # the spotlight follows the voice that is singing
    spot = (W / 2 - d * ease_in_out(voice[0].progress(t)) + d * ease_in_out(voice[1].progress(t))
            + d * ease_in_out(voice[2].progress(t)) - d * ease_in_out(bow.progress(t)))
    lit = overture.fade(t, 0.6, 0.6) + (1 - ramp(t, bow.stop, 0.4)) * ramp(t, voice[0].start, 0.4)
    disc("spot", 0, spot, 310, 200, CREAM, alpha=0.025 * min(lit, 1.0))
    if overture.on(t):
        local = overture.local(t)
        a = overture.fade(t, 0.5, 0.5)
        text("title", title, W / 2, 150 + 14 * (1 - ease_out(min(local / 0.8, 1.0))), CREAM, alpha=a, center=True)
        grow = ease_out(ramp(local, 0.3, 0.6))
        panel("line", 0, W / 2 - 70 * grow, 238, 140 * grow, 2, GOLD, alpha=grow * a)
        text("subtitle", subtitle, W / 2, 252, CREAM, alpha=0.8 * a * ramp(local, 0.5, 0.5), center=True)
    for i in range(3):
        card(i, t)
    if bow.on(t):
        text("fin", finale, W / 2, 140, GOLD, alpha=bow.fade(t, 0.4, 0.4), center=True)
    curtain(t)


NOTES = [523.25, 659.25, 783.99]
tick(curtain_up.start + 0.1, 196.0, db=-16)
chime(overture.at(0.3), 392.0, dur_ms=1400, gain=0.08)
for i in range(3):
    chime(voice[i].at(0.1), NOTES[i], pan=(i - 1) * 0.6, gain=0.09)
    chime(bow.at(0.25 * i + 0.3), NOTES[2 - i], dur_ms=700, pan=(i - 1) * 0.6, gain=0.07)
riser(curtain_down.start, lead=0.8)
tick(curtain_down.stop - 0.1, 196.0, db=-16)
