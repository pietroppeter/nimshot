## The same film in Nim, Python and TypeScript gives the same pixels (quick preview, no Bloodshot).
## Needs ffmpeg, python3 and bun. Builds the CLI, then takes stills of examples/operetta.*.
import std/[os, osproc, strutils, unittest]

let root = currentSourcePath().parentDir.parentDir
let tmp = getTempDir() / "nimshot-tests"
createDir(tmp)
let cli = tmp / "nimshot"
doAssert execCmd("nim c -d:release --hints:off -o:" & cli & " " & root / "src/nimshot/cli.nim") == 0

proc still(film: string; at: float): string =
  result = tmp / film.extractFilename & "_" & $at & ".png"
  let r = execCmdEx(cli & " preview " & root / "examples" / film & " --out " & result & " --at " & $at & " --quiet")
  doAssert r.exitCode == 0, r.output

suite "three languages, one film":
  for at in [1.0, 2.5, 4.8, 6.4, 8.2]:
    test "operetta at " & $at & " s":
      let nim = readFile(still("operetta.nim", at))
      check nim == readFile(still("operetta.py", at))
      check nim == readFile(still("operetta.ts", at))
