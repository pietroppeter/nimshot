## The roadmap, docs/roadmap/index.html: the phases of the work and their steps, with their
## status. Kept up to date: the data is docs/data/roadmap.json, changed in the pull request
## that starts, ships or replans a step.
import std/[sequtils, strformat, strutils, tables]
import nimib
import tabelline, tabelline/nimib
import blocks, site

let phases = loadRoadmap()
let milestones = loadMilestones()
let along = loadAlong()
let posts = devlogPosts()

# every step and side quest by its id: the order of a phase and what a step waits for name them
var byId: Table[string, Step]
for phase in phases & @[along]:
  for s in phase.steps: byId[s.id] = s

# what waits for what is enforced: a step does not start before the ones it needs, and needs none of a later phase
block:
  var place: Table[string, int]
  for i, phase in phases:
    for s in phase.steps: place[s.id] = i
  for i, phase in phases & @[along]:
    for s in phase.steps:
      for n in s.needs:
        doAssert n in byId, "roadmap.json: " & s.id & " needs " & n & ", which is not a step"
        doAssert s.status == stPlanned or byId[n].status == stDone, "roadmap.json: " & s.id & " is started or done, and it needs " & n & ", which is not done"
        doAssert place.getOrDefault(n, -1) <= i, "roadmap.json: " & s.id & " needs " & n & ", which is in a later phase"

proc waiting(phase: Phase): tuple[diagram: string, free: seq[string]] =
  ## The steps of a phase that are not done, as Mermaid text with an arrow from each to the ones that need it, and the titles of those that no arrow touches.
  let left = phase.steps.filterIt(it.status != stDone)
  var arrows = ""
  var touched: seq[string]
  for s in left:
    for n in s.needs:
      if left.anyIt(it.id == n):
        arrows.add "  " & n & " --> " & s.id & "\n"
        touched.add [n, s.id]
  if arrows.len == 0: return ("", @[])
  result.diagram = "flowchart LR\n"      # few steps wait in a row and many side by side: it fits a phone this way
  for s in left:
    if s.id in touched: result.diagram.add "  " & s.id & "[\"" & s.id.replace("-", " ") & "\"]\n"
    else: result.free.add s.title
  result.diagram.add arrows

proc hasPost(slug: string): bool =
  for p in posts:
    if p.slug == slug: return true

# where the guidelines of the side quests are, and the ideas that wait: a young library has them on the page Side quests itself
var guidelines = "../side-quests/"
var ideas = ""     # the page Ideas, when the site has one
for p in sitePages:
  if p.href == "about-side-quests/": guidelines = "../" & p.href
  if p.href == "ideas/": ideas = "../" & p.href

nbInit
nb.doc.filename = docsDir / "roadmap" / "index.html"
nb.usePage(section = "Roadmap", title = "Roadmap · " & libraryName, homeHref = "../",
           description = "The phases of building " & libraryName & ", their steps, their owners and where each stands.")

nb.builtWith("docs/phases_app.nim")

nbTitle "", "The roadmap", """
The work goes in phases, each a list of steps. A step is a well defined task, small enough to
verify, and it ships with a [devlog](../devlog/) post. The plan is revised after every step.
The phase under way and at least the one after it have their steps. The later ones are outlines: where the road goes, and the steps that already wait there. Each phase opens with a step whose article discusses the plan, and ends with a step for its milestone.
"""

nbToc

proc phaseStatus(id: string): Status =
  for p in phases:
    if p.id == id: return p.status

nbText: """
## The phases at a glance

A small tile is a step, in the
colour its post has in the [devlog](../devlog/): full when done, half full while it is built, an outline before. The side quests that ran beside a phase have a row of their own, and in the phase under way also the ones that come next.
Press a phase to unfold its posts and the steps still to do, and a row for what it is about.
"""

nbPhases phases.atAGlance(sideQuests = (if ideas.len > 0: ideas & "#side-quests" else: guidelines), unfold = true), "../devlog/"
nbAppScript "phases_app.nim"

if milestones.len > 0:
  nbText: """
## Milestones

A milestone is a point where the library can prove something about itself against the reference.
Each is reached at the end of a phase.
"""
  block:
    type Row = object
      milestone, phase, status: string
    var rows: seq[Row]
    for m in milestones:
      rows.add Row(milestone: &"**{m.id} · {m.title}**<br>{m.proof}", phase: m.after, status: status(if m.reached.len > 0: stDone else: phaseStatus(m.after)))
    let t = tabella(rows):
      colsLabel {"milestone": "milestone, and its proof", "phase": "after phase"}
      fmtMarkdown "milestone"
      fmtPassthrough "status", escape = false
      colsWidth {"phase": "4.5em", "status": "5.5em"}
      optCssTheme()
    nbTable t

for phase in phases & @[along]:
  if phase.was.len > 0: nbOldAnchor "Phase " & phase.id & ": " & phase.was
  if phase.id == along.id:
    nbText: &"## {phase.title}\n\n{phase.goal} The guidelines are [on a page of their own]({guidelines}).\n\n{phase.done} of {phase.steps.len} done.\n"
  elif phase.outline:
    # a phase that is only an outline: its goal, what it leaves open, and the steps moved to it, if any
    var text = &"## Phase {phase.id}: {phase.title}\n\n{phase.goal}\n\n"
    if phase.open.len > 0:
      text.add "Open:\n\n"
      for q in phase.open: text.add &"- {q}\n"
    if ideas.len > 0: text.add &"\nWhat could be done and has no place here yet is on the page [Ideas]({ideas}).\n"
    nbText: text
    nbNote("A goal, and the questions it leaves open. The outline is looked at again whenever the roadmap is. A step listed here was planned earlier and moved to this phase: it waits for the phase to start.", nkInfo, "An outline")
    if phase.steps.len == 0: continue
    nbText: "Already planned for this phase:\n"
  else:
    var text = &"## Phase {phase.id}: {phase.title}\n\n{phase.goal}\n\n{phase.done} of {phase.steps.len} steps done.\n"
    if phase.open.len > 0:
      # what the phase has not settled yet: each question belongs to one of its steps
      text.add "\nOpen:\n\n"
      for q in phase.open: text.add &"- {q}\n"
    nbText: text
  if phase.order.len > 0:
    # the order of the work: every step of the phase is in one stretch, and in one only
    var placed: seq[string]
    var text = "### The order of phase " & phase.id & "\n\nThe steps of a stretch can run at the same time, and the side quests run beside them: a stretch does not wait for its side quests.\n\n"
    for i, stretch in phase.order:
      proc names(ids: seq[string]): string =
        var parts: seq[string]
        for id in ids:
          doAssert id in byId, "roadmap.json: the order of phase " & phase.id & " names " & id & ", which is not a step"
          let s = byId[id]
          var notes: seq[string]
          if s.kind != "side": notes.add s.kind
          if s.status != stPlanned: notes.add (if s.status == stDone: "done" else: "started")
          parts.add s.title & (if notes.len > 0: " (" & notes.join(", ") & ")" else: "")
        parts.join("; ")
      placed.add stretch.steps
      text.add &"{i + 1}. **{stretch.title}.** {names(stretch.steps)}."
      if stretch.side.len > 0: text.add &" *Beside them:* {names(stretch.side)}."
      text.add &" {stretch.why}\n"
    for s in phase.steps:
      doAssert sequtils.count(placed, s.id) == 1, "roadmap.json: step " & s.id & " must be once in the order of phase " & phase.id
    nbText: text
    let (diagram, free) = waiting(phase)
    if diagram.len > 0:
      nbMermaid(diagram, "**What waits for what**, among the steps that are not done: an arrow goes from a step to the one that needs it." &
                (if free.len > 0: " Not here, because they wait for nothing and nothing waits for them: " & free.join("; ") & "." else: ""))
    nbText: "### The steps of phase " & phase.id & "\n"
  block:
    type Row = object
      step, kind, status: string
    var rows: seq[Row]
    for s in phase.steps:
      let title = (if s.post.len > 0 and hasPost(s.post): &"[**{s.title}**](../devlog/{s.post}/)" else: &"**{s.title}**") & &" · `{s.id}`"
      let pr = if s.pr.len > 0: &" ([#{s.pr}]({repoUrl}/pull/{s.pr}))" else: ""
      let doneWhen = if s.doneWhen.len > 0: &"<br>*Done when:* {s.doneWhen}" else: ""
      let owner = if s.owner.len > 0: &"<br>*Thread:* {s.owner}" else: ""
      var waits: seq[string]
      for n in s.needs:
        if byId[n].status != stDone: waits.add byId[n].title
      # the side quests page says what a side quest waits for
      let after = if waits.len > 0 and s.status == stPlanned and phase.id != along.id: "<br>*Waits for:* " & waits.join("; ") else: ""
      rows.add Row(step: &"{title}{pr}<br>{s.what}{doneWhen}{after}{owner}", kind: kindTag(s.kind), status: status(s.status))
    let t = tabella(rows):
      colsLabel {"step": "step, and what it does"}
      fmtMarkdown "step"
      fmtPassthrough "kind", escape = false
      fmtPassthrough "status", escape = false
      colsWidth {"kind": "7em", "status": "5.5em"}
      optCssTheme()
    nbTable t

nbText: """
## How the roadmap changes

- A step starts: its status becomes `started` in `docs/data/roadmap.json`, in the first pull
  request of the step.
- A step ships: `done`, with the slug of its post and the number of its pull request.
- A thread claims a step by writing its title as the step's `owner` (and `started`), in a small pull request merged
  before it starts, so no step is done twice. *Done when* is the test the step must pass.
- A side quest is a step added to *Along the way* and claimed there like any other; it never
  holds up a step of a phase.
- **The roadmap is looked at again from time to time** (Pietro's rule, 24 December 2026): when
  a milestone is reached, when a phase nears its end, and about every ten merged steps. The
  thread that does it asks of every planned step and every outline whether it is still worth
  doing, still in the right place and still the right size, changes what is not, and says in
  its pull request what changed and why. A change of goal goes to Pietro first.
- **What waits for what is checked.** A step that needs another says so (`needs`), and the drawing under the order of a phase is made from that. This page does not
  build when a step is started or done before one it needs, or needs one of a later phase.
- **A phase opens with a step for its plan** (decision 0050). Its article discusses what the
  phase will do and why: the steps, their order, the research before the build steps it
  informs, and the side quests beside them. The order is `order` in the phase's data. A step
  added while the phase runs is put in it too: the page does not build otherwise.
- **A phase ends with a step for its milestone** (decision 0042).
  Its post shows the milestone reached, looks back at the phase and at what to do better,
  and looks at the split into phases as a whole (decision 0043).
- A step of a later phase that is done early moves to the phase it was done in, and the later
  phase says what is left of its goal. Only the research a phase starts from stays with it.
- The plan changes: steps are added, split or dropped here, and the post of the step that
  caused the change says why.
"""

nbSave
