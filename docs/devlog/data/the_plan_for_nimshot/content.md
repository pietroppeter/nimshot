<!-- What this post says, in short, for agents and for whoever rewrites it. -->
# The plan for nimshot

## Point

nimshot lets a Bloodshot film be written in Nim, Python or TypeScript. The proof of concept became a library and a command (pull request 1);
this post sets the repository up as narry is (Operetta, narry's stage) and writes down the phases.

## Facts

- A film is a pure function from time to shapes (panel, disc, text), plus sound cues and a length, in `src/nimshot/core.nim`.
- Every film becomes one static library with nine `bloodshot_nf_*` functions; `blood/nimfilm.blood` plays it, recording a tape at 240 Hz.
- Python goes through nimpy and a bridge that embeds CPython; TypeScript through bun and QuickJS-ng.
- `nimshot preview` is a CPU player: a 7 s film in about 3 s, against about 100 s in Bloodshot on four cloud cores. No blur, grade or checks.
- The operetta (9 s, three acts) gives the same pixels in the three languages, checked in CI, and passed Bloodshot's checks.
- Bloodshot is the reference (decision 0003). Acts and scenes (`Score`) came from a misreading of "operetta" and stay until Pietro decides (decision 0004).

## Not known

- Why Bloodshot draws a faint large disc much brighter than the preview.
- Whether Bloodshot should stay pinned.

## Links

- narry's stage: https://github.com/pietroppeter/narry (tools/stage.nim)
- Operetta: https://pietroppeter.github.io/claude-artifacts/a-month-with-claude/#part-two
- Roadmap: phase 1 shapes worth filming, phase 2 films anywhere.
