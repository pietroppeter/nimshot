## The data the living pages share: the roadmap (`docs/data/roadmap.json`). Pages read it here,
## so the home page, the roadmap and the side quests always agree. The coverage map joins it with the reference
## (step `reference` of the roadmap).
import std/[algorithm, json, os, strutils, tables]
import blocks, pages
export pages

type
  Idea* = object
    ## What we know of an idea, and think of it: where it comes from, why it came up, what speaks for it and against it.
    on*, origin*, why*, good*, bad*: string   ## `why` is "" when nobody wrote it down
    part*: string       ## the part of the page Ideas it is in: library, site, or side for a side quest
  Step* = object
    ## A step of the roadmap: a well defined task that ships with an explainer.
    id*, kind*, title*, what*, post*, pr*: string
    gives*: string      ## what the step will give a reader, in a line, for the Roadmap while it is not done, or ""
    doneWhen*: string   ## the test the step must pass, or ""
    owner*: string      ## the thread that claimed the step, or ""
    needs*: seq[string] ## the steps of the phases that must be done first (a step's or a side quest's)
    beside*: string     ## a side quest with a post: the id of the phase it ran beside
    next*: int          ## a side quest: its place in the short list of the next ones, or 0
    status*: Status
    idea*: Idea         ## where the step comes from, for the page Ideas; `on` is "" for a step without it
  Stretch* = object
    ## A part of a phase whose steps can run at the same time, with the side quests beside them.
    title*, why*: string
    steps*, side*: seq[string]  ## the ids
  Phase* = object
    id*, title*, goal*: string
    was*: string        ## the title it had before, whose links must keep working, or ""
    gives*: string      ## what the phase gives a reader, in a line: for the phases at a glance
    steps*: seq[Step]
    outline*: bool      ## a phase that is only a goal for now: proposed, with no steps yet
    open*: seq[string]  ## the questions an outline leaves open
    order*: seq[Stretch]  ## the order of the work (`order` in roadmap.json), or none
  Milestone* = object
    ## A point where the library can prove something about itself: reached `after` a phase, by `proof`.
    id*, title*, after*, proof*: string
    reached*: string  ## the day it was reached, when its phase goes on after it; else it is reached when the phase is done

const dataDir = docsDir / "data"

const ideaParts = ["library", "site", "side"]

proc toIdea(s: JsonNode, part: string): Idea =
  ## The `idea` of a step, or of an entry of `ideas`. The text for it and the text against it are both asked for.
  let j = s{"idea"}
  if j == nil: return
  result = Idea(on: j{"on"}.getStr, origin: j{"from"}.getStr, why: j{"why"}.getStr, good: j{"good"}.getStr, bad: j{"bad"}.getStr,
                part: j{"part"}.getStr(part))
  for (name, text) in {"on": result.on, "from": result.origin, "good": result.good, "bad": result.bad}:
    doAssert text.len > 0, "roadmap.json: the idea of " & s["id"].getStr & " needs `" & name & "`"
  doAssert result.part in ideaParts, "roadmap.json: the idea of " & s["id"].getStr & ": part must be one of " & ideaParts.join(", ")

proc toPhase(p: JsonNode): Phase =
  result = Phase(id: p["id"].getStr, title: p["title"].getStr, goal: p{"goal"}.getStr, gives: p{"gives"}.getStr, was: p{"was"}.getStr,
                 outline: p{"outline"}.getBool)
  for q in p{"open"}.getElems: result.open.add q.getStr
  for s in p["steps"]:
    let kind = s{"kind"}.getStr("build")
    doAssert kind in postKinds, "roadmap.json: step " & s["id"].getStr & ": kind must be one of " & postKinds.join(", ")
    result.steps.add Step(id: s["id"].getStr, kind: kind, title: s["title"].getStr, what: s{"what"}.getStr, gives: s{"gives"}.getStr,
                          post: s{"post"}.getStr, pr: s{"pr"}.getStr, status: toStatus(s{"status"}.getStr),
                          doneWhen: s{"done_when"}.getStr, owner: s{"owner"}.getStr,
                          beside: s{"beside"}.getStr, next: s{"next"}.getInt)
    for n in s{"needs"}.getElems: result.steps[^1].needs.add n.getStr
    result.steps[^1].idea = toIdea(s, if kind == "side": "side" else: "library")
  for o in p{"order"}.getElems:
    result.order.add Stretch(title: o["title"].getStr, why: o{"why"}.getStr,
                             steps: o["steps"].to(seq[string]), side: o{"side"}.to(seq[string]))

proc loadRoadmap*(): seq[Phase] =
  let j = parseFile(dataDir / "roadmap.json")
  for p in j["phases"]: result.add toPhase(p)

proc loadAlong*(): Phase =
  ## The side quests (`along` in roadmap.json): steps beside the phases, never in their way.
  toPhase(parseFile(dataDir / "roadmap.json")["along"])

proc loadIdeas*(): seq[tuple[step: Step, phase: string]] =
  ## Every idea nobody has started, for the page Ideas, the newest first: the ones with no place on the roadmap yet (`ideas` in
  ## roadmap.json), the steps that wait in a phase and say where they come from (with the phase's id), and the side quests.
  let j = parseFile(dataDir / "roadmap.json")
  for s in j{"ideas"}.getElems:
    result.add (Step(id: s["id"].getStr, title: s["title"].getStr, what: s["what"].getStr, idea: toIdea(s, "library")), "")
    doAssert result[^1].step.idea.on.len > 0, "roadmap.json: " & s["id"].getStr & " needs its `idea`"
  for p in loadRoadmap():
    for s in p.steps:
      if s.status == stPlanned and s.idea.on.len > 0: result.add (s, p.id)
  for s in loadAlong().steps:
    if s.status != stPlanned: continue
    doAssert s.idea.on.len > 0, "roadmap.json: the side quest " & s.id & " needs its `idea`: on, from, why, good and bad"
    result.add (s, "")
  result.sort(proc (a, b: tuple[step: Step, phase: string]): int = cmp(b.step.idea.on, a.step.idea.on))

proc loadGoneQuests*(): seq[tuple[step: Step, reason, on: string]] =
  ## The side quests that a clean-up took off the roadmap (docs/data/side_quests_gone.json): merged into another, or dropped.
  let j = parseFile(dataDir / "side_quests_gone.json")
  var titles: Table[string, string]
  for s in loadAlong().steps: titles[s.id] = s.title
  let steps = toPhase(%*{"id": "", "title": "", "steps": j["steps"]}).steps
  for k, s in steps:
    let o = j["steps"][k]
    doAssert s.id notin titles, "side_quests_gone.json: " & s.id & " is on the roadmap too"
    let into = o{"into"}.getStr
    doAssert into.len == 0 or into in titles, "side_quests_gone.json: " & s.id & " is merged into " & into & ", which is not on the roadmap"
    result.add (s, (if into.len > 0: "Merged into **" & titles[into] & "**." else: o["why"].getStr), o["on"].getStr)

proc postPhases*(): Table[string, string] =
  ## The phase of every post, by its slug: the one its step belongs to on the roadmap or, for a side
  ## quest, the one it ran beside (`beside` in roadmap.json).
  let phases = loadRoadmap()
  for p in phases:
    for s in p.steps:
      if s.post.len > 0: result[s.post] = p.id
  for s in loadAlong().steps:
    if s.post.len == 0: continue
    var known = false
    for p in phases: known = known or p.id == s.beside
    doAssert known, "roadmap.json: " & s.id & " has a post, so it needs `beside`: the id of the phase it ran beside"
    result[s.post] = s.beside


proc loadMilestones*(): seq[Milestone] =
  ## The milestones of the roadmap (`milestones` in roadmap.json), or none.
  let j = parseFile(dataDir / "roadmap.json")
  for m in j{"milestones"}.getElems:
    result.add Milestone(id: m["id"].getStr, title: m["title"].getStr, after: m{"after"}.getStr, proof: m{"proof"}.getStr, reached: m{"reached"}.getStr)

func done*(p: Phase): int =
  ## How many steps of the phase are done.
  for s in p.steps:
    if s.status == stDone: inc result

func status*(p: Phase): Status =
  ## Done when every step is, planned while the phase is an outline or nothing in it has begun.
  if p.outline: return stPlanned
  if p.steps.len > 0 and p.done == p.steps.len: return stDone
  for s in p.steps:
    if s.status != stPlanned: return stStarted
  stPlanned

proc atAGlance*(phases: seq[Phase], roadmap = "", sideQuests = "", unfold = false): seq[PhaseTile] =
  ## The phases for `nbPhases`, each linked to its section of the roadmap page (`roadmap` is the way there);
  ## with `unfold`, each has its posts too, as the devlog counts them (`postPhases`), and its steps that are not done.
  ## A tile has the kind of the step's post, as in the devlog: a step planned as `build` may end in a post on `performance`.
  ## Not when the post is a side quest: a step of a phase was planned, and the side quests are counted beside them.
  ## A side quest gets its phase when it is done (`beside`). Until then it is shown in the phase under way when it is
  ## under way too, or on the short list (`next`), in that order; the others are ideas, and with `sideQuests`, the way
  ## to their page, that phase says how many there are.
  let posts = devlogPosts()
  var written: Table[string, string]
  for post in posts:
    if post.kind != "side": written[post.slug] = post.kind
  let phaseOf = if unfold: postPhases() else: initTable[string, string]()
  let along = loadAlong().steps
  var underWay = ""     # the first phase that has begun and is not done
  for p in phases:
    if underWay.len == 0 and p.status == stStarted: underWay = p.id
  var coming: seq[Step]
  var ideas = 0
  for quest in along:
    if quest.status == stPlanned and quest.next == 0: inc ideas
    elif quest.status != stDone: coming.add quest
  coming.sort(proc (a, b: Step): int = cmp((a.status == stPlanned, a.next), (b.status == stPlanned, b.next)))
  for p in phases:
    doAssert p.gives.len > 0, "roadmap.json: phase " & p.id & " needs `gives`: what it gives a reader, in a line"
    var tile = PhaseTile(title: p.title, gives: p.gives, status: p.status,
                         href: roadmap & "#" & slugify("Phase " & p.id & ": " & p.title))
    for quest in along:
      if quest.status == stDone and quest.beside == p.id: tile.quests.add (stDone, quest.post, quest.title, "")
    if p.id == underWay:
      for quest in coming: tile.quests.add (quest.status, "", quest.title, quest.gives)
      if sideQuests.len > 0 and ideas > 0: tile.ideas = ($ideas & " more ideas for side quests", sideQuests)
    for s in p.steps:
      tile.steps.add (written.getOrDefault(s.post, s.kind), s.status, s.post, s.title, s.gives)
      if s.status == stStarted: tile.now.add s.title
    for i in countdown(posts.high, 0):   # they come newest first; a phase is told from its start
      let post = posts[i]
      if phaseOf.getOrDefault(post.slug) == p.id: tile.posts.add (post.slug, post.title, post.lede, post.kind, post.reference)
    tile.unfolds = unfold and (tile.posts.len > 0 or p.done < p.steps.len)
    result.add tile
