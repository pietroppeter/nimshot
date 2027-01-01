## Whose site this is: the name of the library, where it lives, what it is measured against, and what its framework pages say about it. The rest of the
## site's framework (blocks, look, roadmap, decisions, human decisions, devlog, checks) names no library: it came from narry
## (https://github.com/pietroppeter/narry) at commit d828282725f550dd2e5a8dc0915cd57cd54546b1, by its `tools/stage.nim`.
import std/strutils

const
  libraryName* = "nimshot"
  libraryOwner* = "pietroppeter"
  repoUrl* = "https://github.com/" & libraryOwner & "/" & libraryName
  siteUrl* = "https://" & libraryOwner & ".github.io/" & libraryName & "/"
  rawUrl* = "https://raw.githubusercontent.com/" & libraryOwner & "/" & libraryName & "/main/"
  mediaUrl* = "https://" & libraryOwner & ".github.io/" & libraryName & "-media/"
    ## where the films, GIFs and heavy pictures are: another repository, whose files docs/data/media.json lists
  reviewHelpUrl* = "https://pietroppeter.github.io/narry/review-a-page/"
    ## the page that explains Bubble Star, with which a reader comments on a page; the small window behind its ? links there
  plausibleSite* = ""
    ## the site's name on Plausible (https://plausible.io), such as "pietroppeter.github.io/nimshot", which then counts the visits to every page; "" counts nothing
  plausibleScript* = ""
    ## its script, which Plausible makes for each site (Site settings, General, Site installation)
  plausibleShared* = ""
    ## the shared link of its dashboard, for a page with `nbVisitors`
  libraryIcon* = "🎬"      ## the icon in a browser's tab: one emoji
  libraryWhat* = "Films for Bloodshot, written in Nim, Python and TypeScript."      ## what it is, in a sentence

# ---- what it is measured against

type Pin* = object
  ## `reference/PIN`, read when the pages are compiled: a new pin is one file to change.
  nim*, bloodshot*, bloodshotDate*, blood*, quickjs*, quickjsVersion*, nimpy*: string

proc readPin(text: string): Pin =
  for line in text.splitLines:
    let kv = line.split('=', maxsplit = 1)
    if line.startsWith("#") or kv.len != 2: continue
    case kv[0]
    of "NIM": result.nim = kv[1]
    of "BLOODSHOT": result.bloodshot = kv[1]
    of "BLOODSHOT_DATE": result.bloodshotDate = kv[1]
    of "BLOOD": result.blood = kv[1]
    of "QUICKJS": result.quickjs = kv[1]
    of "QUICKJS_VERSION": result.quickjsVersion = kv[1]
    of "NIMPY": result.nimpy = kv[1]
    else: discard

const pin* = readPin(staticRead("../reference/PIN"))

const bloodshotUrl* = "https://github.com/anomalyco/bloodshot"

func shortBloodshot*(p: Pin): string = p.bloodshot[0 ..< min(7, p.bloodshot.len)]

const
  measuredAgainst* = "Built with Nim " & pin.nim & "; films played by [Bloodshot](" & bloodshotUrl & "/tree/" & pin.bloodshot &
    ") at `" & pin.shortBloodshot & "` (" & pin.bloodshotDate & ", Blood " & pin.blood & ")."
    ## the first line of every page's footer, in Markdown
  whoMakesIt* = libraryName & " is an independent experiment by Pietro Peterlongo with Claude, not affiliated with Anomaly or Bloodshot."
    ## the second: name the projects it could be taken to belong to, and say that it does not

# ---- what the framework pages say about this library alone

const
  decisionDomains* = ["The design of the library", "Bloodshot", "How we work"]
    ## What a decision is about, in the order the page Decisions shows them. A new domain is added here.
  decisionDomainNotes* = ["", "", ""]
    ## a line under the heading of a domain, or ""
  decisionsNote* = ""
    ## the end of that page's first paragraph
  humanDecisionsNote* = ""
    ## where the log of the human decisions came from
  humanDecisionsKept* = "Each thread records the decisions it hears. The post that ends a phase lists and reviews the decisions of that phase."
    ## how that log is kept
