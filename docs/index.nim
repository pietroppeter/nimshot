## The home page, docs/index.html: what the library is, where it stands, and where to go. While the library is built it helps people follow
## along; when there is something to use, it turns to the people who use it.
import nimib
import blocks, site

let posts = devlogPosts()

nbInit
nb.doc.filename = docsDir / "index.html"
nb.usePage(section = "Home", title = libraryName, description = libraryName & ": " & libraryWhat)
nb.builtWith("docs/phases_app.nim")

nbTitle "", libraryIcon & " " & libraryName, libraryWhat

nbText: """
## Where it stands

The work goes in phases, and each gives the library something. A small tile is a step, in the
colour its post has in the [devlog](devlog/): full when done, half full while it is built, an outline before.
Press a phase to unfold its posts and the steps still to do, and a row for what it is about.
"""

nbPhases loadRoadmap().atAGlance("roadmap/", "side-quests/", unfold = true)
nbAppScript "phases_app.nim"

nbText: """
The [roadmap](roadmap/) says what each step does and when it is done.

## Where to go
"""

template cardsOf(groupName: string) =
  nbText: "### " & groupName
  nbCards "the pages of the group " & groupName:
    for p in sitePages:
      if p.group == groupName:
        nbCard(p.title, p.href, "", p.kind):
          nbText p.what

cardsOf "Follow the work"
cardsOf "How it is made"

nbText: "## Latest posts"
nbCards "the latest posts":
  for i, p in posts:
    if i >= 3: break
    nbPostCard(p, "devlog/")
nbText "**[More posts →](devlog/#the-posts-newest-first)**"
nbSave
