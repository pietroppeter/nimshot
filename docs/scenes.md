# Scenes

A `Score` lays a film out as acts and scenes. Each scene starts where the previous one ends, or earlier
(`overlap`, for cross-fades), or later (`gap`). Each scene has its own clock.

## Contents

- [The same score in three languages](#the-same-score-in-three-languages)
- [What a scene gives you](#what-a-scene-gives-you)
- [Tips from Bloodshot's checks](#tips-from-bloodshots-checks)

## The same score in three languages

From [examples/operetta.nim](../examples/operetta.nim), [.py](../examples/operetta.py) and
[.ts](../examples/operetta.ts):

```nim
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
film(score, draw)
```

```python
score = Score()
score.act("I. Overture")
curtain_up = score.scene("curtain up", 1.6)
overture = score.scene("title", 2.2, overlap=0.4)
...

@film(score)
def draw(t): ...
```

```ts
const score = new Score()
score.act("I. Overture")
const curtainUp = score.scene("curtain up", 1.6)
const overture = score.scene("title", 2.2, { overlap: 0.4 })
...
film(score, (t) => { ... })
```

## What a scene gives you

| Call | Gives |
| --- | --- |
| `s.start`, `s.dur`, `s.stop` | where the scene sits, in film seconds |
| `s.on(t, pad)` | whether it plays at `t` (`pad` widens it) |
| `s.local(t)` | seconds since the scene began |
| `s.progress(t)` | 0 at the start, 1 at the end, clamped |
| `s.fade(t, in, out)` | 0 to 1 over the first `in` seconds, back to 0 over the last `out` |
| `s.at(offset)` | the film time of a moment in the scene: use it for sound cues |
| `s.play(t): body` (Nim), `s.play(t, fn)` (TS) | runs the body while the scene plays, with `local` and `progress` |
| `score.duration`, `score["name"]` (Nim, Python), `score.get(name)` (TS) | the whole length; a scene by name |

Place sounds with `scene.at(...)`, not with absolute seconds: then lengthening one scene moves its
sounds and everything after it.

## Tips from Bloodshot's checks

`nimshot verify` runs Bloodshot's frame checks. The operetta failed them twice before it passed:

- **Clip**: nothing may spill outside the 960 x 540 stage. The spotlight disc (radius 220 at y 330) went
  10 points below the bottom.
- **Contrast**: text below 4.5:1 (WCAG) fails, even 18 pt text. Light text on a *translucent* card failed
  although it looked fine; the same card made opaque (`mix(night, voice, 0.16)` instead of
  `voice.alpha(0.16)`) passes. Prefer opaque colours under text.

The quick preview does not run these checks.
