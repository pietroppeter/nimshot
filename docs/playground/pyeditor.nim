## A textarea with its Python in colour, for the figures where a reader types a program. A textarea has one colour for all its letters, so its own are
## made invisible, and the same text lies under it in colours, moved along when the textarea scrolls. The caret, the selection and the keyboard are
## the browser's, as in any textarea.
##   let paint = editor.coloured()     # once; it follows what the reader types
##   editor.value = ...; paint()       # after the page itself changes the text
import std/dom
import ../highlighter

proc text(e: Element): cstring {.importjs: "#.value".}
proc follow(under, e: Element) {.importjs: "#.style.transform = (e => 'translate(' + -e.scrollLeft + 'px, ' + -e.scrollTop + 'px)')(#)".}

proc coloured*(editor: Element): proc () =
  ## Puts the colours under a textarea, and gives what paints them again.
  let both = document.createElement("div")
  both.setAttribute("class", "app-code")
  editor.parentNode.insertBefore(both, editor)
  let under = document.createElement("div")
  under.setAttribute("class", "app-line app-under")
  under.setAttribute("aria-hidden", "true")
  let letters = document.createElement("div")
  under.appendChild(letters)
  both.appendChild(under)
  both.appendChild(editor)
  proc paint() =
    letters.innerHTML = cstring(highlightOther($editor.text, "python"))
    letters.follow(editor)
  editor.addEventListener("input", proc (e: Event) = paint())
  editor.addEventListener("scroll", proc (e: Event) = letters.follow(editor))
  paint()
  paint
