## nimshot/abi: the C functions (`bloodshot_nf_*`) that the generic Blood player
## `blood/nimfilm.blood` calls. Bloodshot still does the drawing, the motion blur, the checks,
## the sound mixing and the encoding; Nim only says what is where, when.
##
## A film becomes a static library with these symbols:
## `nim c --app:staticlib --noMain --mm:arc -d:release film.nim` (the `nimshot` CLI does it).
## Keep `Cmd` and `Cue` in step with `NfCmd` and `NfCue` in nimfilm.blood.
{.used.}
import ./core

proc NimMain() {.importc.}
var started = false

proc bloodshot_nf_init(): uint32 {.exportc, cdecl.} =
  if not started:
    NimMain()      # runs the film module's top level: labels, cues, film(...)
    started = true
  1
proc bloodshot_nf_duration_ns(): uint64 {.exportc, cdecl.} = uint64(duration() * 1e9)
proc bloodshot_nf_label_count(): uint32 {.exportc, cdecl.} = labelCount().uint32
proc bloodshot_nf_label_text(i: uint32; buf: ptr UncheckedArray[char]; cap: csize_t): uint32 {.exportc, cdecl.} =
  let s = labelList()[i].text
  for j in 0 ..< min(s.len, cap.int): buf[j] = s[j]
  s.len.uint32
proc bloodshot_nf_label_style(i: uint32; buf: ptr UncheckedArray[float32]; cap: csize_t): uint32 {.exportc, cdecl.} =
  if cap >= 2: buf[0] = labelList()[i].size; buf[1] = labelList()[i].face.float32
  2
proc bloodshot_nf_set_label_width(i: uint32; w: float32): uint32 {.exportc, cdecl.} =
  setLabelWidth(i.int, w); 1
proc bloodshot_nf_frame(tNs: uint64; buf: ptr UncheckedArray[Cmd]; cap: csize_t): uint32 {.exportc, cdecl.} =
  ## Draw the instant `tNs` into the caller's buffer; returns how many shapes there are.
  let (p, n) = runFrame(tNs.float / 1e9)
  if n > 0: copyMem(buf[0].addr, p, min(n, cap.int) * sizeof(Cmd))
  n.uint32
proc bloodshot_nf_cue_count(): uint32 {.exportc, cdecl.} = cueBuffer()[1].uint32
proc bloodshot_nf_cues(buf: ptr UncheckedArray[Cue]; cap: csize_t): uint32 {.exportc, cdecl.} =
  let (p, n) = cueBuffer()
  if n > 0: copyMem(buf[0].addr, p, min(n, cap.int) * sizeof(Cue))
  n.uint32
