## Python in a web page, in a worker of its own: a second program beside the page, so the page still answers while Python computes, and a program that
## never ends can be stopped. For an app compiled with `nim js` and put in the page by `nbAppScript`. One script plays both parts: the page keeps its text
## and starts the worker with it, so an app begins with
##   if inWorker(): serve()
##   else: ...                 # the figures
## In the page: `let py = newPython([wheel], setup)`, then `await py.call("name", argument)` calls the function `name` that `setup`, a text in Python, defines.
## An answer is what Pyodide's `toJs` makes of it: a list is an array, bytes are a Uint8Array, text is text.
import std/[asyncjs, jsffi]

type Python* = ref object
  worker: JsObject
  waiting: JsObject          ## the calls without an answer yet: a Map from their number
  count: int
  ready*, gone*: bool        ## `ready` once Python has started, `gone` once it was stopped or did not start
  tell: proc (what: cstring)     ## told what is on its way: "python", "packages", "ready"

let ownText {.importjs: "((typeof document !== 'undefined' && document.currentScript) ? document.currentScript.textContent : '')".}: cstring
let script = ownText         # read now: once the script has run, the page no longer says which one it was

proc inWorker*(): bool {.importjs: "(typeof document === 'undefined')@".}

var lastJSError {.importc, nodecl.}: JsObject
proc text(e: JsObject): cstring {.importjs: "String((e => e && (e.message || e.msg) || e)(#))".}
proc problem*(): string =
  ## In an `except` branch, what went wrong, in words: a mistake of JavaScript's is not an exception of Nim's, so `getCurrentException` is nil.
  $text(lastJSError)

# ---- in the worker

proc listen(work: proc (m: JsObject): Future[void]) {.importjs: "(f => { let before = Promise.resolve(); self.onmessage = e => { before = before.then(() => f(e.data)); }; })(#)".}
proc post(m: JsObject) {.importjs: "self.postMessage(#)".}
proc load(address: cstring): Future[JsObject] {.importjs: "import(#)".}
proc start(module: JsObject): Future[JsObject] {.importjs: "#.loadPyodide()".}
proc bring(python, files: JsObject): Future[JsObject] {.importjs: "#.loadPackage(#, {messageCallback() {}, checkIntegrity: false})".}
proc run(python, program: JsObject) {.importjs: "#.runPython(#)".}
proc ask(python, name, arguments: JsObject): JsObject {.importjs: "((py, name, a) => { const f = py.globals.get(name); try { const got = f(...a); if (!got || !got.toJs) return got; const said = got.toJs(); got.destroy(); return said; } finally { f.destroy(); } })(#, #, #)".}
proc has(m: JsObject; name: cstring): bool {.importjs: "((m, name) => name in m)(#, #)".}

proc news(what: cstring): JsObject =
  result = newJsObject()
  result.said = what

proc serve*() =
  ## The worker's part: starts Python as the page asks, then answers its calls, one after the other.
  var python: JsObject
  proc work(m: JsObject) {.async.} =
    try:
      if python.isNil:
        post news("python")
        let made = await start(await load(m.home.to(cstring)))
        post news("packages")
        discard await made.bring(m.files)
        made.run(m.setup)
        python = made
        post news("ready")
      else:
        let answer = newJsObject()
        answer.number = m.number
        answer.value = python.ask(m.name, m.arguments)
        post answer
    except:
      let answer = newJsObject()
      if not m.number.isUndefined: answer.number = m.number
      answer.wrong = cstring(problem())
      post answer
  listen(work)

# ---- in the page

proc whole(address: cstring): cstring {.importjs: "new URL(#, document.baseURI).href".}
proc newWorker(text: cstring): JsObject {.importjs: "new Worker(URL.createObjectURL(new Blob([#], {type: 'text/javascript'})), {type: 'module'})".}
proc newMap(): JsObject {.importjs: "new Map()".}
proc hear(worker: JsObject; heard: proc (m: JsObject); failed: proc (e: JsObject)) {.importjs: "((w, f, g) => { w.onmessage = e => f(e.data); w.onerror = g; })(#, #, #)".}
proc keep(waiting: JsObject; number: int): Future[JsObject] {.importjs: "((m, n) => new Promise((yes, no) => m.set(n, [yes, no])))(#, #)".}
proc settle(waiting: JsObject; number: JsObject; how: int; value: JsObject) {.importjs: "((m, n, how, v) => { const p = m.get(n); m.delete(n); if (p) p[how](v); })(#, #, #, #)".}
proc refuse(waiting: JsObject; why: cstring) {.importjs: "((m, why) => { for (const p of m.values()) p[1](new Error(why)); m.clear(); })(#, #)".}
proc send(worker, m: JsObject) {.importjs: "#.postMessage(#)".}
proc terminate(worker: JsObject) {.importjs: "#.terminate()".}

proc stop*(p: Python; why: cstring = "stopped") =
  ## Ends Python at once, in the middle of whatever it does. What waits for an answer fails with `why`; the next program needs a new one.
  p.gone = true
  p.worker.terminate()
  p.waiting.refuse(why)

proc newPython*(files: openArray[string]; setup: string; tell: proc (what: cstring) = nil; home = "../assets/pyodide/"): Python =
  ## Starts Python, and answers at once: a call waits until it is there. `home` is the way from the page to Pyodide's files; `files` are names there (wheels), or
  ## of packages in Pyodide's own list that are kept beside it.
  let p = Python(waiting: newMap(), tell: tell)
  p.worker = newWorker(script)
  p.worker.hear(proc (m: JsObject) =
    if m.has("said"):
      if m.said.to(cstring) == "ready": p.ready = true
      if p.tell != nil: p.tell(m.said.to(cstring))
    elif not m.has("number"): p.stop(m.wrong.to(cstring))              # Python did not start
    elif m.has("wrong"): p.waiting.settle(m.number, 1, m.wrong)
    else: p.waiting.settle(m.number, 0, m.value),
    proc (e: JsObject) = p.stop("the worker did not start"))
  let first = newJsObject()
  first.home = whole(cstring(home & "pyodide.mjs"))
  var list: seq[cstring] = @[]
  for f in files: list.add (if f.len > 4 and f[^4 .. ^1] == ".whl": whole(cstring(home & f)) else: cstring(f))
  first.files = list
  first.setup = cstring(setup)
  p.worker.send(first)
  p

proc call*(p: Python; name: string; arguments: varargs[JsObject, toJs]): Future[JsObject] =
  ## Calls a function of the setup text. The answer fails when Python was stopped meanwhile.
  inc p.count
  let m = newJsObject()
  m.number = p.count
  m.name = cstring(name)
  m.arguments = @arguments
  result = p.waiting.keep(p.count)
  if p.gone: p.waiting.refuse("stopped")
  else: p.worker.send(m)
