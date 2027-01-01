## The living pages of the site: a line here gives a page its card on the home page and its line in `llms.txt`, so the two cannot disagree.
import blocks

type
  SitePage* = object
    ## A living page of the site.
    group*: string      ## the question a reader brings: Follow the work, How it is made (and, when there is something to use, Use it)
    title*, href*, what*: string
    kind*: NoteKind     ## the colour of its card

const sitePages* = [
  SitePage(group: "Follow the work", title: "Devlog", href: "devlog/", kind: nkReference,
           what: "Every step, explained: research, the library itself, tooling, performance and side quests."),
  SitePage(group: "Follow the work", title: "Roadmap", href: "roadmap/", kind: nkReference,
           what: "The phases, their steps, who is working on each and when each is done."),
  SitePage(group: "Follow the work", title: "Side quests", href: "side-quests/", kind: nkWarning,
           what: "Playful and historical detours beside the roadmap: the guidelines, and the ones planned."),
  SitePage(group: "Follow the work", title: "Changelog", href: "changelog/", kind: nkReference,
           what: "Every change, release by release: what is new for a program, and every pull request, with a search."),
  SitePage(group: "How it is made", title: "Decisions", href: "decisions/", kind: nkDone,
           what: "Every choice a later session could make another way, short and dated."),
  SitePage(group: "How it is made", title: "Human decisions", href: "human-decisions/", kind: nkDone,
           what: "What Pietro decided while agents built the library: each decision in two lines, with its kind and how much weight it had."),
  SitePage(group: "How it is made", title: "The look", href: "look/", kind: nkDone,
           what: "The colours, the typefaces and every piece the pages are made of, each at work."),
  SitePage(group: "How it is made", title: "Working rules", href: "agents/", kind: nkDone,
           what: "The working rules of the repository, as the coding agents that build the library read them."),
]
  ## The living pages, in the order of the home page. A new living page adds its line here.
