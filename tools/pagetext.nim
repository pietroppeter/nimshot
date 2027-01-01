## Writes the words of a built page as a reader meets them, for the fresh reader of a new post (`.claude/skills/fresh-reader/`).
##
##   nim r tools/pagetext.nim docs/devlog/<name>/index.html > page.txt
##
## Out go the header, the contents, the footer with the notebook, and the inside of drawings and closed folds, where a line says that
## there is one. A paragraph, a heading, a row of a table or a line of code is a line.
import std/[os, strutils]

const
  leftOut = ["script", "style", "head", "header", "footer", "nav", "svg", "button", "template"]
  startsLine = ["p", "h1", "h2", "h3", "h4", "li", "tr", "pre", "div", "figure", "figcaption", "blockquote", "section", "summary", "br", "table"]
  letters = {"&lt;": "<", "&gt;": ">", "&quot;": "\"", "&#39;": "'", "&nbsp;": " ", "&amp;": "&"}   # the ampersand last

proc afterElement(html, name: string, start: int): int =
  ## Where the text goes on after the element whose first tag is at `start`, with the ones of the same name inside it.
  var (depth, at) = (0, start)
  while at < html.len:
    let opens = html.find("<" & name, at)
    let closes = html.find("</" & name, at)
    if closes < 0: return html.len
    if opens >= 0 and opens < closes and name notin ["script", "style"]:
      if html[opens + name.len + 1] notin Letters: inc depth   # `<header` is not a `<head`
      at = opens + 1
    else:
      if html[closes + name.len + 2] notin Letters: dec depth
      at = html.find('>', closes) + 1
      if depth <= 0: return at
  html.len

proc pageText*(html: string): string =
  ## The words of the page.
  var at = max(html.find("<body"), 0)
  while at < html.len:
    if html[at] != '<':
      let next = html.find('<', at)
      let to = if next < 0: html.len else: next
      result.add html[at ..< to]
      at = to
      continue
    let ends = html.find('>', at)
    if ends < 0: break
    let tag = html[at + 1 ..< ends]
    let name = tag.strip(trailing = false, chars = {'/'}).split({' ', '\n', '/'})[0].toLowerAscii
    if not tag.startsWith("/") and (name in leftOut or name == "details"):
      let past = html.afterElement(name, at)
      if name == "svg" and past - at > 2000: result.add "\n[a drawing]\n"   # a smaller one is an icon
      elif name == "details" and "toc" notin tag:
        let (a, b) = (html.find("<summary", at), html.find("</summary>", at))
        if a in at ..< past and b in a ..< past: result.add "\n[a closed fold: " & pageText("<body>" & html[a ..< b]).strip & "]\n"
      at = past
      continue
    if name in startsLine: result.add "\n"
    if name in ["td", "th"] and tag.startsWith("/"): result.add " | "
    if name[0 .. 0] == "h" and name.len == 2 and not tag.startsWith("/"): result.add "\n# "
    at = ends + 1
  for (code, letter) in letters: result = result.replace(code, letter)

when isMainModule:
  if paramCount() != 1: quit "nim r tools/pagetext.nim docs/devlog/<name>/index.html"
  var blank = true
  for line in pageText(readFile(paramStr(1))).splitLines:
    let words = line.strip(leading = false)
    if words.strip.len > 0 or not blank: echo words
    blank = words.strip.len == 0
