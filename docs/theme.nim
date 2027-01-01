## The look of the pages, in one place: fonts, colours, every CSS rule.
##
## The look is called **Tessere** (the tiles of a mosaic, in Italian). A mosaic is an array you
## can walk on: every tile holds one value, and the picture is all of them. Pietro chose it on
## 24 December 2026 among four (decision 0010; the post *The look, iterated* shows them). Two
## modes: *light* (the default: a page without JavaScript is light), a marble floor by day, and
## *dark*, the same floor by candlelight. The header switches them and the browser remembers;
## the first visit follows the system.
##
## Six values per mode, and every other colour is mixed from them in the browser, as in
## tabelline's pages, so tabelline's tables (`optCssTheme()`) and Bubble Star read them as
## they are:
##
## - paper is marble, ink is basalt;
## - primary is porphyry purple, the colour of the reference: what is about the Array API
##   standard and NumPy, and what is being built now (it glows);
## - secondary is blue glass, the library's colour: what is about Nim and Nimony, links and places;
## - warning is gold leaf (never text), success is malachite: how a step went.
##
## Shape says the kind of thing: three tiles in a row are a place (a section heading); a row of
## tiles is a rule (the edge of the masthead and the footer); a sheet with square corners is
## something set apart (notes, cards, code); a small tile is a step, glowing purple while it is
## built and malachite once it is done. No other module writes CSS or names a colour: pages use
## `blocks.nim`.

import std/[os, strformat, strutils, json, tables, hashes]
from narry/draw import drawCss
when defined(singleFile): import std/base64

const
  lookName* = "Tessere"
  singleFile* = defined(singleFile)
    ## `-d:singleFile`: every page is one file, its style, fonts and scripts inlined
  assetsDir* = currentSourcePath().parentDir / "assets"
    ## `docs/assets/`: the files the pages share (deployed with them)
  fontDir = assetsDir / "fonts"

const
  latin = "U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+0304,U+0308," &
    "U+0329,U+2000-206F,U+20AC,U+2122,U+2191,U+2193,U+2212,U+2215,U+FEFF,U+FFFD"
    ## the Latin subset
  latinExt = "U+0100-02BA,U+02BD-02C5,U+02C7-02CC,U+02CE-02D7,U+02DD-02FF,U+0304,U+0308," &
    "U+0329,U+1D00-1DBF,U+1E00-1E9F,U+1EF2-1EFF,U+2020,U+20A0-20AB,U+20AD-20C4,U+2113," &
    "U+2C60-2C7F,U+A720-A7FF"
    ## Latin Extended

func face(family, file, weight, style: string, range = ""): string =
  when singleFile:
    let src = "data:font/woff2;base64," & encode(staticRead(fontDir / file))
  else:
    discard fontDir   # the font file, beside site.css
    let src = "fonts/" & file
  result = &"@font-face{{font-family:'{family}';src:url({src}) format('woff2');" &
    &"font-weight:{weight};font-style:{style};font-display:swap"
  if range.len > 0: result.add ";unicode-range:" & range
  result.add "}\n"

const fonts =
  # headings: a grotesque whose figures are its most recognisable part
  face("Space Grotesk", "space-grotesk-latin-wght-normal.woff2", "300 700", "normal", latin) &
  face("Space Grotesk", "space-grotesk-latin-ext-wght-normal.woff2", "300 700", "normal", latinExt) &
  # text: drawn so that similar letters cannot be mistaken, for long reading on a phone
  face("Atkinson Hyperlegible Next", "atkinson-hyperlegible-next-latin-wght-normal.woff2", "200 800", "normal", latin) &
  face("Atkinson Hyperlegible Next", "atkinson-hyperlegible-next-latin-ext-wght-normal.woff2", "200 800", "normal", latinExt) &
  face("Atkinson Hyperlegible Next", "atkinson-hyperlegible-next-latin-wght-italic.woff2", "200 800", "italic", latin) &
  face("Atkinson Hyperlegible Next", "atkinson-hyperlegible-next-latin-ext-wght-italic.woff2", "200 800", "italic", latinExt) &
  # code: the same hand, at one width
  face("Atkinson Hyperlegible Mono", "atkinson-hyperlegible-mono-latin-wght-normal.woff2", "200 800", "normal", latin) &
  face("Atkinson Hyperlegible Mono", "atkinson-hyperlegible-mono-latin-ext-wght-normal.woff2", "200 800", "normal", latinExt)

const postFaces* = [
  ## The typefaces of the looks that were not chosen (Latin only): family, file, weights, style.
  ## Only the post *The look, iterated* uses them, to keep showing the four looks it compared;
  ## its page declares them itself (blocks.nim), so no other page knows them.
  ("Bricolage Grotesque", "bricolage-grotesque-latin-wght-normal.woff2", "200 800", "normal"),
  ("Source Serif 4", "source-serif-4-latin-wght-normal.woff2", "200 900", "normal"),
  ("Source Serif 4", "source-serif-4-latin-wght-italic.woff2", "200 900", "italic"),
  ("JetBrains Mono", "jetbrains-mono-latin-wght-normal.woff2", "100 800", "normal"),
  ("Fraunces", "fraunces-latin-wght-normal.woff2", "100 900", "normal"),
  ("Literata", "literata-latin-wght-normal.woff2", "200 900", "normal"),
  ("Literata", "literata-latin-wght-italic.woff2", "200 900", "italic"),
  ("Commit Mono", "commit-mono-latin-400-normal.woff2", "400", "normal"),
  ("Commit Mono", "commit-mono-latin-700-normal.woff2", "700", "normal"),
  ("IBM Plex Sans", "ibm-plex-sans-latin-wght-normal.woff2", "100 700", "normal"),
  ("IBM Plex Serif", "ibm-plex-serif-latin-400-normal.woff2", "400", "normal"),
  ("IBM Plex Serif", "ibm-plex-serif-latin-400-italic.woff2", "400", "italic"),
  ("IBM Plex Serif", "ibm-plex-serif-latin-600-normal.woff2", "600", "normal"),
  ("IBM Plex Mono", "ibm-plex-mono-latin-400-normal.woff2", "400", "normal"),
  ("IBM Plex Mono", "ibm-plex-mono-latin-600-normal.woff2", "600", "normal")]

# ------------------------------------------------------------------------------------ the palette

type Look* = object
  ## The six values a mode gives, and `lift`, what the paper is mixed with for a raised sheet.
  paper*, ink*, primary*, secondary*, warning*, success*, lift*: string

const
  light* = Look(paper: "#F3F2EE",      # marble
                 ink: "#1F2024",        # basalt
                 primary: "#8E3A93",    # porphyry purple
                 secondary: "#0E6E9E",  # blue glass
                 warning: "#D9A91E",    # gold leaf
                 success: "#2F8A57",    # malachite
                 lift: "#FFFFFF")
  dark* = Look(paper: "#15161A",       # the same floor by candlelight
                ink: "#ECEAE4",
                primary: "#D68BE0",     # porphyry in the candlelight
                secondary: "#6FC3EC",   # blue glass, lit
                warning: "#EBC44E", success: "#7FCF9B", lift: "#30323A")

  neutralSteps* = [0, 4, 8, 14, 25, 40, 55, 65, 80, 100]  ## ink in paper, % per step `--neutral-0`..`--neutral-9`
  softShare* = 20   ## % of a colour in paper, for `--x-soft`
  textShare* = 55   ## % of a colour in ink, for `--x-text`

func derivedCss*(): string =
  ## The colours mixed from the six values. A custom property is computed where it is declared,
  ## so an element that sets the six values for itself (`.specimen`, in the post about the look)
  ## declares these again.
  for i, s in neutralSteps:
    result.add &"--neutral-{i}: color-mix(in oklab, var(--ink) {s}%, var(--paper));\n"
  result.add "--shade: var(--neutral-1); --line: var(--neutral-3); --muted: var(--neutral-7);\n"
  result.add "--surface: color-mix(in oklab, var(--lift) 60%, var(--paper));\n"
  for role in ["primary", "secondary", "warning", "success"]:
    result.add &"--{role}-soft: color-mix(in oklab, var(--{role}) {softShare}%, var(--paper));\n"
    if role != "warning":
      result.add &"--{role}-text: color-mix(in oklab, var(--{role}) {textShare}%, var(--ink));\n"

func tokensCss(): string =
  result = derivedCss()
  result.add "--font: 'Atkinson Hyperlegible Next', system-ui, -apple-system, 'Segoe UI', sans-serif;\n"
  result.add "--display: 'Space Grotesk', system-ui, -apple-system, 'Segoe UI', sans-serif;\n"
  result.add "--mono: 'Atkinson Hyperlegible Mono', ui-monospace, 'SF Mono', Menlo, Consolas, monospace;\n"
  # the two ends of a photograph: light stays light when the page is dark (post Healing a picture)
  result.add &"--photo-dark: {light.ink}; --photo-light: {light.lift};\n"
  result.add "--sheet: 2px;\n"   # the radius of a sheet: square corners, like a tile
  result.add "--dot: 18%;\n"     # the radius of a dot (a step, the kind of a note): a small tile
  result.add "--paper-image: none;\n"   # what is drawn on the paper, under everything: nothing


func lookCss*(l: Look): string =
  &"--paper: {l.paper}; --ink: {l.ink}; --primary: {l.primary}; --secondary: {l.secondary}; " &
    &"--warning: {l.warning}; --success: {l.success}; --lift: {l.lift};"

const tokens =
  "html {\n" & lookCss(light) & "\n" & tokensCss() & "--code-share: 60%; --glow: 0; color-scheme: light; }\n" &
  "html[data-look=\"dark\"] {\n" & lookCss(dark) & "\n--code-share: 85%; --glow: 1; color-scheme: dark; }\n"

# --------------------------------------------------------------------------------------- the marks

func svgUrl*(svg: string): string =
  ## An SVG as a CSS `url(...)`, for a mask: its colour is the background it masks.
  "url(\"data:image/svg+xml," &
    svg.multiReplace(("<", "%3C"), (">", "%3E"), ("#", "%23"), ("\"", "'")) & "\")"

const
  beadsMark = svgUrl("""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 12"><rect x=".5" y="3" width="6.6" height="6.6" rx=".8"/><rect x="8.7" y="1.8" width="6.6" height="6.6" rx=".8"/><rect x="16.9" y="3" width="6.6" height="6.6" rx=".8"/></svg>""")
    ## three tiles in a row, the middle one laid a little higher: a place
  rodLine = svgUrl("""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 8"><rect x="1" y="1.5" width="5" height="5" rx=".6"/><rect x="9" y="1.5" width="5" height="5" rx=".6"/><rect x="17" y="1.5" width="5" height="5" rx=".6"/><rect x="25" y="1.5" width="5" height="5" rx=".6"/></svg>""")
    ## a row of tiles, repeated: under the masthead, above the footer, as a rule

  linkMark = svgUrl("""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M10 13.5a5 5 0 0 0 7.1.4l3-3a5 5 0 0 0-7.1-7.1L11.6 5.2"/><path d="M14 10.5a5 5 0 0 0-7.1-.4l-3 3a5 5 0 0 0 7.1 7.1l1.4-1.4"/></svg>""")
    ## two links of a chain: the address of a section, to copy

  contentsMark = svgUrl("""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><rect x="3" y="4.5" width="3.4" height="3.4" rx=".6"/><rect x="3" y="10.3" width="3.4" height="3.4" rx=".6"/><rect x="3" y="16.1" width="3.4" height="3.4" rx=".6"/><rect x="9" y="5.1" width="12" height="2.2" rx=".6"/><rect x="9" y="10.9" width="12" height="2.2" rx=".6"/><rect x="9" y="16.7" width="12" height="2.2" rx=".6"/></svg>""")
  reviewMark = svgUrl("""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 -1.5 24 24" fill="none" stroke="#000" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 3h16a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1h-9l-5 4v-4H4a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1z"/><path d="M12 6.4v7.2M8.9 8.2l6.2 3.6M15.1 8.2l-6.2 3.6"/></svg>""")
    ## a speech bubble with an asterisk: anything you want to say about the page
  moonMark = svgUrl("""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M20.4 14.6A8.8 8.8 0 0 1 9.4 3.6a8.8 8.8 0 1 0 11 11z"/></svg>""")
  sunMark = svgUrl("""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" stroke="#000" stroke-width="2.1" stroke-linecap="round"><circle cx="12" cy="12" r="4.2"/><path d="M12 2.6v2M12 19.4v2M2.6 12h2M19.4 12h2M5.4 5.4l1.4 1.4M17.2 17.2l1.4 1.4M5.4 18.6l1.4-1.4M17.2 6.8l1.4-1.4"/></svg>""")
  githubMark = svgUrl("""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16"><path d="M8 0c4.42 0 8 3.58 8 8a8.013 8.013 0 0 1-5.45 7.59c-.4.08-.55-.17-.55-.38 0-.27.01-1.13.01-2.2 0-.75-.25-1.23-.54-1.48 1.78-.2 3.65-.88 3.65-3.95 0-.88-.31-1.59-.82-2.15.08-.2.36-1.02-.08-2.12 0 0-.67-.22-2.2.82-.64-.18-1.32-.27-2-.27-.68 0-1.36.09-2 .27-1.53-1.03-2.2-.82-2.2-.82-.44 1.1-.16 1.92-.08 2.12-.51.56-.82 1.28-.82 2.15 0 3.06 1.86 3.75 3.64 3.95-.23.2-.44.55-.51 1.07-.46.21-1.61.55-2.33-.66-.15-.24-.6-.83-1.23-.82-.67.01-.27.38.01.53.34.19.73.9.82 1.13.16.45.68 1.31 2.69.94 0 .67.01 1.3.01 1.49 0 .21-.15.45-.55.38A7.995 7.995 0 0 1 0 8c0-4.42 3.58-8 8-8Z"/></svg>""")
    ## the icons of the header; the last is GitHub's own mark, from its icons (Octicons, MIT), for the link that leads there

const marks = &"""html {{ --beads-mark: {beadsMark}; --rod-line: {rodLine}; --link-mark: {linkMark};
  --contents-mark: {contentsMark}; --bubble-mark: {reviewMark}; --moon-mark: {moonMark}; --sun-mark: {sunMark}; --github-mark: {githubMark}; }}
"""

# ------------------------------------------------------------------------------------- the rules

const rules = """
*, *::before, *::after { box-sizing: border-box; }
html { -webkit-text-size-adjust: 100%; text-size-adjust: 100%; scroll-behavior: smooth; scroll-padding-top: 5rem; }   /* what a link leads to stops under the header */
html { background: var(--paper-image), var(--paper); }
body { margin: 0 auto; max-width: 44rem; padding: 0 1.1rem 3rem; color: var(--ink);
  font: 400 18px/1.62 var(--font); overflow-wrap: break-word; font-optical-sizing: auto; }
[hidden] { display: none !important; }
a { color: var(--secondary-text); text-decoration-color: color-mix(in oklab, var(--secondary) 55%, transparent);
  text-decoration-thickness: 1.5px; text-underline-offset: 3px; }
a:hover { color: var(--ink); text-decoration-color: var(--secondary); }
::selection { background: var(--secondary-soft); }
img, svg { max-width: 100%; height: auto; }
hr { border: 0; height: 8px; margin: 2.2rem 0; background: var(--line);
  -webkit-mask: var(--rod-line) 0 50% / 32px 8px repeat-x; mask: var(--rod-line) 0 50% / 32px 8px repeat-x; }
strong { font-weight: 650; }

/* the header, one line on a phone too: the wordmark (the way home), the part of the site, and an icon each for
   the contents, Bubble Star, the light or dark mode and GitHub. It stays in sight */
body > header { position: sticky; top: 0; z-index: 45; padding: .3rem 0 0; background: var(--paper);
  box-shadow: 0 0 0 100vmax var(--paper); clip-path: inset(0 -100vmax); }   /* its paper goes from edge to edge */
.masthead { position: relative; display: flex; align-items: center; gap: .7rem; padding-bottom: .55rem; font: 500 .95rem var(--display); }
.masthead .grow { flex: 1 1 0; }
.masthead a, .masthead .section { color: var(--muted); text-decoration: none; white-space: nowrap; }
.masthead .section { min-width: 0; overflow: hidden; text-overflow: ellipsis; }   /* on a very narrow screen the section gives way */
.masthead a { flex: none; min-height: 44px; display: inline-flex; align-items: center; }
.masthead a:hover { color: var(--ink); }
.masthead .tool { flex: none; display: inline-flex; align-items: center; justify-content: center; width: 44px; height: 44px; margin: 0; padding: 0;
  color: var(--muted); background: transparent; border: 0; cursor: pointer; -webkit-tap-highlight-color: transparent; }
.masthead .tool ~ .tool { margin-left: -.7rem; }
.masthead .repo { margin-right: -.65rem; }   /* the icon, not the room around it, ends where the text does */
.tool::before { content: ""; width: 1.3rem; height: 1.3rem; background: currentColor; -webkit-mask: var(--icon) center / contain no-repeat; mask: var(--icon) center / contain no-repeat; }
@media (hover: hover) { .tool:hover { color: var(--ink); } }   /* a phone keeps the hover of the last thing pressed */
.tool.contents { --icon: var(--contents-mark); }
.tool.review { --icon: var(--bubble-mark); }
.tool.look { --icon: var(--moon-mark); }
html[data-look="dark"] .tool.look { --icon: var(--sun-mark); }
.tool.repo { --icon: var(--github-mark); }
/* Bubble Star (its own repository): its colours from the tokens. The bubble in the header is the one its script draws, grey as its neighbours, and purple while a review is open */
:root { --bubble-star-paper: var(--paper); --bubble-star-ink: var(--ink); --bubble-star-accent: var(--secondary); --bubble-star-tap: var(--primary);
  --bubble-star-warning: var(--warning); --bubble-star-font: var(--font); --bubble-star-open: var(--primary); --bubble-star-open-star: var(--paper); }
[data-bubble-star]::before { display: none; }
[data-bubble-star] svg { width: 1.3rem; height: 1.3rem; }
.bs-line { margin: .8rem 0 1.4rem; color: var(--muted); }
.masthead::after { content: ""; position: absolute; left: 0; right: 0; bottom: 0; height: 8px; background: var(--ink);
  -webkit-mask: var(--rod-line) 0 50% / 32px 8px repeat-x; mask: var(--rod-line) 0 50% / 32px 8px repeat-x; }
.wordmark, .masthead a.wordmark { display: inline-flex; align-items: center; gap: .45rem; font-weight: 750; font-size: 1.3rem;
  letter-spacing: -.02em; color: var(--ink); text-decoration: none; }
.wordmark svg { width: 1.6rem; height: 1.6rem; flex: none; }
.wordmark .bead { fill: var(--secondary); }
.wordmark .bead.one { fill: var(--primary); }
.wordmark .frame { fill: none; stroke: var(--ink); stroke-width: 2; }
.masthead .cadence { color: var(--muted); font-size: .74rem; margin-left: auto; text-transform: uppercase; letter-spacing: .08em; }

/* the icons of the bar, each with what it does, on the page of the look */
.bar-icons { list-style: none; padding: 0; margin: 1rem 0; }
.bar-icons li { display: flex; align-items: center; gap: .8rem; padding: .45rem 0; border-bottom: 1px solid var(--line); }
.bar-icons .tool { flex: none; display: inline-flex; }

/* the title of a page */
.kicker { margin: 2.1rem 0 .3rem; font: 600 .8rem var(--display); letter-spacing: .09em; text-transform: uppercase; color: var(--muted); }
/* the kind of a post or of a step (kindTag, nbPostCard in blocks.nim): its word on a tag, with
   a small tile in the colour of the kind; the same colour edges the card of a post. The word is
   always there, so the colour is never the only sign. */
.kind, .kind-tile, .note.post, .mosaic i, .phase-kinds i, .posts i { --kind: var(--neutral-6); }
.kind.build, .kind-tile.build, .mosaic i.build, .phase-kinds i.build, .posts i.build, .note.post.build { --kind: var(--primary); }          /* the library grows: the colour of what is built */
.kind.research, .kind-tile.research, .mosaic i.research, .phase-kinds i.research, .posts i.research, .note.post.research { --kind: var(--secondary); }  /* what exists, and what it teaches */
.kind.side, .kind-tile.side, .mosaic i.side, .phase-kinds i.side, .posts i.side, .note.post.side { --kind: var(--warning); }            /* a side quest */
.kind.release, .kind-tile.release, .mosaic i.release, .phase-kinds i.release, .posts i.release, .note.post.release { --kind: var(--ink); }          /* a version: the only tag that is full */
.kind.performance, .kind-tile.performance, .mosaic i.performance, .phase-kinds i.performance, .posts i.performance, .note.post.performance { --kind: color-mix(in oklab, var(--primary) 45%, var(--warning)); }  /* how fast, and why: between the purple and the gold */
.kind.tooling, .kind-tile.tooling, .mosaic i.tooling, .phase-kinds i.tooling, .posts i.tooling, .note.post.tooling { --kind: var(--success); }      /* what the work stands on; plan stays grey until there is a plan post */
.kind { display: inline-flex; align-items: center; gap: .4em; padding: .1rem .5rem; white-space: nowrap; vertical-align: .05em;
  font: 600 .72rem/1.5 var(--display); letter-spacing: .07em; text-transform: uppercase; color: var(--ink);
  background: color-mix(in oklab, var(--kind) 16%, var(--paper)); border-radius: var(--sheet); }
.kind.release { background: var(--ink); color: var(--paper); }
.kind.release::before { background: var(--warning); }
.kind::before { content: ""; width: .6em; height: .6em; flex: none; background: var(--kind); border-radius: var(--dot); }
.note.post { border-left: 4px solid var(--kind); }
.note.post .head::before { content: none; }   /* the tag's tile says the kind: no second dot */
.note.post .num { display: flex; flex-wrap: wrap; align-items: center; gap: .35rem .6rem; margin-bottom: .3rem; }
.kinds { display: flex; flex-wrap: wrap; gap: .5rem; margin: 1rem 0 1.4rem; padding: 0; list-style: none; }
.kinds li { margin: 0; font-size: .9rem; color: var(--neutral-8); }
.kind.ref { letter-spacing: .02em; text-transform: none; font-size: .8rem; }   /* the number of a post, as it is typed: side.16 */
/* the timeline of the devlog (nbPostDays): a row per day, a tile per post */
.days { margin: 1.2rem 0 1.6rem; padding: 0; list-style: none; }
.days li { display: flex; gap: .4rem 1rem; margin: 0; padding: .7rem 0; border-top: 1px solid var(--line); }
.days .day { flex: 0 0 6.2rem; font: 600 .82rem/1.9 var(--display); color: var(--muted); }
.days .day b { display: block; font-size: 1.3rem; line-height: 1.1; color: var(--ink); }
.days .tiles { display: flex; flex-wrap: wrap; align-content: flex-start; gap: .3rem; }
.days .quiet { color: var(--muted); font-size: .86rem; font-style: italic; }
.kind-tile { display: grid; place-items: center; box-sizing: border-box; min-width: 2rem; height: 2rem; padding: 0 .2rem; border-radius: var(--dot);
  font: 600 .74rem/1 var(--display); color: var(--ink); text-decoration: none; border-bottom: 5px solid var(--kind);
  background: color-mix(in oklab, var(--kind) 26%, var(--paper)); }
.kind-tile:hover, .kind-tile:focus-visible { outline: 2px solid var(--secondary); outline-offset: 1px; }
h1 { font: 760 2.35rem/1.08 var(--display); letter-spacing: -.03em; margin: 1.7rem 0 .7rem; text-wrap: balance; }
.kicker + h1 { margin-top: .25rem; }
.lede { font-size: 1.16rem; line-height: 1.5; color: var(--neutral-8); font-style: italic; }
.lede p { margin: 0 0 .6rem; }

/* headings: three tiles are a place */
h2 { font: 720 1.5rem/1.2 var(--display); letter-spacing: -.02em; margin: 2.7rem 0 .7rem; padding-top: .4rem; text-wrap: balance; }
h2::before { content: ""; display: inline-block; width: 1.05em; height: .55em; margin-right: .45rem; vertical-align: .08em;
  background: var(--secondary); -webkit-mask: var(--beads-mark) center / contain no-repeat; mask: var(--beads-mark) center / contain no-repeat; }
h3 { font: 650 1.16rem/1.3 var(--display); letter-spacing: -.01em; margin: 1.9rem 0 .5rem; }
h4 { font: 650 1rem/1.3 var(--display); margin: 1.4rem 0 .4rem; }
a.here { display: inline-block; padding: .3rem .55rem; margin: -.3rem 0; text-decoration: none; color: var(--muted); font-weight: 400; }   /* room for a finger */
a.here { margin-left: .1rem; white-space: nowrap; }
a.here::before { content: ""; display: inline-block; width: 1.05rem; height: 1.05rem; vertical-align: -.1rem; background: currentColor;
  -webkit-mask: var(--link-mark) center / contain no-repeat; mask: var(--link-mark) center / contain no-repeat; }
a.here:hover, a.here[data-said] { color: var(--secondary); }
h2:has(> a.here), h3:has(> a.here) { position: relative; }
a.here[data-said]::after { content: attr(data-said); position: absolute; right: 0; bottom: 100%; font: 600 .85rem/1.2 var(--display); letter-spacing: 0; }   /* in the space above the title: nothing moves */
p { margin: 0 0 1rem; }
ul, ol { padding-left: 1.4rem; margin: 0 0 1rem; }
li { margin: .25rem 0; }
li::marker { color: var(--secondary); }
blockquote { margin: 1.2rem 0; padding: .2rem 1rem; border-left: 3px solid var(--secondary); color: var(--neutral-8); font-style: italic; }
blockquote p { margin: .6rem 0; }

/* code: small, in its own rounded box, scrolling sideways inside it */
code, pre { font-variant-ligatures: none; }   /* `->` and `=>` as they are typed */
code { font-family: var(--mono); font-size: .8em; background: var(--shade); padding: .1em .32em; border-radius: 5px; }
pre { margin: 1rem 0; overflow-x: auto; max-width: 100%; background: var(--shade); border-radius: var(--sheet); }
body pre > code { display: block; overflow-x: auto; padding: .8rem .95rem; background: transparent; border-radius: 0;
  font: 400 13px/1.55 var(--mono); white-space: pre; tab-size: 2; }
body pre.nb-output { padding: .65rem .95rem; font: 400 12.5px/1.5 var(--mono); white-space: pre; background: var(--surface);
  border: 1px solid var(--line); }
/* code and what it prints under it, or a drawing and its code under it (nbFigure), are one sheet: no gap, one line between them, one border around */
pre:has(+ pre.nb-output) { margin-bottom: 0; border: 1px solid var(--line); border-bottom: 0; border-radius: var(--sheet) var(--sheet) 0 0; }
body pre + pre.nb-output { margin-top: 0; border-radius: 0 0 var(--sheet) var(--sheet); }
figure.diagram:has(+ pre.drawn) { margin-bottom: 0; border-radius: var(--sheet) var(--sheet) 0 0; }
pre.drawn { margin-top: 0; border: 1px solid var(--line); border-top: 0; border-radius: 0 0 var(--sheet) var(--sheet); }
/* the same when both are typed in Markdown: a fence of code, then a fence of `text` with what it prints */
pre:has(> code:not(.text)):has(+ pre > code.text) { margin-bottom: 0; border: 1px solid var(--line); border-bottom: 0; border-radius: var(--sheet) var(--sheet) 0 0; }
pre:has(> code:not(.text)) + pre:has(> code.text) { margin-top: 0; border: 1px solid var(--line); border-radius: 0 0 var(--sheet) var(--sheet); background: var(--surface); }
/* the colours of code: a role's colour, `--code-share` of it in the ink (more at night) */
.hljs-keyword, .hljs-meta { color: color-mix(in oklab, var(--secondary) var(--code-share), var(--ink)); font-weight: 600; }
.hljs-string { color: color-mix(in oklab, var(--success) var(--code-share), var(--ink)); }
.hljs-comment { color: var(--muted); font-style: italic; }
.hljs-number, .hljs-literal { color: color-mix(in oklab, var(--primary) var(--code-share), var(--ink)); }
.hljs-type, .hljs-title { color: color-mix(in oklab, var(--warning) var(--code-share), var(--ink)); }
.hljs-built_in { color: var(--neutral-8); font-weight: 600; }

/* tables written in Markdown (tabelline's bring their own rules and read the same tokens) */
.md-table { overflow-x: auto; margin: 1.2rem 0; }
.md-table table { border-collapse: collapse; width: 100%; font-size: .9rem; line-height: 1.4; }
.md-table th { text-align: left; font: 650 .8rem var(--display); letter-spacing: .03em; border-bottom: 2px solid var(--ink); padding: .4rem .6rem .4rem 0; vertical-align: bottom; }
.md-table td { border-bottom: 1px solid var(--line); padding: .45rem .6rem .45rem 0; vertical-align: top; }
.tabella { margin: 1.2rem 0 1.4rem; font-size: .9rem; line-height: 1.4; }
.tabella .tb_title { font-family: var(--display); font-weight: 650; }
.tabella td { overflow-wrap: anywhere; }  /* long names, paths and links in a cell wrap on a phone */

/* figures: they take the page's colours, and switch with it */
figure { margin: 1.4rem 0; }
figcaption { color: var(--muted); font: 500 .86rem/1.4 var(--display); margin-top: .6rem; }
.figure-number { font-weight: 700; color: var(--neutral-8); text-decoration: none; margin-right: .2rem; }   /* Figure 3, in a post */
.figure-number:hover { text-decoration: underline; }
figure.diagram { padding: 1rem; background: var(--surface); border: 1px solid var(--line); border-radius: var(--sheet); overflow-x: auto; }
figure.diagram svg { display: block; margin: 0 auto; }
figure.diagram > img, figure.diagram > video { display: block; margin: 0 auto; max-width: 100%; height: auto; }
/* a diagram drawn by nimaki (nbMermaid): its --pele-* variables read the tokens of the look */
.pele {
  --pele-bg: var(--surface); --pele-fg: var(--ink); --pele-muted: var(--muted); --pele-line: var(--neutral-7);
  --pele-surface: var(--paper); --pele-surface-alt: var(--shade); --pele-border: var(--neutral-6);
  --pele-accent: var(--secondary); --pele-critical: var(--primary); --pele-radius: var(--sheet); --pele-font-mono: var(--mono);
  --pele-series-1: var(--secondary); --pele-series-2: var(--primary); --pele-series-3: var(--success);
  --pele-series-4: var(--warning); --pele-series-5: color-mix(in oklab, var(--secondary) 50%, var(--ink));
  --pele-series-6: color-mix(in oklab, var(--primary) 50%, var(--paper));
  --pele-series-7: color-mix(in oklab, var(--success) 50%, var(--ink)); --pele-series-8: var(--neutral-5);
}
/* nbTimeline: a timeline of nimaki's as a plain line. The boxes are hidden, and the texts, centred in them, move
   beside the line: a year ends at 188, a name starts at 224, and the line is at 204 */
.plain { --pele-font: var(--font); }
.plain .pele-node > rect, .plain .pele-edge { display: none; }
.plain .pele-axis { stroke-width: 2; opacity: .45; }
.plain .pele-marker { opacity: .45; }
.plain .pele-period > text { text-anchor: end; transform: translateX(92px); fill: var(--ink); font-weight: 700; }
.plain .pele-event > text { text-anchor: start; transform: translateX(-152px); }
.plain .pele-event tspan:first-child { font-weight: 700; font-size: 15px; }
.plain .pele-dot { r: 9px; stroke: none; }
.plain .is-square .pele-dot { fill: var(--primary); clip-path: inset(3px); }
.plain .is-diamond .pele-dot { fill: var(--secondary); clip-path: polygon(50% 1px, 17px 50%, 50% 17px, 1px 50%); }
.plain .is-ring .pele-dot { r: 5.5px; fill: var(--surface); stroke: var(--ink); stroke-width: 2; }
/* a colour swatch (swatch, fmtSwatch and inline code holding a colour, in blocks.nim): a dot of
   the colour, round, ringed so a colour near the paper's still shows */
.swatch { display: inline-block; width: .8em; height: .8em; margin: 0 .35em 0 0; vertical-align: -.08em;
  background: var(--swatch); border: 1px solid var(--neutral-4); border-radius: 50%; }
/* what the colours of a table mean, at its foot (colourKey, in benchmarks.nim): no width of its own, or a long line would squeeze the columns on a phone */
.colour-key { width: 0; min-width: 100%; }

/* the contents of a page */
.toc { margin: 1.6rem 0; padding: .85rem 1.1rem; background: var(--surface); border-radius: var(--sheet); border: 1px solid var(--line); }
.toc-title { font: 650 .8rem var(--display); letter-spacing: .09em; text-transform: uppercase; color: var(--muted); margin: 0 0 .4rem; padding: 0; }
.toc-title::before { content: none; }
.toc ol { margin: 0; padding-left: 1.3rem; font-family: var(--display); font-size: .95rem; }
.toc ol ol { font-size: .9rem; }
.toc a { color: var(--ink); text-decoration: none; }
.toc a:hover { text-decoration: underline; }
/* a page whose sections have numbers (nbToc numbered): 2, 2.1 */
.toc.numbered ol { list-style: none; padding-left: 0; }
.toc.numbered ol ol { padding-left: 1.6rem; }
/* the contents that a press on their title folds away (nbToc foldable) */
summary.toc-title { display: flex; align-items: center; gap: .45rem; margin: 0; padding: .3rem 0; cursor: pointer; list-style: none; }
summary.toc-title::-webkit-details-marker { display: none; }
summary.toc-title::before { content: "▸"; color: var(--secondary); transition: transform .15s ease; }
details.toc[open] > summary.toc-title::before { transform: rotate(90deg); }
details.toc { padding-top: .55rem; padding-bottom: .55rem; }
details.toc[open] > summary { margin-bottom: .1rem; }
.toc .toc-foot { margin: .35rem 0 0; font-family: var(--display); font-size: .95rem; }
.toc .toc-foot a { color: var(--muted); }
.toc .number { color: var(--muted); font-variant-numeric: tabular-nums; margin-right: .25rem; }
main { counter-reset: section; }
h2.numbered { counter-increment: section; counter-reset: part; }
h3.numbered { counter-increment: part; }
h2.numbered .num::before { content: counter(section) "\2002"; color: var(--muted); }   /* after the three tiles */
h3.numbered::before { content: counter(section) "." counter(part) "\2002"; color: var(--muted); }

/* notes and cards: a sheet set apart, with square corners, tinted with the colour of its kind */
.note { margin: 1.2rem 0; padding: .75rem 1.05rem .15rem; background: var(--surface); border: 1px solid var(--line);
  border-radius: var(--sheet); }
.note .head { display: flex; align-items: center; gap: .5rem; font: 650 .98rem/1.3 var(--display); margin-bottom: .35rem; }
.note .head::before { content: ""; width: .6rem; height: .6rem; border-radius: var(--dot); background: var(--neutral-5); flex: none; }
.note .num { display: block; font: 600 .72rem var(--display); letter-spacing: .09em; text-transform: uppercase; color: var(--muted); }
.note.info .head::before { background: var(--ink); }
.note.reference { border-color: color-mix(in oklab, var(--primary) 45%, var(--paper)); background: var(--primary-soft); }
.note.reference .head::before { background: var(--primary); box-shadow: 0 0 calc(.15rem + var(--glow) * .45rem) var(--primary); }
.note.nim { border-color: color-mix(in oklab, var(--secondary) 45%, var(--paper)); background: var(--secondary-soft); }
.note.nim .head::before { background: var(--secondary); }
.note.done { border-color: color-mix(in oklab, var(--success) 45%, var(--paper)); background: var(--success-soft); }
.note.done .head::before { background: var(--success); }
.note.warning { border-color: var(--warning); background: var(--warning-soft); }
.note.warning .head::before { background: var(--warning); }
.note.question { border-style: dashed; border-color: var(--neutral-6); background: transparent; }
.note.question .head::before { background: transparent; border: 1.5px dashed var(--ink); }
.cards { display: grid; grid-template-columns: repeat(auto-fill, minmax(15rem, 1fr)); gap: .9rem; margin: 1.2rem 0; }
.cards .note { margin: 0; transition: transform .15s ease; }
.cards .note:hover { transform: translateY(-2px); }
.cards .note .head a { color: var(--ink); text-decoration: none; }
.cards .note .head a::after { content: " →"; color: var(--secondary); }
.cards .note p { font-size: .94rem; line-height: 1.45; }

/* the top of the home page: a title, a line, and a band of squares as wide as the window (band_app.nim moves it) */
.hero { margin: 1.5rem 0 1.2rem; text-align: center; text-wrap: balance; }
.hero h1 { font-size: clamp(2.05rem, 7.4vw, 3.3rem); line-height: 1.08; letter-spacing: -.035em; margin: 0 0 .5rem; }
.hero .sub { text-align: left; text-wrap: wrap; }
.hero .sub p { margin: 0 0 .5rem; font-size: .98rem; line-height: 1.5; color: var(--neutral-8); }
.hero .sub p:first-child { font-size: 1.16rem; font-style: italic; }
.band { --tile: max(12rem, 9.6vw); --gap: .4rem; position: relative; width: 100vw; margin-left: calc(50% - 50vw); height: calc(2 * var(--tile) + var(--gap)); overflow: auto hidden; }
.band ul { display: grid; grid-auto-flow: column; grid-template-rows: repeat(2, var(--tile)); grid-auto-columns: var(--tile); gap: var(--gap); width: max-content; margin: 0; padding: 0; list-style: none; }
.band.live { overflow: hidden; touch-action: pan-y; user-select: none; -webkit-user-select: none; }
.band.live ul { will-change: transform; }
@media (scripting: enabled) { .band:not(.live) ul { visibility: hidden; animation: band-shown 0s 5s forwards; } }   /* until the script has shuffled the squares; after five seconds as they are */
@keyframes band-shown { to { visibility: visible; } }
.band li { margin: 0; }
.band li.lifted { visibility: hidden; }
.band.live::after { content: ""; position: absolute; inset: 0; z-index: 1; background: var(--paper); opacity: 0; pointer-events: none; transition: opacity .34s ease; }
.band.open::after { opacity: .72; }
.band li a { position: relative; display: block; width: 100%; height: 100%; background: var(--shade); -webkit-touch-callout: none; }
.band li a:hover { box-shadow: 0 0 0 3px var(--warning); }
.band li a:focus-visible { outline: 4px solid var(--secondary); outline-offset: -4px; }
.band img, .band video { display: block; width: 100%; height: 100%; object-fit: cover; }
.band li a:focus-visible img { padding: 4px; }
.band video { position: absolute; inset: 0; }
.band li video { opacity: 0; transition: opacity .4s; }
.band li video.on { opacity: 1; }
/* the card has its last size and place at once; --from is the way back to its square, --words how tall the words are */
.band .card { position: absolute; top: 0; left: 0; z-index: 2; display: flex; height: 100%; cursor: zoom-out; color: var(--ink); transform: var(--from); transform-origin: 0 0; }
.band .card, .band .picture, .band .words { will-change: transform; transition: transform .34s cubic-bezier(.4,0,.2,1); }
.band.open .card, .band.open .picture, .band.open .words { transition: transform .48s cubic-bezier(.35,0,.12,1); }
.band.open .card { transform: none; }
.band .card[hidden], .band .card video[hidden] { display: none; }
.band .picture { position: relative; z-index: 1; flex: 0 0 auto; height: 100%; aspect-ratio: 1; background: var(--shade); }
.band .words { flex: 0 0 auto; box-sizing: border-box; width: calc(1.75 * var(--tile)); display: flex; flex-direction: column; justify-content: center; align-items: flex-start; gap: .6rem; padding: 1rem 1.2rem; background: var(--paper); transform: translateX(-101%); }
.band .card::after { content: ""; position: absolute; inset: 0; z-index: 3; box-shadow: inset 0 0 0 2px var(--ink); opacity: 0; pointer-events: none; transition: opacity .08s; }
.band.open .card::after { opacity: 1; transition: opacity .2s .3s; }
.band.open .words { transform: none; }
.band .card.still, .band .card.still * { transition: none; }
@media (prefers-reduced-motion: reduce) { .band .card, .band .card *, .band .card::after, .band.live::after { transition: none !important; } }
.band .words b { font: 650 1.3rem/1.15 var(--display); }
.band .words p { margin: 0; font-size: 1rem; line-height: 1.4; }
.band .words a { display: inline-flex; align-items: center; min-height: 44px; padding: 0 1rem; font: 650 .95rem var(--display); color: var(--paper); background: var(--secondary-text); text-decoration: none; }
.band .words a::after { content: "→"; margin-left: .45rem; }
.gallery { display: grid; grid-template-columns: repeat(2, 1fr); gap: 1.4rem 1.3rem; margin: 1.1rem 0 2rem; padding: 0; list-style: none; }
.gallery li { margin: 0; min-width: 0; }
.gallery a { display: grid; grid-template-columns: 7.2rem 1fr; gap: .9rem; align-items: start; color: var(--ink); text-decoration: none; }
.gallery img { display: block; width: 100%; height: auto; outline: 1px solid var(--line); }
.gallery b { display: block; font: 650 1.05rem/1.2 var(--display); }
.gallery b::after { content: " →"; color: var(--secondary); }
.gallery .kind { margin-bottom: .3rem; }
.gallery .says { display: block; margin-top: .3rem; font-size: .88rem; line-height: 1.42; color: var(--neutral-8); }
.gallery a:hover b { text-decoration: underline; }
.band-hint { margin: .55rem 0 1.6rem; font-size: .9rem; line-height: 1.45; color: var(--muted); }
.band-hint button { margin: -.6rem 0; padding: .6rem .3rem; line-height: 1; font: inherit; color: var(--secondary-text); background: none; border: 0; text-decoration: underline; cursor: pointer; }

/* something folded away */
.changes { list-style: none; margin: 0 0 1rem; padding: 0; }
.changes li { margin: 0; padding: .5rem 0; line-height: 1.45; }
/* a search hides some lines, so the first one left has no line above it */
.changes li:not([hidden]) ~ li { border-top: 1px solid var(--line); }
.changes .of { display: block; color: var(--muted); font: 500 .8rem/1.7 var(--mono); }
.changes .of .post { display: block; font: italic 400 .95rem/1.4 var(--font); }
.changes .of b { color: var(--ink); font-weight: 600; }
.change-search ~ h2[hidden] { display: block !important; position: absolute; visibility: hidden; }   /* still there, so the numbers of the sections do not move */
.change-search .kinds { margin: .4rem 0 .6rem; }
.change-search button.kind { min-height: 1.9rem; margin: 0; padding: .1rem .7rem; border: 1px solid transparent; cursor: pointer; }
.change-search button.kind[aria-pressed="true"] { border-color: var(--ink); }
.change-search:not(:empty) { margin: 1rem 0 1.5rem; }
.change-search .app-clear { height: 100%; }
details.fold { margin: 1rem 0; border-top: 1px solid var(--line); border-bottom: 1px solid var(--line); }
details.fold > summary { cursor: pointer; padding: .6rem 0; font: 600 .95rem var(--display); min-height: 44px;
  display: flex; align-items: center; gap: .45rem; list-style: none; }
details.fold > summary::-webkit-details-marker { display: none; }
details.fold > summary::before { content: "▸"; color: var(--secondary); transition: transform .15s ease; }
details.fold[open] > summary::before { transform: rotate(90deg); }
details.fold[open] > summary { border-bottom: 1px dashed var(--line); margin-bottom: .8rem; }
/* folds in a row are one list, and a fold right under a table hangs from it: one line between the two, no gap */
:is(details.fold, .tabella):has(+ details.fold) { margin-bottom: 0; }
:is(details.fold, .tabella) + details.fold { margin-top: 0; border-top: 0; }
/* a fold right under a picture says something about that picture (nbHowMade, nbMermaid), so the two are one sheet: no gap, one border around,
   words with the picture's own margin, and code from edge to edge. The program of an interactive figure (nbAppScript) may stand between the two. */
figure:is(.diagram, .interactive):is(:has(+ details.fold), :has(+ script + details.fold)) { margin-bottom: 0; border-radius: var(--sheet) var(--sheet) 0 0; }
figure:is(.diagram, .interactive) + details.fold, figure.interactive + script + details.fold, figure + details.fold + details.fold, figure + script + details.fold + details.fold {
  margin-top: 0; border: 1px solid var(--line); border-top: 0; border-radius: 0 0 var(--sheet) var(--sheet); background: var(--surface); overflow: hidden; }
:is(figure + details.fold, figure + script + details.fold, figure + details.fold + details.fold, figure + script + details.fold + details.fold):has(+ details.fold) { margin-bottom: 0; border-radius: 0; }   /* a second fold is on the same sheet */
:is(figure + details.fold, figure + script + details.fold, figure + details.fold + details.fold, figure + script + details.fold + details.fold) > * { margin-left: 1rem; margin-right: 1rem; }
:is(figure + details.fold, figure + script + details.fold, figure + details.fold + details.fold, figure + script + details.fold + details.fold) > summary { margin: 0; padding: .3rem 1rem; }
:is(figure + details.fold, figure + script + details.fold, figure + details.fold + details.fold, figure + script + details.fold + details.fold)[open] > summary { border-bottom: 1px solid var(--line); margin-bottom: 0; }
:is(figure + details.fold, figure + script + details.fold, figure + details.fold + details.fold, figure + script + details.fold + details.fold) > pre { margin: 0; max-width: none; border-radius: 0; border: solid var(--line); border-width: 1px 0; }
:is(figure + details.fold, figure + script + details.fold, figure + details.fold + details.fold, figure + script + details.fold + details.fold) > summary + pre { border-top: 0; }
:is(figure + details.fold, figure + script + details.fold, figure + details.fold + details.fold, figure + script + details.fold + details.fold) > pre:last-child { border-bottom: 0; }
:is(figure + details.fold, figure + script + details.fold, figure + details.fold + details.fold, figure + script + details.fold + details.fold) > :is(summary, pre) + :not(pre) { padding-top: .75rem; margin-top: 0; }

/* the chain: one tile per step; it glows purple while it is built and turns to malachite when done */
.pipeline { display: flex; flex-wrap: wrap; gap: .5rem .35rem; margin: 1.4rem 0; padding: 0; list-style: none; font: 600 .82rem var(--display); }
.pipeline li { display: flex; align-items: center; gap: .45rem; margin: 0; padding: .38rem .75rem; border: 1px solid var(--line); border-radius: 999px; color: var(--muted); }
.pipeline li::before { content: ""; width: .62rem; height: .62rem; border-radius: var(--dot); background: var(--neutral-2); border: 1px solid var(--neutral-4); }
.pipeline li.started { color: var(--ink); border-color: var(--primary); }
.pipeline li.started::before { background: var(--primary); border-color: var(--primary); box-shadow: 0 0 .45rem var(--primary); }
.pipeline li.done { color: var(--ink); border-color: var(--success); background: var(--success-soft); }
.pipeline li.done::before { background: var(--success); border-color: var(--success); }
.pipeline li.blocked { color: var(--ink); border-color: var(--warning); background: var(--warning-soft); }
.pipeline li.blocked::before { background: var(--warning); border-color: var(--warning); }
.pipeline li.linked { position: relative; }
.pipeline li.linked a { color: inherit; text-decoration: none; }
.pipeline li.linked a::after { content: ""; position: absolute; inset: 0; border-radius: 999px; }
.pipeline li.linked:hover, .pipeline li.linked:focus-within { border-color: var(--secondary); }
.pipeline li.linked a:focus-visible { outline: none; }
.pipeline li.linked:focus-within { outline: 2px solid var(--secondary); outline-offset: 2px; }
.pipeline-label { margin: 1.4rem 0 -.8rem; color: var(--muted); font: 600 .72rem var(--display); letter-spacing: .08em; text-transform: uppercase; }
.pipeline-legend { color: var(--muted); font-size: .85rem; margin-top: -.8rem; }

/* the phases at a glance: a sheet each, with a small tile for every step */
.phases { display: grid; gap: .6rem; margin: 1.4rem 0; padding: 0; list-style: none; }
.phases > li { position: relative; margin: 0; padding: .7rem 1rem .75rem; background: var(--surface); border: 1px solid var(--line); border-radius: var(--sheet); }
.phases > li.started { border: 2px solid var(--primary); }   /* no purple behind the tiles: purple is a kind */
.phases .name, .phases .gives, .phases .now { display: block; margin: 0; }
.phases .name { font: 650 1.02rem/1.3 var(--display); }
.phases .name a { color: var(--ink); text-decoration: none; }
.phases .name a::before { content: ""; position: absolute; inset: 0; }   /* the whole sheet is the link */
.phases .name a::after { content: " →"; color: var(--secondary); }
.phases > li:hover { border-color: var(--secondary); }
.phases > li:focus-within:not(:has(details)), .phases summary:focus-visible { outline: 2px solid var(--secondary); outline-offset: 2px; }
.phases .name a:focus-visible { outline: none; }
.phases .gives { font-size: .92rem; line-height: 1.45; margin-top: .15rem; }
.phases .now { font: 600 .84rem/1.4 var(--display); margin-top: .3rem; }
.phases .steps { display: flex; align-items: flex-end; justify-content: space-between; gap: 1rem; margin-top: .5rem; }
.phases .mosaic { display: flex; flex-wrap: wrap; gap: 3px; }
.mosaic i, .phase-kinds i, .posts i { box-sizing: border-box; width: .82rem; height: .82rem; flex: none; border: 1.5px solid var(--kind); }
.mosaic i.done, .phase-kinds i.done, .posts i.done { background: var(--kind); }
.mosaic i.started, .posts i.started { background: linear-gradient(to top, var(--kind) 50%, transparent 50%); }
.mosaic i.blocked, .posts i.blocked { border-style: dashed; }
/* a release is not a tile but a snowflake: full once it is out, pale before */
.mosaic i.release, .phase-kinds i.release, .posts i.release { display: flex; align-items: center; justify-content: center; overflow: visible; border: 0; background: none; color: color-mix(in oklab, var(--kind) 38%, var(--paper)); font: 700 .98rem/.82rem var(--display); font-style: normal; }
.mosaic i.release::before, .phase-kinds i.release::before, .posts i.release::before { content: "\2744\FE0E"; }
.mosaic i.release.done, .phase-kinds i.release.done, .posts i.release.done { color: var(--secondary); }
.phase-kinds { display: flex; flex-wrap: wrap; gap: .3rem .95rem; margin: 1.2rem 0 -.6rem; padding: 0; list-style: none; }
.phase-kinds li { display: flex; align-items: center; gap: .4rem; margin: 0; font: 600 .82rem/1.4 var(--display); color: var(--neutral-8); }
.phases .steps + .steps { margin-top: .4rem; }   /* the side quests, on a row of their own */
.phases .count { flex: none; color: var(--muted); font: 600 .78rem/1 var(--display); font-variant-numeric: tabular-nums; }
/* a phase that unfolds its posts: the whole sheet is pressed, and the squares fly to their rows (phases_app.nim) */
.phases > li:has(details) { padding: 0; }
.phases > li > details > summary { display: block; padding: .7rem 1rem .75rem; cursor: pointer; list-style: none; -webkit-tap-highlight-color: transparent; }
.phases summary::-webkit-details-marker { display: none; }
.phases summary .name::after { content: "▸"; display: inline-block; margin-left: .45em; color: var(--secondary); transition: transform .3s ease; }
.phases > li > details[open]:not(.closing) .name::after { transform: rotate(90deg); }
.phases .mosaic i[data-row] { transition: opacity .3s ease; }
.phases > li > details[open]:not(.closing) .mosaic i[data-row] { opacity: .28; }   /* the square has gone to its row */
.phases .posts { margin: 0; padding: 0; list-style: none; border-top: 1px dashed var(--line); }
.phases .posts li { margin: 0; }
.phases .posts summary, .phases .posts .row { display: flex; align-items: baseline; gap: .7rem; padding: .5rem 1rem; color: var(--ink); font: 600 .95rem/1.4 var(--display); list-style: none; -webkit-tap-highlight-color: transparent; }
.phases .posts summary { cursor: pointer; }
.phases .posts .row .words::after { content: none; }
.phases .posts .words { position: relative; flex: 1; padding-right: 1.3rem; }
.phases .posts .words::after { content: "▸"; position: absolute; right: 0; top: .15rem; color: var(--secondary); font-size: .8rem; transition: transform .2s ease; }
.phases .posts details[open] .words::after { transform: rotate(90deg); }
.phases .posts p { margin: 0; padding: 0 1rem .8rem calc(1rem + .82rem + .7rem); font-size: .92rem; line-height: 1.5; }
.phases .posts .ahead .words { color: var(--neutral-8); }   /* not written yet */
.phases .posts summary:hover { background: var(--secondary-soft); }
.phases .posts i { position: relative; z-index: 2; top: .08em; }
.phases .posts .ref { margin-right: .35em; color: var(--muted); font: 500 .8rem var(--mono); }
.phases .more { display: flex; flex-wrap: wrap; gap: .4rem 1.4rem; margin: 0; padding: .5rem 1rem .8rem; font: 600 .84rem var(--display); }

/* the page The look: a colour in both modes, each on its own paper, and a line in each typeface */
.palette, .typefaces { list-style: none; margin: 1rem 0; padding: 0; }
.palette li { display: flex; gap: .9rem; align-items: center; padding: .45rem 0; border-top: 1px solid var(--line); }
.palette li:last-child, .typefaces li:last-child { border-bottom: 1px solid var(--line); }
.palette .chips { flex: none; display: flex; }
.palette i { width: 3.1rem; height: 3.1rem; border: solid var(--around); border-width: .5rem; background: var(--chip); outline: 1px solid var(--line); outline-offset: -1px; }
.palette i.light { --around: var(--light-paper); } .palette i.dark { --around: var(--dark-paper); }
.palette .words { min-width: 0; font-size: .92rem; line-height: 1.45; }
.palette .words b { margin-right: .3rem; font: 600 .95rem var(--mono); }
.palette .words code { margin-right: .2rem; font-size: .8rem; }
.typefaces li { padding: .7rem 0; border-top: 1px solid var(--line); }
.typefaces p { margin: 0; }
.typefaces .face { font-size: 1.35rem; line-height: 1.35; }
.typefaces .who { font-size: .92rem; line-height: 1.45; color: var(--neutral-8); }
.typefaces .who b { color: var(--ink); }
/* its figure of a colour mixed, its floor of tiles, and the floor that moves under a finger */
.app-mix { display: grid; place-items: center; min-height: 6rem; padding: .8rem; background: var(--mixed); border: 1px solid var(--line); border-radius: var(--sheet); }
.app-mix span { font: 600 1.1rem var(--display); color: var(--ink); }
.app-floor { display: flex; flex-wrap: wrap; gap: var(--gap); min-height: 5.4rem; margin: .3rem 0; align-content: flex-start; }
.app-floor i { width: 2.4rem; height: 2.4rem; background: var(--secondary); border-radius: var(--round); }
.app-floor i:nth-child(3n + 1) { background: var(--primary); } .app-floor i:nth-child(5n) { background: var(--success); } .app-floor i:nth-child(7n) { background: var(--warning); }
.app-moving { overflow: hidden; border: 1px solid var(--line); touch-action: pan-y; cursor: grab; }
.app-moving.awake { touch-action: none; }
.app-moving svg { display: block; width: 100%; height: auto; }
/* a status, in words and a colour */
.status { font: 600 .76rem var(--display); letter-spacing: .03em; padding: .1rem .5rem; white-space: nowrap; background: var(--shade); border-radius: 999px; }
.status.done { background: var(--success-soft); }
.status.started { background: var(--primary-soft); }
.status.blocked { background: var(--warning-soft); }

/* the footer */
body > footer { margin-top: 3.5rem; padding-top: 1.2rem; position: relative; color: var(--muted); font-size: .86rem; line-height: 1.5; }
body > footer::before { content: ""; position: absolute; left: 0; right: 0; top: 0; height: 8px; background: var(--line);
  -webkit-mask: var(--rod-line) 0 50% / 32px 8px repeat-x; mask: var(--rod-line) 0 50% / 32px 8px repeat-x; }
body > footer p { margin: 0 0 .5rem; }
body > footer a { color: var(--muted); }
/* the notebook that made the page, folded at its foot */
body > footer details.source { margin-top: .8rem; color: var(--ink); }
body > footer details.source > summary { color: var(--muted); font-size: .86rem; }
/* everything else a page was built with: one fold, a fold per file inside */
body > footer details.built { margin-top: .8rem; color: var(--ink); }
body > footer details.built > summary { color: var(--muted); font-size: .86rem; }
body > footer details.source { margin-top: 0; border-top: 0; }
details.built-file { margin: 0; border-top: 0; }
details.built-file > summary { font: 500 .86rem var(--mono); min-height: 40px; }
details.built-file > summary .lines { margin-left: auto; color: var(--muted); font-size: .8rem; }
details.built-file > p, p.built-file { font-size: .86rem; overflow-wrap: anywhere; }

@media (max-width: 480px) {
  body { font-size: 17px; padding: 0 .95rem 3rem; }
  h1 { font-size: 1.95rem; }
  h2 { font-size: 1.32rem; }
  .masthead { gap: .55rem; }
  .masthead .section { font-size: .86rem; }
  .masthead .tool { width: 34px; }
  .masthead .tool ~ .tool { margin-left: -.55rem; }
  .masthead .repo { margin-right: -.5rem; }
}
@media (max-width: 720px) {
  .gallery { grid-template-columns: 1fr; }
  .band { --tile: 10.2rem; }
  .band .card { width: min(calc(2 * var(--tile) + var(--gap)), 100vw - .8rem); height: auto; aspect-ratio: 1; overflow: hidden; }
  .band .picture { width: 100%; }
  .band.open .picture { transform: translateY(calc(var(--words) / -2)); }
  .band .words { position: absolute; left: 0; right: 0; bottom: 0; z-index: 2; width: auto; gap: .3rem; padding: .55rem .8rem .7rem; transform: translateY(101%); }
  .band .words b { font-size: 1.1rem; }
  .band .words p { font-size: .9rem; line-height: 1.35; }
}
@media (prefers-reduced-motion: reduce) {
  html { scroll-behavior: auto; }
  .cards .note, details.fold > summary::before, .phases summary .name::after, .phases .posts .words::after, .phases .mosaic i { transition: none; }
}
@media print {
  body > header { position: static; }
  .masthead .tool, a.here { display: none; }
  body { max-width: none; }
}
"""

# ------------------------------------------------------------------------------- a look, as data

type LookCandidate* = object
  ## A look written as data: what the post *The look, iterated* compares. `light` and `dark` are
  ## its six colours, `names` what each colour is called, `display`, `font` and `mono` its
  ## typefaces as CSS font stacks, and its shapes: `sheet` and `dot` (two radii), `paperImage`
  ## (what is drawn on the paper), `beadsMark` (before a heading), `rodLine` (a rule) and
  ## `wordmark`, three drawings as SVG text.
  id*, name*, means*, idea*, night*, shapes*: string
  light*, dark*: Look
  names*: Table[string, string]
  display*, font*, mono*: string
  fontNames*: seq[string]
  sheet*, dot*, paperImage*: string
  beadsMark*, rodLine*, wordmark*: string

proc readLooks*(text: string): seq[LookCandidate] =
  ## The looks of a `looks.json`.
  for l in parseJson(text)["looks"]: result.add l.to(LookCandidate)

func coloursCss*(c: LookCandidate, dark = false): string =
  ## The declarations that give an element the colours of `c`, in one mode.
  if dark: lookCss(c.dark) & " --code-share: 85%; --glow: 1; color-scheme: dark;"
  else: lookCss(c.light) & " --code-share: 60%; --glow: 0; color-scheme: light;"

func shapesCss*(c: LookCandidate): string =
  &"--sheet: {c.sheet}; --dot: {c.dot}; --paper-image: {c.paperImage}; " &
    &"--beads-mark: {svgUrl(c.beadsMark)}; --rod-line: {svgUrl(c.rodLine)};"

func fontsCss*(c: LookCandidate): string =
  &"--font: {c.font}; --display: {c.display}; --mono: {c.mono};"

# --------------------------------------------------------------------------- a look beside another
#
# The rules of the blocks that show a look as data (blocks.nim: `nbLookSpecimen`,
# `nbFontSample`), used by the post *The look, iterated*.

const lookRules = """
/* a specimen: a small page in a frame, in the look whose classes it carries */
.looks-pair { display: grid; grid-template-columns: repeat(auto-fit, minmax(17rem, 1fr)); gap: .8rem; margin: 1.4rem 0 .6rem; }
.specimen { """ & derivedCss().replace("\n", " ") & """
  background: var(--paper-image), var(--paper); color: var(--ink); font: 400 15px/1.5 var(--font);
  border: 1px solid var(--neutral-4); border-radius: 10px; padding: .2rem .9rem .9rem; min-width: 0; color-scheme: light; }
.specimen.dark { color-scheme: dark; }
.specimen .masthead { flex-wrap: wrap; gap: .2rem .8rem; margin-top: .5rem; padding-bottom: .8rem; }
.specimen .wordmark { font-size: 1.1rem; }
.specimen h2 { font-size: 1.22rem; margin: 1rem 0 .45rem; padding: 0; }
.specimen p { margin: 0 0 .6rem; }
.specimen a { text-decoration: underline; }
.specimen .note { margin: .6rem 0; padding: .5rem .8rem .05rem; }
.specimen .note .head { font-size: .9rem; margin-bottom: .15rem; }
.specimen .pipeline { margin: .8rem 0; font-size: .74rem; gap: .35rem .3rem; }
.specimen .pipeline li { padding: .28rem .6rem; }
.specimen pre { margin: .7rem 0; }
.specimen pre > code { font-size: 12px; padding: .6rem .75rem; }
.specimen .md-table { margin: .7rem 0; }
.specimen .md-table table { font-size: .82rem; }
.specimen hr { margin: .9rem 0 0; }
.looks-caption { display: flex; flex-wrap: wrap; align-items: center; gap: .5rem .8rem; margin: 0 0 1.6rem;
  color: var(--muted); font: 500 .86rem/1.4 var(--display); }
/* the typefaces of a look, in the page's own colours */
.font-sample { margin: 1rem 0; padding: .8rem 1rem .3rem; background: var(--surface); border: 1px solid var(--line); border-radius: var(--sheet); }
.font-sample .who { font: 600 .72rem var(--display); letter-spacing: .09em; text-transform: uppercase; color: var(--muted); margin: 0 0 .3rem; }
.font-sample .big { font: 720 1.5rem/1.2 var(--display); letter-spacing: -.02em; margin: 0 0 .4rem; }
.font-sample .text { font: 400 1rem/1.6 var(--font); margin: 0 0 .5rem; }
.font-sample pre { margin: 0 0 .6rem; }
.font-sample pre > code { font-family: var(--mono); }
"""

# The rules of the drawings of an array (the post *Pictures of an array*,
# docs/devlog/data/pictures_of_an_array/draw.nim) and of an interactive figure (`nbInteractive`).

func arrayRules(): string =
  result = """
/* an array drawn as tiles: the rules are the library's (drawCss, src/narry/draw.nim), put here
   by arrayRules; this gives its variables the tokens of the look */
.arr { --arr-paper: var(--paper); --arr-ink: var(--ink); --arr-muted: var(--muted); --arr-line: var(--neutral-5);
  --arr-faint: var(--neutral-4); --arr-shade: var(--secondary); --arr-mark: var(--warning);
  --arr-ax0: var(--primary); --arr-ax0-text: var(--primary-text); --arr-ax1: var(--secondary);
  --arr-ax1-text: var(--secondary-text); --arr-ax2: var(--success); --arr-ax2-text: var(--success-text);
  --arr-mono: var(--mono); --arr-sans: var(--display); }
/* a mosaic: an item is a tile of one of six colours */
.arr .m0 { fill: var(--secondary-soft); } .arr .m1 { fill: var(--primary); } .arr .m2 { fill: var(--warning); }
.arr .m3 { fill: var(--ink); } .arr .m4 { fill: var(--success); } .arr .m5 { fill: var(--secondary); }
/* a picture cut into piles: the tiles a pile does not read are dimmed, the chosen pile is framed */
.arr .dim { opacity: .16; }
.arr g[data-i] { cursor: pointer; }
/* an interactive figure: a drawing with buttons, made by code compiled with nim js */
.visitors { margin: 1.5rem 0; }
.visitors iframe { display: block; color-scheme: light; width: 1px; min-width: 100%; height: 1600px; border: 0; }   /* 1px and a minimum: Safari on a phone else gives a frame the width of what is in it. The scheme is the one of the page inside, or the browser paints white under it in the dark mode */
.visitors iframe:not([src]) { display: none; }   /* no script has given it an address: no empty space where it would be */
figure.interactive { padding: 1rem; background: var(--surface); border: 1px solid var(--line); border-radius: var(--sheet); }
.app .app-code { margin: 0 0 .7rem; }
.app-facts { display: flex; flex-wrap: wrap; gap: .25rem .9rem; margin: .5rem 0; font: 500 .84rem/1.5 var(--display); color: var(--neutral-8); }
.app-facts b { font-family: var(--mono); font-weight: 600; color: var(--ink); }
/* a fact that keeps a line of its own, of one height, whatever it says: what is under it never moves */
.app-facts .app-row { flex: 0 0 100%; height: 1.5em; white-space: nowrap; }
.app-view, .app-copy { padding: 0 .45rem; color: var(--ink); }
.app-view { background: var(--success-soft); }
.app-copy { background: var(--warning-soft); }
.app-drawing { overflow-x: auto; margin: .7rem 0; }
.app-drawing svg { display: block; margin: 0 auto; }
.app-drawing [data-i] { cursor: pointer; }
/* what an interactive figure says, and its buttons */
.app-note, .app-where { margin: .45rem 0; font-size: .92rem; line-height: 1.45; }
.app-where { color: var(--neutral-8); }
.app-buttons { display: flex; flex-wrap: wrap; gap: .4rem; margin-top: .6rem; }
.app-buttons button { min-height: 44px; padding: 0 .7rem; font: 500 .84rem var(--mono); color: var(--ink); background: var(--paper);
  border: 1px solid var(--neutral-5); border-radius: var(--sheet); cursor: pointer; }
.app-buttons button:hover { border-color: var(--secondary); background: var(--secondary-soft); }
.app-name { min-height: 44px; flex: 1 1 9rem; min-width: 0; box-sizing: border-box; padding: 0 .7rem; font: 500 1rem var(--display); color: var(--ink);
  background: var(--paper); border: 1px solid var(--neutral-5); border-radius: var(--sheet); }
.app-field { position: relative; display: flex; flex: 1 1 9rem; min-width: 0; }
.app-field .app-name { padding-right: 44px; width: 100%; }
.app-field .app-clear { position: absolute; top: 0; right: 0; width: 44px; padding: 0; font-size: 1.3rem; line-height: 1; color: var(--neutral-8); background: none; border: 0; }
.app-name:focus { outline: 2px solid var(--secondary); outline-offset: 1px; }
.app-name::placeholder { color: var(--muted); }
/* the crystals a reader has grown, falling down the page: small masks cut from the ice, in front of the text and never in its way */
.snowfall { position: fixed; inset: 0; z-index: 40; overflow: hidden; pointer-events: none; }
.snowfall.behind { z-index: -1; }
.snowfall span { position: absolute; top: 0; left: 0; background: color-mix(in oklab, var(--photo-light) 28%, var(--secondary)); will-change: transform;
  -webkit-mask-size: 100% 100%; mask-size: 100% 100%; }
/* the crystals a reader has grown, small and side by side, each with its text */
.app-flakes { display: grid; grid-template-columns: repeat(auto-fill, minmax(5.6rem, 1fr)); gap: .5rem; margin: .5rem 0; }
.app-flakes:empty { display: none; }
.app-flakes figure { margin: 0; min-width: 0; }
.app-flakes span { display: block; aspect-ratio: 1; background: color-mix(in oklab, var(--photo-dark) 82%, var(--secondary)); }
.app-flakes i { display: block; width: 100%; height: 100%; background: color-mix(in oklab, var(--photo-light) 85%, var(--secondary)); -webkit-mask-size: 100% 100%; mask-size: 100% 100%; }
.app-flakes figcaption { margin: .2rem 0 0; font: 600 .8rem/1.3 var(--mono); color: var(--ink); overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.app form[hidden], .app button[hidden] { display: none; }
@media print { .snowfall { display: none; } }
/* the examples of the user guide, run in the reader's browser: one line each */
.guide-run { gap: .2rem; }
.guide-run li { display: block; padding: .1rem .6rem; border-left: 3px solid var(--line); font-size: .84rem; }
.guide-run li.same { border-color: var(--success); }
.guide-run li.differs { border-color: var(--warning); background: var(--warning-soft); }
.guide-run li b { font-family: var(--mono); font-weight: 600; }
.guide-run li pre { display: none; margin: .3rem 0; padding: .4rem .6rem; font: 400 12.5px/1.5 var(--mono); }
.guide-run li.differs pre { display: block; }
.app-steps { margin: .4rem 0 .5rem; padding-left: 1.3rem; font-size: .92rem; line-height: 1.45; }
.app-steps li { margin: .2rem 0; }
.arr .hit rect { stroke: var(--ink); stroke-width: 2; }
.app-title { margin: 1.1rem 0 .35rem; font: 600 .95rem/1.3 var(--display); color: var(--ink); }
.app-title span { margin-left: .4rem; font-weight: 500; font-size: .82rem; color: var(--neutral-8); }
.app-buttons .app-on { color: var(--ink); background: var(--secondary-soft); border-color: var(--secondary); border-width: 2px; }
/* a run of the benchmark (docs/benchmarks.nim): the sea is narry, the purple is NumPy, grey is a tie */
.bench .ours { fill: var(--secondary); } .bench .theirs { fill: var(--primary); } .bench .same { fill: var(--neutral-5); }
.bench .line { fill: none; stroke-width: 2; stroke-linejoin: round; }
.bench .line.ours { stroke: var(--secondary); } .bench .line.theirs { stroke: var(--primary); }
.bench .grid { stroke: var(--neutral-3); stroke-width: 1; } .bench .axis { stroke: var(--neutral-6); stroke-width: 1; }
.bench text.lab { font-size: 10.5px; } .bench text.name { font: 600 11.5px var(--mono); fill: var(--ink); }
/* a picture painted pixel by pixel, and the line of code that paints it (What is a shader?); below 16px an iPhone zooms in on a line that is typed */
.app-paint { display: block; width: 100%; aspect-ratio: 3 / 2; margin: 0 0 .6rem; border-radius: var(--sheet); }
.app-line { display: block; width: 100%; min-height: 44px; margin-top: .3rem; padding: .45rem .6rem; resize: none; font: 500 16px/1.45 var(--mono); color: var(--ink); background: var(--paper);
  border: 1px solid var(--neutral-5); border-radius: var(--sheet); }
/* a program typed in the page (narry in PyScript): its lines scroll sideways rather than fold */
.app-program { white-space: pre; overflow-x: auto; resize: vertical; margin: .6rem 0 0; }
/* the same with its Python in colour (docs/playground/pyeditor.nim): the coloured letters lie under a textarea whose own cannot be seen */
.app div.app-code { position: relative; margin: .6rem 0 0; }
.app-code textarea { display: block; margin: 0; resize: none; }
.app-code textarea { position: relative; background: transparent; color: transparent; -webkit-text-fill-color: transparent; caret-color: var(--ink); }
.app-code textarea::selection { background: color-mix(in srgb, var(--secondary) 30%, transparent); }
.app-code .app-under { position: absolute; inset: 0; margin: 0; overflow: hidden; white-space: pre; pointer-events: none; }
.app-code .app-under span { font-weight: inherit; font-style: normal; }
.app-said { margin: .6rem 0; white-space: pre-wrap; overflow-wrap: anywhere; }
.app-stage { margin: .7rem 0 0; }
.app-stage canvas { display: block; width: 100%; height: auto; border-radius: var(--sheet); }
.app-stage canvas[hidden], .app-stage .app-drawing[hidden] { display: none; }
.app-stage .app-drawing { margin: 0; }
.app-stage .app-drawing > svg { max-width: 100%; height: auto; }
.app-does .app-run { flex: 1 1 7rem; max-width: 14rem; color: var(--paper); background: var(--secondary); border-color: var(--secondary); }
.app-does .app-run:hover { color: var(--ink); }
.app-knobs { margin: .6rem 0; }
.app-knobs b { font-family: var(--mono); }
.app-console { display: flex; flex-wrap: wrap; align-items: center; justify-content: center; gap: .8rem 1.2rem; }
.app-screen { flex: 1 1 280px; min-width: 0; max-width: 480px; width: 100%; height: auto; border: 6px solid var(--neutral-8); border-radius: var(--sheet); }
.app-crank { flex: 0 0 132px; width: 132px; touch-action: none; cursor: grab; }
.app-crank circle { fill: var(--surface); stroke: var(--line); stroke-width: 2; }
.app-crank path { stroke: var(--neutral-8); stroke-width: 9; stroke-linecap: round; }
.app-crank g circle { fill: var(--primary); stroke: none; }
.app-crank path + circle, .app-crank g + circle { fill: var(--primary); stroke: none; }
/* a picture painted pixel by pixel on a canvas, and two of them side by side */
.app-greys { margin: .5rem 0; }
.app-greys svg, .app-greys canvas { display: block; width: 100%; height: auto; image-rendering: pixelated; }
/* a photograph with its own colours, that turns under a finger (Rays through a glass ball) */
.app-photo { position: relative; margin: .5rem 0; }
.app-drag { position: absolute; left: 50%; bottom: .7rem; transform: translateX(-50%); padding: .35rem .8rem; border-radius: var(--sheet); white-space: nowrap;
  font: 600 .84rem/1.3 var(--display); color: var(--paper); background: var(--ink); opacity: .88; pointer-events: none; }
.app-drag[hidden] { display: none; }
/* the controls of docs/figures/controls.nim. A slider: its thumb is a tile, inside a box as large as a fingertip that does not show */
.app input[type="range"] { -webkit-appearance: none; appearance: none; display: block; box-sizing: border-box; flex: 1 1 auto; min-width: 0; width: calc(100% + 18px); height: 44px;
  margin: 0 -9px; padding: 0; border: 0; background: linear-gradient(var(--neutral-4), var(--neutral-4)) center / calc(100% - 18px) 4px no-repeat; cursor: pointer; }
.app input[type="range"]::-webkit-slider-runnable-track { height: 44px; background: none; border: 0; }
.app input[type="range"]::-moz-range-track { height: 44px; background: none; border: 0; }
.app input[type="range"]::-webkit-slider-thumb { -webkit-appearance: none; appearance: none; box-sizing: border-box; width: 40px; height: 44px; border: solid transparent; border-width: 11px 9px;
  border-radius: 0; background: var(--secondary) content-box; box-shadow: none; }
.app input[type="range"]::-moz-range-thumb { box-sizing: border-box; width: 40px; height: 44px; border: solid transparent; border-width: 11px 9px; border-radius: 0; background: var(--secondary) content-box; }
.app input[type="range"]:focus { outline: none; }
.app input[type="range"]:focus-visible { outline: 2px solid var(--secondary); outline-offset: -2px; }
.app-scale { max-width: 420px; margin: .7rem 0 0; font: 500 .84rem/1.4 var(--display); color: var(--neutral-8); }
.app-scale p { display: flex; flex-wrap: wrap; justify-content: space-between; gap: 0 .8rem; margin: 0; }
.app-scale b { font-weight: 600; color: var(--ink); }
.app-scale input { position: relative; z-index: 1; }
.app-scale .app-ends { margin-top: -.5rem; }
.app-marks + .app-ends { margin-top: .1rem !important; }
.app-stepped { display: grid; grid-template-columns: 44px 1fr 44px; column-gap: 8px; align-items: center; }
.app-stepped > p { grid-column: 1 / -1; }
.app-stepped > .app-marks, .app-stepped > .app-ends { grid-column: 2; }
.app-by { width: 44px; height: 44px; padding: 0; font: 500 1.05rem var(--mono); color: var(--ink); background: var(--paper); border: 1px solid var(--neutral-5); border-radius: var(--sheet); cursor: pointer; touch-action: manipulation; }
/* the marks of a slider: a line comes down from the value, and the name hangs on it. --at is where along the slider, --off how far left of the line the name begins, --wide how wide it is */
.app-marks { position: relative; height: calc(24px + 32px * var(--rows)); margin-top: -22px; pointer-events: none; }
.app-marks button { position: absolute; left: calc(11px + (100% - 22px) * var(--at)); top: 0; width: 0; height: calc(52px + 32px * var(--row)); padding: 0; border: 0; background: none; }
.app-marks button { font: 500 .8rem/26px var(--display); color: var(--ink); white-space: nowrap; cursor: pointer; -webkit-tap-highlight-color: transparent; touch-action: manipulation; }
.app-marks button::before { content: ""; position: absolute; left: -.5px; top: 0; bottom: 28px; width: 1px; background: var(--neutral-6); }
.app-marks span { position: absolute; left: var(--off); bottom: 0; width: var(--wide); height: 28px; box-sizing: border-box; padding: 0; text-align: center; pointer-events: auto; background: var(--paper); border: 1px solid var(--neutral-5); border-radius: 7px; }
.app-marks span::after { content: ""; position: absolute; inset: -4px -2px -8px; }
.app-marks button:hover span { border-color: var(--secondary); }
.app-marks .app-on span { background: var(--secondary-soft); border-color: var(--secondary); box-shadow: inset 0 0 0 1px var(--secondary); }
.app-marks .app-on::before { width: 2px; left: -1px; background: var(--secondary); }
.app-marks button:focus-visible { outline: none; } .app-marks button:focus-visible span { outline: 2px solid var(--secondary); outline-offset: 1px; }
/* a slider on one line: its name, the slider, where it stands */
.app-line-slider { display: flex; align-items: center; gap: .9rem; max-width: 420px; margin: 0; font: 500 .84rem/1.2 var(--display); color: var(--neutral-8); }
.app-line-slider b { flex: 0 0 5rem; font-weight: 600; color: var(--ink); }
.app-line-slider span { flex: 0 0 3.6rem; text-align: right; font: 500 .84rem var(--mono); color: var(--ink); }
.app-line-slider span:empty { display: none; }
/* one of several: the names share a tray, and the chosen one lies on top of it */
.app-choice { display: flex; flex-wrap: wrap; align-items: stretch; gap: 2px; width: fit-content; max-width: 100%; box-sizing: border-box; margin: .6rem 0 0; padding: 3px; background: var(--neutral-2); border-radius: 7px; }
.app-choice button { min-height: 38px; padding: 0 .65rem; font: 500 .84rem/1.2 var(--display); color: var(--ink); background: none; border: 1px solid transparent; border-radius: 5px; cursor: pointer; touch-action: manipulation; }
.app-choice button:hover { background: var(--neutral-3); }
.app-choice [aria-pressed="true"], .app-choice [aria-pressed="true"]:hover { background: var(--paper); border-color: var(--secondary); box-shadow: inset 0 0 0 1px var(--secondary); }
.app-choice button:disabled { opacity: .35; cursor: default; }
.app-choice > span { align-self: center; padding: 0 .5rem; font: 500 .84rem var(--display); color: var(--neutral-8); }
/* a part that is there or not: its tile is full when it is */
.app-buttons .app-switch { display: inline-flex; align-items: center; gap: .5rem; }
.app-buttons .app-switch::before { content: ""; flex: none; box-sizing: border-box; width: .8rem; height: .8rem; border: 2px solid var(--neutral-6); }
.app-buttons .app-switch.app-on { color: var(--ink); background: var(--paper); border: 1px solid var(--neutral-5); }
.app-buttons .app-switch.app-on::before { background: var(--secondary); border-color: var(--secondary); }
.app-of { align-items: center; gap: .4rem .3rem; }
.app-of button { padding: 0 .5rem; }
.app-of span { font: 500 .84rem var(--display); color: var(--neutral-8); }
.app-photo svg, .app-photo canvas { display: block; width: 100%; height: auto; border-radius: var(--sheet); }
.app-photo canvas { touch-action: pan-y; cursor: grab; }
/* a picture in which a finger may go any way */
.app-free svg { touch-action: none; cursor: grab; }
"""
  result = drawCss() & result   # the library's rules first: the page's own may add to them

func filterRules(): string =
  ## The filter of the devlog (nbKindFilter): a radio button per kind, and what the page hides while one is on.
  result = """
.only { position: fixed; top: 0; left: 0; width: 1px; height: 1px; margin: 0; opacity: 0; pointer-events: none; }
label.kind { cursor: pointer; min-height: 1.9rem; padding: .1rem .7rem; border: 1px solid transparent; }
.kind.all { --kind: var(--ink); }
body:has(#only-all:checked) label[for="only-all"] { border-color: var(--ink); }
body:has(#only-all:focus-visible) label[for="only-all"] { outline: 2px solid var(--secondary); outline-offset: 2px; }
"""
  for kind in ["research", "plan", "build", "tooling", "performance", "side", "release"]:
    let on = "body:has(#only-" & kind & ":checked) "
    result.add on & ".note.post:not(." & kind & ") { display: none; }\n" &
      on & ".kind-tile:not(." & kind & ") { opacity: .18; }\n" &
      on & "label[for=\"only-" & kind & "\"] { border-color: var(--ink); }\n" &
      "body:has(#only-" & kind & ":focus-visible) label[for=\"only-" & kind & "\"] { outline: 2px solid var(--secondary); outline-offset: 2px; }\n"

const css* = fonts & tokens & marks & rules & lookRules & arrayRules() & filterRules()
  ## All the CSS of a page.

const wordmarkSvg* = """<svg viewBox="0 0 32 32" aria-hidden="true"><rect class="bead" x="3" y="3" width="12" height="12" rx="1.6"/><rect class="bead one" x="17" y="3" width="12" height="12" rx="1.6"/><rect class="bead" x="3" y="17" width="12" height="12" rx="1.6"/><rect class="bead" x="17" y="17" width="12" height="12" rx="1.6"/></svg>"""
  ## narry's mark: four tiles, a 2 by 2 array, one of them in the reference's purple. The
  ## header puts it before the name; its colours come from the tokens.

proc assetHref*(name, pageFile: string): string =
  ## The link from a page (its HTML file) to a file the pages share, `docs/assets/<name>`.
  relativePath(assetsDir / name, absolutePath(pageFile).parentDir).replace('\\', '/')

proc assetHref*(name, pageFile, content: string): string =
  ## The same for a file that changes with the site, such as `site.css`: the address ends with a mark made from the content. A browser keeps
  ## such a file for a while, and would put the one of yesterday under the page of today; with another address it asks for the new one.
  assetHref(name, pageFile) & "?v=" & toHex(hash(content)).toLowerAscii[^8 .. ^1]

proc siteCss*(pageFile: string): string =
  ## What a page puts in its head for its style: a link to `docs/assets/site.css` (written when
  ## it changed), relative to the page; with `-d:singleFile`, the CSS itself.
  when singleFile:
    "<style>\n" & css & "</style>"
  else:
    let file = assetsDir / "site.css"
    if not fileExists(file) or readFile(file) != css: writeFile(file, css)
    &"""<link rel="stylesheet" href="{assetHref("site.css", pageFile, css)}">"""

const tokenColours* = ["--paper", "--shade", "--line", "--muted", "--ink", "--surface",
  "--primary", "--primary-soft", "--primary-text", "--secondary", "--secondary-soft", "--secondary-text",
  "--warning", "--warning-soft", "--success", "--success-soft", "--success-text"]
  ## The tokens a page may name in a table colour, as `tint("--secondary")`.

func tint*(token: string): string =
  ## A token as a CSS colour, for tabelline's colour arguments: `style.fill(tint("--secondary-soft"))`.
  doAssert token in tokenColours, "not a token: " & token
  "var(" & token & ")"
