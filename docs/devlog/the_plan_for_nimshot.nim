## devlog: 1 Jan 2027 09:00 plan.1 | The plan for nimshot | How a film written in Nim, Python or TypeScript reaches Bloodshot today, what the Python and TypeScript versions could become, and the phases that follow.
## kind: plan
import nimib
import ../blocks

nbInit
nb.usePost()

nbText: """
nimshot lets you write a [Bloodshot](https://github.com/anomalyco/bloodshot) film in Nim, Python or TypeScript.
Bloodshot is the film studio written in code by the team that made the Blood language. A Bloodshot film is a function
from time to shapes. Bloodshot draws the shapes on the GPU, adds motion blur and sound, checks every frame for motion,
clipping, contrast and loudness, and encodes the video. nimshot lets you write that function in another language,
then plays it in Bloodshot. Blood is a new language that few people know; nimshot is for people who would rather write
their films in Nim, Python or TypeScript, and still have Bloodshot's checks and its look. nimshot is written by Pietro
Peterlongo with Claude, an AI model by Anthropic, and is not affiliated with Anomaly, the company behind Bloodshot.

This post starts the repository. It says what is already built, how it works, where the Python and TypeScript versions
could go, and which phases come next. The work so far began as a proof of concept on 29 December 2026: one page of Pietro's
[claude-artifacts](https://github.com/pietroppeter/claude-artifacts/tree/main/nimshot), which showed that one small film
could be written in the three languages and played by Bloodshot. [Pull request 1](https://github.com/pietroppeter/nimshot/pull/1)
turned it into a library with a command. This pull request sets the repository up the way
[narry](https://pietroppeter.github.io/narry/), Pietro's array library, is set up: each step of the work gets a post like
this one in a devlog, the steps are listed on a roadmap, choices are written down as numbered decision records, and all of
it is a site built from nimib notebooks. narry has a tool, its *stage*, that writes that setup into a new repository; this
one was made with it.

## What there is, in one film

*The operetta* is a nine-second film in three acts. The curtain opens on the title, three voices come on stage one by
one (Nim, Python, TypeScript), they bow, and the curtain falls. It is written three times, once in each language, in
`examples/operetta.nim`, `.py` and `.ts`. The three give the same pixels: CI takes stills of each at five instants with
the quick preview described below, and the three PNG files are byte for byte the same. Bloodshot then rendered the
TypeScript version on a Linux cloud machine with four cores and no GPU, after its checks reported 540 frames and 0
findings.
"""

nbFilm "the_plan_for_nimshot/operetta.jpg", "Three cards on a dark stage between red curtains: Nim, Python and TypeScript, each with a line of code", "The operetta at 5.4 s, rendered by Bloodshot from the TypeScript version.", 620

nbText: """
## The film model

A film works the same way in nimshot as in Bloodshot. It is a pure function from an instant `t` to a list of shapes,
plus a list of sound cues and a length. `src/nimshot/core.nim` keeps both lists:

- **Shapes.** `panel` is a rounded rectangle, `disc` is a panel with full radius, and `text` is one line of text. Text is
  declared up front with `label`, so Bloodshot can measure it in the real font before frame 0. Each shape has a key, a
  name and an index such as `("cell", 3)`, which names it across frames. Bloodshot's motion checks follow shapes by key,
  so a shape that jumps or pops in gets flagged.
- **Time helpers.** `ramp(t, start, dur)` goes from 0 to 1 over a stretch of time, `easeOut` and `easeInOut` bend that line,
  `flash` is a peak that fades, `beat` turns beats into seconds, and `rnd(i, k)` is a pseudo-random number that depends
  only on two integers, such as a snowflake's number and which of its properties it is for. With no hidden state, any
  frame can be drawn on its own, in any order.
- **Sound cues.** `chime`, `riser` and `tick`, which Bloodshot's sound effects track synthesizes.

A whole film, the starter that `nimshot new hello.nim` writes, in Nim (seconds everywhere):

```nim
import nimshot

let
  night = rgb(12, 14, 30)
  cream = rgb(246, 238, 222)
  hello = label("hello, Bloodshot", 48, FaceMedium)

var score = Score()
let enter = score.scene("enter", 1.5)
let hold = score.scene("hold", 1.5)

proc draw(t: Time) =
  panel("sky", 0, 0, 0, StageW, StageH, night)
  let u = easeOut(enter.progress(t))
  textCentered("hello", hello, StageW / 2, 220 + 30 * (1 - u), cream.alpha(u))

chime(enter.at(0.2), 523.25)
film(score, draw)
```

No state carries from one frame to the next. That is why the same film gives the same pixels in three languages, and
why Bloodshot can sample any instant: its motion blur takes 8 samples per frame.

## How a film reaches Bloodshot
"""

nbMermaid("""
flowchart LR
  N[film.nim] --> L[libnimfilm.a]
  P[film.py] --> PB[python bridge: CPython and nimpy] --> L
  T[film.ts] --> B[bun build] --> TB[typescript bridge: QuickJS-ng] --> L
  L --> F[nimfilm, the generic Bloodshot film] --> V[film.mp4]
""", "Every film becomes the same static library, which Bloodshot's generic player links.")

nbText: """
`blood/nimfilm.blood` is a single Bloodshot film that plays any nimshot film. It calls nine C functions, the
`bloodshot_nf_*` functions in `src/nimshot/abi.nim`: init, the length, the labels (their text, their style, and their
width sent back from Bloodshot), one frame, and the cues. Bloodshot's drawing code cannot call C, so before the first frame the
player asks the film for every shape at 240 instants per second and keeps the answers in memory: we call this list the
**tape**. It then plays the tape back, blending the two nearest
instants shape by shape, matched by key.

Python and TypeScript films have no player of their own. Each has a *bridge*: a small Nim library that starts Python or a
JavaScript engine inside Bloodshot's player and runs the film there. The bridge answers the same nine functions, so to Bloodshot
every film is a Nim film. `nimshot render film.ts` does all the plumbing: it builds the library, installs it, copies the
player into the Bloodshot checkout, adds the library to Bloodshot's link line, and runs Bloodshot.

## A quick player

Bloodshot takes about 100 s to render a 7 s film on four cloud cores, which is too slow while writing a film.
`nimshot preview` is a CPU player written for nimshot. It draws anti-aliased rounded rectangles from their signed
distance, renders text with stb_truetype in Inter and JetBrains Mono, synthesizes the sound, and pipes everything to
ffmpeg. The same 7 s film takes about 3 s. The preview has no motion blur, no cinema grade and no checks, so it looks a
little flatter than Bloodshot. Positions, timing and text widths match.
"""

nbFilm "the_plan_for_nimshot/preview-vs-bloodshot.jpg", "The narry title twice: above as Bloodshot renders it, below as the preview does", "The same instant of the narry title: Bloodshot above, the preview below.", 620

nbText: """
The preview is not the proof that a film works: Bloodshot is. This is decision 0003 on the page
[Decisions](../../decisions/), where every choice a later session could make differently is written down. For example,
Bloodshot draws the operetta's faint spotlight (a disc at 2.5% opacity) much brighter than the preview does; why is not
known yet. The
preview is for writing films, and for CI, which cannot build Bloodshot.

## Scenes: acts and scenes, each with its own clock

`Score` lays a film out as acts and scenes. A scene starts where the previous one ends, or earlier (`overlap`, for
cross-fades), or later (`gap`). Each scene gives its own clock: `scene.local(t)` is the seconds since the scene began, `scene.progress(t)` goes from 0
to 1 across it, `scene.fade(t)` rises and falls at its ends, and `scene.at(offset)` is the film time of a moment in it. Lengthen
the overture, and every later scene moves with it, including the sound cues placed with `scene.at(...)`.
"""

nbText: """
```nim
var score = Score()
score.act("I. Overture")
let curtainUp = score.scene("curtain up", 1.6)
let overture = score.scene("title", 2.2, overlap = 0.4)
score.act("II. Three voices")
let voice = [score.scene("Nim", 1.0), score.scene("Python", 1.0, overlap = 0.4),
             score.scene("TypeScript", 1.0, overlap = 0.4)]
film(score, draw)
```
"""

nbNote("""
This layer came from a misreading. Pietro asked for an "operetta-like framework". That meant the *way the repository is
set up*: Operetta, the way of working from [A month of building with Claude](https://pietroppeter.github.io/claude-artifacts/a-month-with-claude/#part-two),
which narry's stage turns into files. This pull request is that setup. The acts-and-scenes layer is useful in its own
right and costs one small module per language, so it stays until Pietro says otherwise ([decision 0004](../../decisions/)).
""", nkWarning, "Operetta, twice")

nbText: """
## Python today, and next

**Today.** `python/nimshotpy.nim` is a nimpy extension module that exports the drawing, easing, colour and sound
functions in snake case. `python/nimshot/` is the package that films import (`from nimshot import *`). It adds
`@film(...)` and `Score`, written as dataclasses. Colours are hex strings with an `alpha=` keyword. To play a film in
Bloodshot, `python/bridge.nim` starts CPython inside the player.

**Next**, most valuable first:

1. **Batch calls.** A snowfall is 400 `disc` calls per frame, and each call crosses into Nim. At the tape's 240 instants
   per second, that is about 700,000 calls for 7 s of film. A `discs(...)` that takes lists or NumPy arrays would make one
   call per frame.
2. **A wheel.** `pip install nimshot`, with `nimshotpy.so` and `nimshot` prebuilt for each platform, so Python users never
   see Nim. Plus a `.pyi` stub for editors, since nimpy does not generate one.
3. **Notebooks.** `preview()` could return an inline video in Jupyter and in nimib.py, so a film can be written one
   scene per cell.

## TypeScript today, and next

**Today.** `typescript/nimshot.ts` is a typed API: `panel(key, box, paint)`, `Color` as a template literal type, and
`Score` and `Scene` as classes. `bun build` bundles the film, and `typescript/bridge.nim` runs it in QuickJS-ng, compiled
into the same static library as nimshot. No Node runs, and no second process.

**Next**, most valuable first:

1. **A preview in the browser.** The core is plain Nim, so `nim js` can run it in a page, with a `<canvas>` in place of
   the CPU player. A film would then play live and scrub on a phone. This would help most when writing films.
2. **An npm package** with the types and a prebuilt `nimshot` for each platform, so `npx nimshot preview film.ts` works
   without Nim.
3. **Batch calls** with typed arrays, as for Python.

## A tape file, so no language has to be embedded

Embedding CPython and QuickJS works, but each new language needs its own bridge, and the Python bridge has to find
libpython when it runs. A simpler contract is to have a film write the tape itself, as a file, and let `nimfilm.blood`
read it. Then any language that can write bytes can make a Bloodshot film. One thing does not fit on a tape: the label
widths that Bloodshot sends back before frame 0, which films use to centre text. An **anchor** on each text shape (left,
centre or right), placed by Bloodshot, would remove that need for every language at once.

## The phases

The [roadmap](../../roadmap/) has them. **Phase 0** ends with milestone M1: a post that shows the operetta in the three
languages giving the same pixels, with Bloodshot's verdict. Before that, this site gets colours and typefaces of its own;
today it wears narry's. **Phase 1, shapes worth filming**, adds paths and
gradients, batch calls and text anchors. **Phase 2, films anywhere**, adds the browser preview, the tape file, and the
pip and npm packages.
"""

nbNote("""
1. Should the acts-and-scenes layer stay, change, or go?
2. Should GitHub Pages be switched on for this repository (Settings > Pages > Source: GitHub Actions), so the site deploys?
3. Should Bloodshot stay pinned to one commit? It changes daily: between 29 and 31 December 2026, two drawing functions were renamed.
""", nkQuestion, "For Pietro")

nbText: """
## What this changes for the library

It gives the library its way of working: each step is claimed on the roadmap and ships with a devlog post, choices are
decision records, and the site is built from the repository by CI. It also writes down
the phases that come after the framework.

## Sources

- [narry](https://pietroppeter.github.io/narry/) and its stage (`tools/stage.nim`), which this repository starts from.
- [A month of building with Claude](https://pietroppeter.github.io/claude-artifacts/a-month-with-claude/), part two: Operetta.
- [Bloodshot](https://github.com/anomalyco/bloodshot), at the commit pinned in `reference/PIN`.
- [nimpy](https://github.com/yglukhov/nimpy), [QuickJS-ng](https://github.com/quickjs-ng/quickjs), [stb_truetype](https://github.com/nothings/stb).
- [Pull request 1](https://github.com/pietroppeter/nimshot/pull/1): the framework from the proof of concept.
"""

nbSave
