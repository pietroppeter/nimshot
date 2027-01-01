## Side quests, docs/side-quests/index.html: what a side quest is here, and the ones planned. Kept up to date: a pull request that
## learns something about side quests changes the guidelines.
import std/[strformat, strutils]
import nimib
import blocks, site

let along = loadAlong()

nbInit
nb.doc.filename = docsDir / "side-quests" / "index.html"
nb.usePage(section = "Side quests", title = "Side quests · " & libraryName, homeHref = "../",
           description = "Playful and historical detours beside the roadmap of " & libraryName & ".")

nbTitle "", "Side quests", """
A side quest is a post that uses what is built so far for something interesting and playful, or that tells a piece of the history of
the subject. It runs beside the phases and never holds up a step.
"""
nbToc

nbText: """
## Guidelines

1. **When.** Once building has started, after a milestone or about every five build steps, one thread takes one.
2. **It is a step** in *Along the way* (`along` in `docs/data/roadmap.json`), claimed there first.
3. **It adds nothing to `src/`.** What it needs and the library lacks is a toy in the post's own data folder, and says so.
4. **Something to press or to look at**, explained from scratch, that works on a phone.
5. **It teaches.** It ends with what it taught the library: a rule, a step, a faster loop, or plainly nothing.
6. **One new quest at most.** A finished quest proposes one only if it is better than one already planned. The list is cleaned up
   when a phase opens and when it ends: alike quests are merged, answered ones dropped, and what leaves keeps its reason in
   `docs/data/side_quests_gone.json`.
"""

proc listed(done: bool): string =
  for s in along.steps:
    if (s.status == stDone) == done:
      result.add (if done: &"- [**{s.title}**](../devlog/{s.post}/). {s.gives}\n" else: &"- **{s.title}** · `{s.id}`. {s.what}\n")

nbText: "## Planned\n\n" & (if listed(false).len > 0: listed(false) else: "None yet.\n")
if listed(true).len > 0: nbText: "## Done\n\n" & listed(true)
let gone = loadGoneQuests()
if gone.len > 0:
  var text = "## Taken off the list\n\n"
  for g in gone: text.add &"- **{g.step.title}** ({g.on}). {g.reason}\n"
  nbText: text
nbSave
