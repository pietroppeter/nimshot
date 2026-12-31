## nimshot/preview: a quick player that needs no Bloodshot. It rasterises the film's shapes on
## the CPU (anti-aliased rounded rectangles, text in Inter through stb_truetype), synthesises
## the sound cues and hands both to ffmpeg. No motion blur, no Bloodshot checks, no cinema
## grade: it is for seeing a film in seconds while writing it, `nimshot render` is the real thing.
import std/[os, osproc, streams, math, strutils, tables, unicode]
import ./core

const vendorDir = currentSourcePath().parentDir / "vendor"
{.passC: "-I" & vendorDir.}
{.compile: vendorDir / "stbtt.c".}

type
  StbFont {.importc: "stbtt_fontinfo", header: "stb_truetype.h".} = object
{.push importc, header: "stb_truetype.h", cdecl.}
proc stbtt_InitFont(info: ptr StbFont; data: ptr uint8; offset: cint): cint
proc stbtt_GetFontOffsetForIndex(data: ptr uint8; index: cint): cint
proc stbtt_ScaleForMappingEmToPixels(info: ptr StbFont; pixels: cfloat): cfloat
proc stbtt_GetFontVMetrics(info: ptr StbFont; ascent, descent, lineGap: ptr cint)
proc stbtt_GetCodepointHMetrics(info: ptr StbFont; cp: cint; advance, lsb: ptr cint)
proc stbtt_GetCodepointKernAdvance(info: ptr StbFont; a, b: cint): cint
proc stbtt_GetCodepointBitmapBoxSubpixel(info: ptr StbFont; cp: cint; sx, sy, shx, shy: cfloat;
                                         x0, y0, x1, y1: ptr cint)
proc stbtt_MakeCodepointBitmapSubpixel(info: ptr StbFont; output: ptr uint8; w, h, stride: cint;
                                       sx, sy, shx, shy: cfloat; cp: cint)
{.pop.}

type
  Font = ref object
    data: string
    info: StbFont
  Mask = object        ## a label drawn once, in white, as coverage
    w, h, ox, oy: int  ## size and offset of the pixels from the label's top-left
    px: seq[uint8]
  Canvas = object
    w, h: int
    scale: float
    rgb: seq[float32]  ## sRGB, 0..1, three per pixel

# ------------------------------------------------------------------ fonts
proc fontFile(face: uint8): string =
  ## Bloodshot's faces, mapped to fonts found on the machine (override with NIMSHOT_FONT_<FACE>).
  let (envName, names) = case face
    of FaceMedium: ("MEDIUM", @["Inter-Medium.otf", "Inter-Medium.ttf", "DejaVuSans.ttf"])
    of 2'u8, FaceBold: ("BOLD", @["Inter-Bold.otf", "Inter-Bold.ttf", "DejaVuSans-Bold.ttf"])
    of FaceMono: ("MONO", @["JetBrainsMono-Regular.ttf", "DejaVuSansMono.ttf"])
    else: ("REGULAR", @["Inter-Regular.otf", "Inter-Regular.ttf", "DejaVuSans.ttf"])
  let env = getEnv("NIMSHOT_FONT_" & envName)
  if env.len > 0: return env
  for name in names:
    for dir in ["/usr/share/fonts", "/usr/local/share/fonts", getHomeDir() / ".local/share/fonts",
                "/Library/Fonts", getHomeDir() / "Library/Fonts", "/System/Library/Fonts"]:
      if dirExists(dir):
        for f in walkDirRec(dir):
          if f.extractFilename == name: return f
  raise newException(IOError, "nimshot preview: no font for face " & $face & " (set NIMSHOT_FONT_" & envName & ")")

var fonts: Table[uint8, Font]
proc font(face: uint8): Font =
  if face notin fonts:
    let f = Font(data: readFile(fontFile(face)))
    let p = cast[ptr uint8](f.data[0].addr)
    if stbtt_InitFont(f.info.addr, p, stbtt_GetFontOffsetForIndex(p, 0)) == 0:
      raise newException(IOError, "nimshot preview: cannot read font " & fontFile(face))
    fonts[face] = f
  fonts[face]

proc lineHeight(size: float): float = size * 1.2307693   ## Bloodshot's line box (16/13 of the size)

proc advance(f: Font; text: string; px: float): float =
  ## Width of `text` at `px` pixels per em.
  let s = stbtt_ScaleForMappingEmToPixels(f.info.addr, px.cfloat)
  var prev = -1
  for r in text.runes:
    var adv, lsb: cint
    stbtt_GetCodepointHMetrics(f.info.addr, r.cint, adv.addr, lsb.addr)
    if prev >= 0: result += stbtt_GetCodepointKernAdvance(f.info.addr, prev.cint, r.cint).float * s
    result += adv.float * s
    prev = r.int

proc render(f: Font; text: string; size, scale: float): Mask =
  ## Draw a label at canvas scale. The line box's top-left is (0, 0); the baseline sits so the
  ## glyphs are centred in the box, as Bloodshot does.
  let px = size * scale
  let s = stbtt_ScaleForMappingEmToPixels(f.info.addr, px.cfloat)
  var asc, desc, gap: cint
  stbtt_GetFontVMetrics(f.info.addr, asc.addr, desc.addr, gap.addr)
  let baseline = (lineHeight(size) * scale - (asc - desc).float * s) / 2 + asc.float * s
  result.w = int(ceil(f.advance(text, px))) + 4
  result.h = int(ceil(lineHeight(size) * scale)) + 4
  result.ox = -2; result.oy = -2
  result.px = newSeq[uint8](result.w * result.h)
  var x = 0.0
  var prev = -1
  for r in text.runes:
    if prev >= 0: x += stbtt_GetCodepointKernAdvance(f.info.addr, prev.cint, r.cint).float * s
    var x0, y0, x1, y1: cint
    let shift = x - floor(x)
    stbtt_GetCodepointBitmapBoxSubpixel(f.info.addr, r.cint, s, s, shift.cfloat, 0, x0.addr, y0.addr, x1.addr, y1.addr)
    let gw = x1 - x0
    let gh = y1 - y0
    if gw > 0 and gh > 0:
      var g = newSeq[uint8](gw * gh)
      stbtt_MakeCodepointBitmapSubpixel(f.info.addr, g[0].addr, gw, gh, gw, s, s, shift.cfloat, 0, r.cint)
      for gy in 0 ..< gh.int:
        for gx in 0 ..< gw.int:
          let dx = int(floor(x)) + x0 + gx + 2
          let dy = int(round(baseline)) + y0 + gy + 2
          if dx in 0 ..< result.w and dy in 0 ..< result.h:
            let k = dy * result.w + dx
            result.px[k] = max(result.px[k], g[gy * gw + gx])
    var adv, lsb: cint
    stbtt_GetCodepointHMetrics(f.info.addr, r.cint, adv.addr, lsb.addr)
    x += adv.float * s
    prev = r.int

# ------------------------------------------------------------------ drawing
proc blend(c: var Canvas; x, y: int; r, g, b, a: float32) {.inline.} =
  let k = 3 * (y * c.w + x)
  c.rgb[k] += (r - c.rgb[k]) * a
  c.rgb[k + 1] += (g - c.rgb[k + 1]) * a
  c.rgb[k + 2] += (b - c.rgb[k + 2]) * a

proc unpack(rgb: uint32): (float32, float32, float32) =
  (((rgb shr 16) and 255).float32 / 255, ((rgb shr 8) and 255).float32 / 255, (rgb and 255).float32 / 255)

proc fillPanel(c: var Canvas; cmd: Cmd) =
  ## An anti-aliased rounded rectangle: coverage from the signed distance to its edge.
  let s = c.scale
  let (x, y, w, h) = (cmd.x * s, cmd.y * s, cmd.w * s, cmd.h * s)
  let rad = min(cmd.r * s, min(w, h) / 2)
  let (cr, cg, cb) = unpack(cmd.rgb)
  let (cx, cy, hx, hy) = (x + w / 2, y + h / 2, w / 2, h / 2)
  for py in max(0, int(floor(y))) .. min(c.h - 1, int(ceil(y + h))):
    for px in max(0, int(floor(x))) .. min(c.w - 1, int(ceil(x + w))):
      let qx = abs(px.float32 + 0.5 - cx) - (hx - rad)
      let qy = abs(py.float32 + 0.5 - cy) - (hy - rad)
      let d = sqrt(max(qx, 0) ^ 2 + max(qy, 0) ^ 2) + min(max(qx, qy), 0) - rad
      let cov = clamp(0.5 - d, 0, 1)
      if cov > 0: c.blend(px, py, cr, cg, cb, cov * cmd.a)

proc fillText(c: var Canvas; cmd: Cmd; m: Mask) =
  let (cr, cg, cb) = unpack(cmd.rgb)
  let x0 = int(round(cmd.x * c.scale)) + m.ox
  let y0 = int(round(cmd.y * c.scale)) + m.oy
  for my in 0 ..< m.h:
    let py = y0 + my
    if py notin 0 ..< c.h: continue
    for mx in 0 ..< m.w:
      let px = x0 + mx
      let v = m.px[my * m.w + mx]
      if v > 0 and px in 0 ..< c.w: c.blend(px, py, cr, cg, cb, v.float32 / 255 * cmd.a)

# ------------------------------------------------------------------ sound
proc synth(path: string; seconds: float; rate = 48000) =
  ## The cues as a 16-bit stereo WAV: a chime is a bell-ish sine pair, a riser a swelling
  ## noise, a tick a short blip. Close in spirit to Bloodshot's sfx track, not the same.
  let n = int(seconds * rate.float) + 1
  var l = newSeq[float](n)
  var r = newSeq[float](n)
  proc put(i: int; v, pan: float) =
    if i in 0 ..< n:
      let p = clamp(pan, -1, 1)
      l[i] += v * sqrt((1 - p) / 2) * sqrt(2.0)
      r[i] += v * sqrt((1 + p) / 2) * sqrt(2.0)
  var seed = 12345'u32
  proc noise(): float =
    seed = seed * 1664525 + 1013904223
    (seed shr 8).float / 8388608.0 - 1.0
  for c in soundCues():
    let at = int(c.at * rate.float)
    case CueKind(int(c.kind))
    of cuChime:
      let len = int(c.durMs / 1000 * rate.float)
      for k in 0 ..< len:
        let tt = k / rate
        let env = exp(-5.0 * (k / len)) * min(1.0, k / 96)
        put(at + k, c.gain * env * (sin(2 * PI * c.freq * tt) + 0.3 * sin(4 * PI * c.freq * tt)), c.pan)
    of cuRiser:
      let len = int(c.durMs / 1000 * rate.float)
      let g = pow(10.0, c.gain / 20)
      var lp = 0.0
      for k in 0 ..< len:
        let u = k / len
        lp += (noise() - lp) * (0.02 + 0.3 * u)
        put(at - len + k, g * 3 * u * u * lp, 0)
    of cuTick:
      let len = rate div 25
      let g = pow(10.0, c.gain / 20)
      for k in 0 ..< len:
        put(at + k, g * exp(-9.0 * (k / len)) * sin(2 * PI * c.freq * (k / rate)), c.pan)
  var s = newFileStream(path, fmWrite)
  defer: s.close()
  let bytes = n * 4
  s.write "RIFF"; s.write uint32(36 + bytes); s.write "WAVEfmt "
  s.write uint32(16); s.write uint16(1); s.write uint16(2); s.write uint32(rate)
  s.write uint32(rate * 4); s.write uint16(4); s.write uint16(16); s.write "data"; s.write uint32(bytes)
  for i in 0 ..< n:
    s.write int16(clamp(l[i], -1, 1) * 32000)
    s.write int16(clamp(r[i], -1, 1) * 32000)

# ------------------------------------------------------------------ the player
type PreviewOptions* = object
  output* = "preview.mp4"   ## .mp4 for the film; .png (or .jpg) for one still at `at`
  fps* = 30
  scale* = 1.0              ## 1 is 960 x 540, 2 is 1080p
  at* = 0.0                 ## for a still: the instant, in seconds
  sheet* = ""               ## also write a contact sheet (one frame a second) here
  quiet* = false

proc measureLabels() =
  ## Same job as Bloodshot's `exact_advance` before frame 0: every label gets its real width.
  for i in 0 ..< labelCount():
    let (text, size, face) = labelInfo(i)
    setLabelWidth(i, font(face.uint8).advance(text, size))

proc paint(c: var Canvas; t: Time; masks: seq[Mask]) =
  for v in c.rgb.mitems: v = 0
  for cmd in frame(t):
    if CmdKind(cmd.kind) == ckPanel: c.fillPanel(cmd)
    else: c.fillText(cmd, masks[cmd.label])

proc bytes(c: Canvas): string =
  result = newString(c.rgb.len)
  for i, v in c.rgb: result[i] = char(int(clamp(v, 0, 1) * 255 + 0.5))

proc preview*(o: PreviewOptions) =
  ## Play the registered film into `o.output` with ffmpeg.
  measureLabels()
  var masks: seq[Mask]
  for i in 0 ..< labelCount():
    let (text, size, face) = labelInfo(i)
    masks.add font(face.uint8).render(text, size, o.scale)
  var c = Canvas(w: int(StageW * o.scale), h: int(StageH * o.scale), scale: o.scale)
  c.rgb = newSeq[float32](3 * c.w * c.h)
  let size = $c.w & "x" & $c.h
  let still = o.output.toLowerAscii.endsWith(".png") or o.output.toLowerAscii.endsWith(".jpg")
  let wav = getTempDir() / "nimshot-preview-" & $getCurrentProcessId() & ".wav"
  var args = @["-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", size,
               "-r", $o.fps, "-i", "-"]
  if still:
    args.add ["-frames:v", "1", o.output]
  else:
    synth(wav, duration())
    args.add ["-i", wav, "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", "-preset", "fast",
              "-c:a", "aac", "-b:a", "160k", "-shortest", "-movflags", "+faststart", o.output]
  let ff = startProcess("ffmpeg", args = args, options = {poUsePath, poStdErrToStdOut})
  let pipe = ff.inputStream
  let frames = if still: 1 else: int(ceil(duration() * o.fps.float))
  for f in 0 ..< frames:
    let t = if still: o.at else: f / o.fps
    c.paint(t, masks)
    pipe.write c.bytes
    if not o.quiet and not still and f mod o.fps == 0:
      stderr.write "\rpreview: ", f div o.fps, " s of ", int(duration()), " s"
  pipe.close()
  let code = ff.waitForExit()
  ff.close()
  removeFile(wav)
  if code != 0: raise newException(OSError, "nimshot preview: ffmpeg failed (" & $code & ")")
  if not o.quiet: stderr.writeLine "\rpreview: wrote ", o.output, " (", size, ", ", frames, " frames)"
  if o.sheet.len > 0 and not still:
    let cols = 4
    let rows = max(1, int(ceil(duration() / cols.float)))
    let r = execCmd("ffmpeg -y -loglevel error -i " & quoteShell(o.output) &
                    " -vf fps=1,scale=480:-1,tile=" & $cols & "x" & $rows & " -frames:v 1 " & quoteShell(o.sheet))
    if r == 0 and not o.quiet: stderr.writeLine "preview: wrote ", o.sheet

proc previewFromArgs*(args: seq[string]) =
  ## `--out FILE --fps N --scale S --at SECONDS --sheet FILE`, as passed by the nimshot CLI.
  var o = PreviewOptions()
  var i = 0
  while i < args.len:
    let v = if i + 1 < args.len: args[i + 1] else: ""
    case args[i]
    of "--out": o.output = v
    of "--fps": o.fps = parseInt(v)
    of "--scale": o.scale = parseFloat(v)
    of "--at": o.at = parseFloat(v)
    of "--sheet": o.sheet = v
    of "--quiet": (o.quiet = true; dec i)
    else: discard
    inc i, 2
  preview(o)
