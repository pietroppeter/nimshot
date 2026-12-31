# Working in this repo

nimshot: films for Bloodshot written in Nim, Python and TypeScript. Pietro works mostly from his phone:
changes arrive as PRs he merges there, and a film is reviewed as an mp4 or a contact sheet.

- One film model, in Nim (`src/nimshot/core.nim`); Python and TypeScript are thin front ends over it.
  A change to the API goes in all three (`python/`, `typescript/`) and in the three copies of `examples/operetta.*`.
- `nim r tests/tscenes.nim` and `nim r tests/tlanguages.nim` (the same film gives the same pixels in all
  three languages) must pass; `tsc -p examples` must be clean.
- Check films with `nimshot preview` (seconds, no Bloodshot). Before saying a film works in Bloodshot, run
  `nimshot verify` and `nimshot render` (docs/bloodshot.md has the cloud recipe).
- Keep `Cmd`/`Cue` in `core.nim` and `NfCmd`/`NfCue` in `blood/nimfilm.blood` in step.
- Write "nimib" (voice dictation turns it into IMIB/NIMIB).
