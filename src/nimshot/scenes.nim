## nimshot/scenes: a film as a little operetta. A `Score` is a list of scenes, one after the
## other (or overlapping, for cross-fades); each scene gives its own local clock, so a scene's
## drawing never needs to know where in the film it sits. Move a scene, the rest follows.
##
## ```nim
## var score = Score()
## let snow  = score.scene("snow", 3.0)
## let grid  = score.scene("grid", 2.5, overlap = 0.5)   # starts 0.5 s before snow ends
## let title = score.scene("title", 3.0)
## proc draw(t: Time) =
##   snow.play(t): drawSnow(local, progress)            # `local` and `progress` are injected
##   grid.play(t): drawGrid(local, progress)
## film(score, draw)
## ```
##
## Acts are scores of scenes: `score.act("I")` starts a new act; `score.acts` lists them.
import ./core

type
  Scene* = object
    name*: string
    act*: string     ## the act it belongs to ("" when the film has none)
    start*: Time     ## when it starts, in film time
    dur*: Time       ## how long it lasts
  Score* = object
    scenes*: seq[Scene]
    acts*: seq[string]
    cursor: Time     ## where the next scene starts

func stop*(s: Scene): Time = s.start + s.dur
func local*(s: Scene; t: Time): Time = t - s.start         ## time since the scene began
func progress*(s: Scene; t: Time): float = ramp(t, s.start, s.dur)  ## 0 ... 1 across the scene
func on*(s: Scene; t: Time; pad = 0.0): bool =
  ## Is the scene playing at `t`? `pad` widens it, for things that fade in early or linger.
  t >= s.start - pad and t < s.stop + pad
func at*(s: Scene; offset: Time): Time = s.start + offset  ## film time of a moment in the scene
func fade*(s: Scene; t: Time; fadeIn = 0.3; fadeOut = 0.3): float =
  ## 0 → 1 over the first `fadeIn` seconds, 1 → 0 over the last `fadeOut`.
  min(ramp(t, s.start, fadeIn), 1.0 - ramp(t, s.stop - fadeOut, fadeOut))

proc act*(score: var Score; name: string) =
  ## Begin a new act: the scenes added next belong to it.
  score.acts.add name

proc scene*(score: var Score; name: string; dur: Time; overlap = 0.0; gap = 0.0): Scene =
  ## Add a scene after the last one. `overlap` starts it before the previous one ends (a
  ## cross-fade), `gap` leaves a pause before it.
  let start = max(0.0, score.cursor - overlap + gap)
  result = Scene(name: name, act: (if score.acts.len > 0: score.acts[^1] else: ""), start: start, dur: dur)
  score.scenes.add result
  score.cursor = max(score.cursor, result.stop)

proc `[]`*(score: Score; name: string): Scene =
  for s in score.scenes:
    if s.name == name: return s
  raise newException(KeyError, "no scene called " & name)

func duration*(score: Score): Time = score.cursor

template play*(s: Scene; t: Time; body: untyped) =
  ## Run `body` while the scene plays, with `local` (seconds into the scene) and `progress`
  ## (0 ... 1) in scope.
  if s.on(t):
    let local {.inject, used.} = s.local(t)
    let progress {.inject, used.} = s.progress(t)
    body

proc film*(score: Score; draw: proc (t: Time) {.nimcall.}) =
  ## Register the film; it lasts as long as the score.
  film(score.duration, draw)
