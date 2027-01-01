# nimshot

Films for [Bloodshot](https://github.com/anomalyco/bloodshot), written in Nim, Python or TypeScript.

Bloodshot is the code-first film studio Kit Langton's team wrote in [Blood](https://blood-lang.org). A Bloodshot
film is a function from time to shapes: Bloodshot draws them on the GPU, adds motion blur and sound, checks every
frame (motion, clipping, contrast, loudness) and encodes the video. nimshot lets you write that function in Nim,
or in Python or TypeScript through Nim, and plays it in Bloodshot. Not affiliated with Anomaly or Bloodshot.

```nim
import nimshot

let hello = label("hello, Bloodshot", 48, FaceMedium)
var score = Score()
let enter = score.scene("enter", 1.5)
let hold = score.scene("hold", 1.5)

proc draw(t: Time) =
  panel("sky", 0, 0, 0, StageW, StageH, rgb(12, 14, 30))
  let u = easeOut(enter.progress(t))
  textCentered("hello", hello, StageW / 2, 220 + 30 * (1 - u), rgb(246, 238, 222).alpha(u))
  hold.play(t):
    panel("line", 0, StageW / 2 - 90 * progress, 300, 180 * progress, 3, rgb(255, 196, 92))

chime(enter.at(0.2), 523.25)
film(score, draw)
```

![The operetta example, rendered in Bloodshot from TypeScript](docs/devlog/data/the_plan_for_nimshot/operetta.jpg)

The same film in [Python](examples/starter.py) and [TypeScript](examples/starter.ts) reads the same and gives the
same pixels.

## Try it

```sh
nimble build                              # or: nim c -d:release -o:bin/nimshot src/nimshot/cli.nim
bin/nimshot new hello.ts                  # a starter film (.nim, .py or .ts)
bin/nimshot preview hello.ts              # hello.mp4 in seconds, no Bloodshot needed
bin/nimshot preview hello.ts --out f.png --at 2.0
bin/nimshot render hello.ts               # the real thing, in Bloodshot (docs/bloodshot.md)
bin/nimshot doctor                        # what is installed, what is missing
```

`preview` is nimshot's own CPU player: anti-aliased shapes, text in Inter, synthesized sound, ffmpeg. It is
for seeing a film while you write it. `render`, `verify` and `still` build Bloodshot's generic player
around your film and run Bloodshot itself.

## What is here

| Path | What |
| --- | --- |
| `src/nimshot.nim` | the library: `import nimshot` |
| `src/nimshot/core.nim` | the film model: shapes, text, colours, easing, sound cues |
| `src/nimshot/scenes.nim` | `Score`: a film in acts and scenes, each with its own clock |
| `src/nimshot/abi.nim` | the C functions Bloodshot's player calls (`bloodshot_nf_*`) |
| `src/nimshot/preview.nim` | the quick player (no Bloodshot) |
| `src/nimshot/cli.nim` | the `nimshot` command |
| `blood/nimfilm.blood` | the generic Bloodshot film that plays any nimshot film |
| `python/` | `nimshot` for Python: `nimshotpy.nim` (nimpy module), the package, `bridge.nim` |
| `typescript/` | `nimshot` for TypeScript: `nimshot.ts` (typed API), `bridge.nim` (QuickJS-ng) |
| `examples/` | `operetta` (three acts, in all three languages), the narry films, starters |
| `docs/` | the site (nimib notebooks: devlog, roadmap, decisions), [scenes](docs/scenes.md), [Bloodshot setup](docs/bloodshot.md) |

## Working on it

```sh
sh tools/setup.sh          # Nim and the pages' dependencies (deps/, pinned in deps.lock)
nim r tests/all.nim        # the fast tests
nim r tests/tlanguages.nim # the same film in Nim, Python and TypeScript gives the same pixels
nim r docs/all.nim         # the site: devlog, roadmap, decisions (https://pietroppeter.github.io/nimshot/)
```

The repository is set up the way [narry](https://github.com/pietroppeter/narry) is, from its stage: steps with a devlog post
each, a roadmap, decision records. The working rules are in [AGENTS.md](AGENTS.md).

## Status

A proof of concept turned into the start of a framework (December 2026). Works: Nim, Python and TypeScript
films, previews, Bloodshot renders and checks on Linux (cloud, CPU). Shapes are rounded rectangles, discs and
one-line text; sound is chimes, risers and ticks. Next: paths and gradients, packaging for pip and npm, a
browser preview. See the post [The plan for nimshot](https://pietroppeter.github.io/nimshot/devlog/the-plan-for-nimshot/).

The proof of concept and its write-up: the nimshot page in
[claude-artifacts](https://github.com/pietroppeter/claude-artifacts/tree/main/nimshot).

## How it is made

nimshot is written by Pietro Peterlongo with Claude, an AI model by Anthropic: Claude writes the code and the pages,
Pietro decides and reviews. The library is MIT.
