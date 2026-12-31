"""nimshot for Python: films for Bloodshot, drawn through Nim.

Every drawing call goes to nimshot (Nim) through the nimshotpy extension module; this package
adds the Pythonic parts: the @film decorator and Score, a film laid out in acts and scenes.

    from nimshot import *

    score = Score()
    hello = score.scene("hello", 2.0)

    @film(score)
    def draw(t):
        panel("sky", 0, 0, 0, W, H, "#0a1226")
        if hello.on(t):
            text("hi", HI, W / 2, 240, "#ecf4ff", alpha=hello.fade(t), center=True)
"""
from dataclasses import dataclass, field

import nimshotpy
from nimshotpy import (  # noqa: F401  re-exported
    panel, disc, label, label_width, text, mix, ramp, ease_out, ease_out_cubic, ease_in_out,
    flash, rnd, beat, chime, riser, tick, preview,
)

W, H = 960.0, 540.0


@dataclass(frozen=True)
class Scene:
    """A stretch of the film with its own clock."""
    name: str
    start: float
    dur: float
    act: str = ""

    @property
    def stop(self):
        return self.start + self.dur

    def local(self, t):
        """Seconds since the scene began."""
        return t - self.start

    def progress(self, t):
        """0 ... 1 across the scene."""
        return ramp(t, self.start, self.dur)

    def on(self, t, pad=0.0):
        """Is the scene playing at t? pad widens it."""
        return self.start - pad <= t < self.stop + pad

    def at(self, offset):
        """Film time of a moment in the scene."""
        return self.start + offset

    def fade(self, t, fade_in=0.3, fade_out=0.3):
        """0 -> 1 over the first fade_in seconds, 1 -> 0 over the last fade_out."""
        return min(ramp(t, self.start, fade_in), 1.0 - ramp(t, self.stop - fade_out, fade_out))


@dataclass
class Score:
    """A film as a list of scenes, one after the other (or overlapping, for cross-fades)."""
    scenes: list = field(default_factory=list)
    acts: list = field(default_factory=list)
    cursor: float = 0.0

    def act(self, name):
        """Begin a new act: the scenes added next belong to it."""
        self.acts.append(name)

    def scene(self, name, dur, overlap=0.0, gap=0.0):
        """Add a scene after the last one; overlap starts it early, gap leaves a pause."""
        s = Scene(name, max(0.0, self.cursor - overlap + gap), dur, self.acts[-1] if self.acts else "")
        self.scenes.append(s)
        self.cursor = max(self.cursor, s.stop)
        return s

    def __getitem__(self, name):
        return next(s for s in self.scenes if s.name == name)

    @property
    def duration(self):
        return self.cursor


def film(length):
    """Decorator: @film(7.0) or @film(score) on def draw(t) registers the film."""
    seconds = length.duration if isinstance(length, Score) else float(length)

    def register(draw):
        nimshotpy.film(seconds, draw)
        return draw
    return register


__all__ = [
    "W", "H", "Scene", "Score", "film", "panel", "disc", "label", "label_width", "text", "mix",
    "ramp", "ease_out", "ease_out_cubic", "ease_in_out", "flash", "rnd", "beat", "chime", "riser", "tick",
]
