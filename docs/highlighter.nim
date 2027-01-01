## The colours of code that a page shows: a small highlighter for many languages, with the classes of nimib's own for Nim. It needs nothing
## but the standard library, so a program in a page can use it too (`playground/pyeditor.nim`).
import std/strutils

func esc*(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"), ("\"", "&quot;"))

type Lang = object
  names: seq[string]       ## the tags of a fence
  keywords, literals: seq[string]
  comments: seq[string]    ## what starts a comment that runs to the end of the line
  types: bool              ## Capitalised words are types (or constructors)
  atSign: bool             ## @words are meta (attributes, decorators, module attributes)

const langs = [
  Lang(names: @["rust", "rs"], comments: @["//"], types: true,
       keywords: @["as", "async", "await", "break", "const", "continue", "crate", "dyn", "else", "enum", "extern",
                   "fn", "for", "if", "impl", "in", "let", "loop", "match", "mod", "move", "mut", "pub", "ref",
                   "return", "self", "Self", "static", "struct", "super", "trait", "type", "unsafe", "use",
                   "where", "while"],
       literals: @["true", "false", "None", "Some", "Ok", "Err"]),
  Lang(names: @["wgsl"], comments: @["//"], atSign: true,
       keywords: @["const", "else", "fn", "for", "if", "let", "return", "struct", "var", "while"],
       literals: @["true", "false"]),
  Lang(names: @["js", "javascript", "ts", "typescript", "mjs"], comments: @["//"],
       keywords: @["async", "await", "break", "case", "catch", "class", "const", "continue", "default", "else",
                   "export", "extends", "for", "from", "function", "if", "import", "in", "instanceof", "let",
                   "new", "of", "return", "static", "switch", "this", "throw", "try", "typeof", "var", "while", "yield",
                   "interface", "type", "enum", "readonly", "as", "implements", "private", "public", "keyof"],
       literals: @["true", "false", "null", "undefined", "Infinity", "NaN"]),
  Lang(names: @["mermaid", "mmd"], comments: @["%%"],
       keywords: @["flowchart", "graph", "subgraph", "end", "pie", "title", "showData", "sequenceDiagram",
                   "participant", "actor", "classDiagram", "stateDiagram", "stateDiagram-v2", "erDiagram",
                   "gantt", "section", "timeline", "mindmap", "gitGraph", "journey", "quadrantChart", "xychart-beta",
                   "sankey-beta", "packet-beta", "block-beta", "architecture-beta", "kanban", "radar-beta",
                   "treemap-beta", "requirementDiagram", "C4Context", "accTitle", "accDescr", "classDef", "class",
                   "style", "linkStyle", "click", "direction", "note", "loop", "alt", "else", "opt", "par"],
       literals: @["TB", "TD", "BT", "LR", "RL"]),
  Lang(names: @["python", "py"], comments: @["#"], atSign: true,
       keywords: @["and", "as", "assert", "break", "class", "continue", "def", "del", "elif", "else", "except",
                   "finally", "for", "from", "global", "if", "import", "in", "is", "lambda", "not", "or", "pass",
                   "raise", "return", "try", "while", "with", "yield"],
       literals: @["True", "False", "None"]),
  Lang(names: @["sh", "bash", "shell", "console"], comments: @["#"],
       keywords: @["if", "then", "else", "elif", "fi", "for", "in", "do", "done", "while", "case", "esac",
                   "function", "export", "set", "cd"]),
  Lang(names: @["toml", "yaml", "yml"], comments: @["#"], literals: @["true", "false", "null"]),
  Lang(names: @["json"], literals: @["true", "false", "null"]),
  Lang(names: @["julia", "jl"], comments: @["#"], types: true,
       keywords: @["struct", "mutable", "function", "end", "for", "in", "if", "else", "return", "abstract", "type", "where"],
       literals: @["true", "false", "nothing"]),
  Lang(names: @["cpp", "c++"], comments: @["//"], types: true,
       keywords: @["auto", "const", "for", "if", "else", "return", "template", "class", "struct", "using", "namespace",
                   "int", "double", "float", "void"],
       literals: @["true", "false", "nullptr"]),
  Lang(names: @["fortran", "f90"], comments: @["!"],
       keywords: @["program", "end", "real", "integer", "dimension", "allocatable", "do", "if", "then", "else", "print",
                   "implicit", "none", "subroutine", "function", "intent", "in", "out"]),
  Lang(names: @["r"], comments: @["#"],
       keywords: @["function", "if", "else", "for", "in", "return"], literals: @["TRUE", "FALSE", "NULL", "NA"]),
  Lang(names: @["c", "h"], comments: @["//"],
       keywords: @["break", "case", "const", "continue", "default", "do", "else", "enum", "extern", "for", "goto",
                   "if", "return", "sizeof", "static", "struct", "switch", "typedef", "union", "while",
                   "int", "char", "void", "long", "short", "unsigned", "float", "double"],
       literals: @["NULL", "true", "false"]),
]

func langOf(name: string): int =
  for i, l in langs:
    if name in l.names: return i
  -1

func highlightOther*(code, lang: string): string

func highlightHtml(code: string): string =
  ## A page in HTML: the names of the tags, the attributes, their values, the comments; and what stands in a `script`, in its own language
  ## (`type="py"` is PyScript's).
  func span(cls, s: string): string = "<span class=\"hljs-" & cls & "\">" & esc(s) & "</span>"
  const nameChars = {'a'..'z', 'A'..'Z', '0'..'9', '-', '_', ':'}
  var i = 0
  while i < code.len:
    if code.continuesWith("<!--", i):
      let close = code.find("-->", i)
      let j = if close < 0: code.len else: close + 3
      result.add span("comment", code[i ..< j]); i = j
    elif code[i] == '<' and i + 1 < code.len and code[i + 1] in Letters + {'/', '!'}:
      var j = i + 2
      while j < code.len and code[j] in nameChars: inc j
      let tag = code[i ..< j]
      let isScript = tag[1 .. ^1] == "script"
      result.add span("keyword", tag); i = j
      var inside = "js"
      while i < code.len and code[i] != '>':
        j = i
        if code[i] in {'"', '\''}:
          let close = code.find(code[i], i + 1)
          j = if close < 0: code.len else: close + 1
          result.add span("string", code[i ..< j])
        elif code[i] in nameChars:
          while j < code.len and code[j] in nameChars: inc j
          result.add span("built_in", code[i ..< j])
        else:
          inc j
          result.add esc(code[i ..< j])
        if isScript and code[i ..< j] in ["\"py\"", "\"mpy\""]: inside = "python"
        i = j
      if i < code.len:
        result.add span("keyword", ">"); inc i
      if isScript:
        let close = code.find("</script", i)
        let to = if close < 0: code.len else: close
        result.add highlightOther(code[i ..< to], inside); i = to
    else:
      result.add esc($code[i]); inc i

func highlightOther*(code, lang: string): string =
  ## A small highlighter for the code that pages show but do not run: keywords, literals,
  ## strings, numbers, comments, types and function calls, with the classes of the Nim code.
  ## An unknown language is shown plain.
  if lang == "html": return highlightHtml(code)
  let li = langOf(lang)
  if li < 0: return esc(code)
  let l = langs[li]
  func span(cls, s: string): string = "<span class=\"hljs-" & cls & "\">" & esc(s) & "</span>"
  const wordStart = {'a'..'z', 'A'..'Z', '_'}
  const wordChars = wordStart + {'0'..'9'}
  var i = 0
  while i < code.len:
    let c = code[i]
    var isComment = false
    for m in l.comments:
      # a shell `#` is a comment only at the start of a word: `$#` and `a#b` are not
      if code.continuesWith(m, i) and (m != "#" or i == 0 or code[i - 1] in {' ', '\t', '\n'}): isComment = true
    if isComment:
      var j = i
      while j < code.len and code[j] != '\n': inc j
      result.add span("comment", code[i ..< j]); i = j
    elif l.names[0] == "python" and (code.continuesWith("\"\"\"", i) or code.continuesWith("\'\'\'", i)):
      let close = code.find(code[i .. i + 2], i + 3)
      let j = if close < 0: code.len else: close + 3
      result.add span("string", code[i ..< j]); i = j
    elif c == '"' or (c == '\'' and l.names[0] in ["js", "python", "sh", "toml"]):
      var j = i + 1
      while j < code.len and code[j] != c and (code[j] != '\n' or c == '"' and l.names[0] in ["rust"]):
        if code[j] == '\\': inc j
        inc j
      j = min(j + 1, code.len)
      result.add span("string", code[i ..< j]); i = j
    elif c in {'0'..'9'} and (i == 0 or code[i - 1] notin wordChars):
      var j = i
      while j < code.len and (code[j] in {'0'..'9', '_', 'x', 'o', 'b', 'e', 'a'..'f', 'A'..'F'} or
          (code[j] == '.' and j + 1 < code.len and code[j + 1] in {'0'..'9'})): inc j
      result.add span("number", code[i ..< j]); i = j
    elif c == '@' and l.atSign and i + 1 < code.len and code[i + 1] in wordStart:
      var j = i + 1
      while j < code.len and code[j] in wordChars: inc j
      result.add span("meta", code[i ..< j]); i = j
    elif c in wordStart:
      var j = i
      while j < code.len and code[j] in wordChars: inc j
      let w = code[i ..< j]
      if w in l.keywords: result.add span("keyword", w)
      elif w in l.literals: result.add span("literal", w)
      elif l.names[0] in ["toml"] and (code.continuesWith(":", j) or code.continuesWith(" =", j) or code.continuesWith("=", j)):
        result.add span("keyword", w)
      elif l.types and w[0] in {'A'..'Z'}: result.add span("type", w)
      elif j < code.len and code[j] == '(': result.add span("built_in", w)
      else: result.add esc(w)
      i = j
    elif (c == '|' and code.continuesWith("|>", i)) or (c == '-' and code.continuesWith("->", i)) or
         (c == '<' and code.continuesWith("<-", i)):
      result.add span("meta", code[i .. i + 1]); i += 2
    else:
      result.add esc($c); inc i
