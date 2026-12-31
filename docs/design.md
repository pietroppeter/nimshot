# nimshot design

How nimshot works today, and where the Python and TypeScript versions could go.

## Contents

- [The film model](#the-film-model)
- [How a film reaches Bloodshot](#how-a-film-reaches-bloodshot)
- [The quick preview](#the-quick-preview)
- [Scenes: the operetta layer](#scenes-the-operetta-layer)
- [Python: today and next](#python-today-and-next)
- [TypeScript: today and next](#typescript-today-and-next)
- [A tape format, so no language has to be embedded](#a-tape-format-so-no-language-has-to-be-embedded)
- [Roadmap](#roadmap)
- [Open questions](#open-questions)

## The film model

A film is what a Bloodshot film is: a pure function from an instant `t` to a list of shapes, plus a list of
sound cues and a length. `src/nimshot/core.nim` keeps both lists.

- **Shapes**: `panel` (a rounded rectangle), `disc` (a panel with full radius) and `text` (one line, declared up
  front with `label` so Bloodshot can measure it in the real font before frame 0). Each shape has a key, a name
  and an index such as `("cell", 3)`, that names it across frames: Bloodshot's motion checks follow shapes by
  key, so a shape that jumps or pops in is flagged.
- **Time helpers**: `ramp`, `easeOut`, `easeInOut`, `flash`, `beat`, `rnd` (the same pseudo random number for
  every `(i, k)`, so any frame can be drawn alone, in any order).
- **Sound cues**: `chime`, `riser`, `tick`, synthesized by Bloodshot's sfx track.

No state carries from one frame to the next. That is what makes the same film give the same pixels in three
languages, and what lets Bloodshot sample any instant (motion blur takes 8 per frame).

## How a film reaches Bloodshot

```
film.nim ──nim c --app:staticlib──▶ libnimfilm.a ──linked into──▶ nimfilm (Bloodshot's generic player)
film.py  ──▶ python/bridge.nim (embeds CPython, nimpy) ──▶ libnimfilm.a
film.ts  ──bun build──▶ film.js ──▶ typescript/bridge.nim (embeds QuickJS-ng) ──▶ libnimfilm.a
```

`blood/nimfilm.blood` is one Bloodshot film that plays any nimshot film. It calls nine C functions
(`bloodshot_nf_*`, in `src/nimshot/abi.nim`): init, duration, labels (text, style, width back from Bloodshot),
one frame, the cues. Bloodshot's `Painter.draw` cannot call C (it holds no services), so `build_scene` records a
**tape** first: every shape at 240 instants a second. `draw` plays the tape back, blending the two nearest
instants shape by shape (matched by key). Python and TypeScript films do not ship their own player: their
bridge answers the same nine functions, so for Bloodshot every film is a Nim film.

`nimshot render` does the plumbing: it builds the library, installs it in `/usr/local/lib`, copies the player
into the Bloodshot checkout, adds `"nimfilm"` to the Linux libs in `src/package.blood`, and runs
`./scripts/bloodshot render nimfilm`.

## The quick preview

`src/nimshot/preview.nim` plays a film on the CPU: signed-distance rounded rectangles (anti-aliased), text
through stb_truetype in Inter and JetBrains Mono, sound synthesized into a WAV, all piped to ffmpeg. A 7 s film
takes about 3 s, against about 100 s in Bloodshot on 4 cloud cores. It skips motion blur, the cinema grade and
the checks, so colours are a little darker and flatter than in Bloodshot (compare
[the two](media/preview-vs-bloodshot.jpg)), but positions, timing and text widths match.

For a Nim film the CLI writes a two-line main (`import film; previewFromArgs(...)`): importing the film runs
its top level (labels, cues, `film(...)`), then the preview plays it. Python calls `nimshotpy.preview`, and
TypeScript builds its bridge as a program with `-d:nimshotPreview`.

## Scenes: the operetta layer

`src/nimshot/scenes.nim` (and `Score` in Python and TypeScript) lays a film out as acts and scenes, one after
the other, overlapping for cross-fades or with gaps. Each scene has its own clock (`local`, `progress`, `fade`,
`at`), so a scene never needs to know where in the film it sits: lengthen the overture and every later scene
moves with it, including the sound cues placed with `scene.at(...)`. See [scenes.md](scenes.md).

The name and the shape of this layer are a working guess at "operetta-like" and are easy to change: it is
one small module per language, and nothing below it depends on it. If the idea was closer to Remotion
(`<Sequence from durationInFrames>`, compositions) or Motion Canvas (generators that `yield` per step), it
fits in the same place.

## Python: today and next

**Today.** `python/nimshotpy.nim` is a nimpy extension module (`nimshotpy.so`) exporting the drawing,
easing, colour and sound procs in snake case. `python/nimshot/` is the package films import (`from nimshot
import *`): it re-exports nimshotpy and adds `@film(...)` and `Score`/`Scene` as dataclasses. Colours are hex
strings (`"#0a1226"`, or `"#rrggbbaa"`) with an `alpha=` keyword. For Bloodshot, `python/bridge.nim` starts
CPython inside the player (nimpy loads libpython), imports the film and forwards the nine calls.

Gotcha already met: Nim ignores case and underscores, so a Python-facing `ease_out` IS `easeOut`; call
`nimshot.easeOut` explicitly or it calls itself forever.

**Next**, in order of value:

1. **Batch calls.** A snowfall is 400 `disc` calls a frame, each crossing into Nim; at Bloodshot's 240 Hz
   tape that is 700,000 calls for 7 s. `discs(name, xs, ys, rs, fill, alpha)` taking lists or NumPy arrays
   (through the buffer protocol) makes one call a frame. Same in TypeScript with typed arrays.
2. **A wheel.** `pip install nimshot` with `nimshotpy.so` and the `nimshot` command prebuilt per platform
   (cibuildwheel, Nim compiled in CI), so Python users never see Nim. Plus a generated `.pyi` stub (nimpy
   gives none) for editors.
3. **Notebooks.** `preview()` returning an inline video in Jupyter and in nimib.py, so a film can be written
   in a notebook cell by cell, scene by scene.
4. **Pythonic sugar where it pays**: `with scene.during(t) as s:`, colours as a small `Color` type next to hex
   strings, `Paint` keywords shared by all shapes.

## TypeScript: today and next

**Today.** `typescript/nimshot.ts` is a typed API (`panel(key, box, paint)`, `Color` as a template literal
type, `Score` and `Scene` classes). Films import from `"nimshot"`; a `tsconfig.json` next to them maps that to
`typescript/nimshot.ts` (`nimshot new film.ts` writes one). `bun build --format=iife` bundles the film, and
`typescript/bridge.nim` runs it in QuickJS-ng compiled into the same static library as nimshot, so every
call lands straight in Nim: no Node, no second process.

**Next**, in order of value:

1. **A browser preview.** The core is plain Nim with no C, so `nim js` can run it in a page, with a
   `<canvas>` painter in place of the CPU rasteriser. A TypeScript film would then play live in the browser,
   scrubbable, on a phone, in a claude.ai artifact. This is the biggest step for writing films.
2. **An npm package** with the types and a prebuilt `nimshot` binary per platform (optional dependencies,
   as esbuild ships), so `npx nimshot preview film.ts` works without Nim.
3. **Batch calls** with typed arrays, as for Python.
4. **A declarative layer**, if wanted: scenes as components (`<Scene name="title" dur={2.2}>`), the way
   Remotion does it, compiled down to the same `Score`.

## A tape format, so no language has to be embedded

Embedding CPython and QuickJS in Bloodshot's player works, but each new language needs a bridge, and the
Python bridge depends on finding libpython at run time. A simpler contract: **a film writes a tape file**
(labels, cues, and every shape at 240 Hz, the same records `build_scene` already keeps) and `nimfilm.blood`
reads the file instead of calling C. Then any language that can write bytes can make a Bloodshot film, Nim
included, and Bloodshot links nothing extra.

The one thing a tape cannot carry is the reply Bloodshot sends before frame 0: label widths, which films use
to centre text. Two ways out: give each text shape an **anchor** (left, centre, right) and let Bloodshot place
it, so films never need widths; or measure with the same font files in nimshot (the preview already does,
and matches to a fraction of a point). The anchor is cleaner and fixes centring for every front end at once.

## Roadmap

1. Paths and gradients (a polyline or Bézier shape, linear and radial fills), in core, the preview and
   `nimfilm.blood`.
2. Batch shape calls for Python and TypeScript.
3. Text anchors, then the tape format.
4. Browser preview (Nim to JS, canvas).
5. pip and npm packages.
6. Bloodshot 3D (Scene3D) from nimshot: path tracing needs the Mac (MetalRT); in the cloud it is about a
   minute a frame.

## Open questions

- What "operetta-like" meant: the acts-and-scenes `Score` is a guess (see above).
- Whether to pin a Bloodshot commit. Bloodshot moves daily: between 29 and 31 December 2026
  `draw_panel_spec` became `draw_panel` and `draw_text_spec` became `draw_text`, and the libs line in
  `package.blood` changed, which broke the proof of concept's patch (the CLI now edits the line instead).
- Why Bloodshot draws a large faint disc (the operetta's spotlight, alpha 0.025) far brighter than its alpha:
  the preview shows it barely visible. Probably Bloodshot's squircle panel or its blending; worth a look before
  relying on faint overlays.
- Names: `nimshot` for all three languages, or `pyshot` and `tsshot` as in the proof of concept.
