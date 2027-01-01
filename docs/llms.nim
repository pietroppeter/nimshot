## `docs/llms.txt`, a small map of the site in Markdown for coding agents, written when the site is built (the llms.txt proposal,
## version 2.1). Not a page. The pages come from `sitePages` and the posts from their first lines; what is written by hand is
## `toKnow`: a pull request that changes what it says changes it. `nim r tools/agentfiles.nim` (in CI) checks the result.
import std/[strformat, strutils]
import blocks, site

const toKnow = """
- A program starts with `import nimshot`.
"""
  ## the few things a user's agent must know first

var text = &"""# {libraryName}

> {libraryWhat}

Base URL: {siteUrl}

The links of this file are relative to the file itself.

{toKnow.strip}

- [The working rules]({rawUrl}AGENTS.md): AGENTS.md, for a coding agent that changes the repository
"""
var group = ""
for p in sitePages:
  if p.group != group:
    group = p.group
    text.add &"\n## {group}\n\n"
  text.add &"- [{p.title}]({p.href}): {p.what}\n"
text.add "\n## Optional\n\nThe dated posts, newest first: each step explained. Pages in HTML.\n\n"
for p in devlogPosts():
  text.add &"- [{p.title}](devlog/{p.slug}/): {p.reference}, {p.date}. {p.lede}\n"
writeFile(docsDir / "llms.txt", text)
