## nimshot: films for Bloodshot, written in Nim (and in Python and TypeScript, through Nim).
##
## A film is a proc from time to shapes, plus sound cues. `import nimshot`, draw with `panel`,
## `disc` and `text`, add sound with `chime`, `riser` and `tick`, and register it with
## `film(seconds, draw)`, or lay it out in scenes with a `Score` (see `nimshot/scenes`).
## Then: `nimshot preview film.nim` (seconds, no Bloodshot needed) or `nimshot render film.nim`.
import nimshot/[core, scenes, abi, version]
export core, scenes, version
