# Package

version       = "0.1.0"
author        = "Pietro Peterlongo"
description   = "Films for Bloodshot, written in Nim, Python and TypeScript"
license       = "MIT"
srcDir        = "src"
installExt    = @["nim", "h", "c"]
namedBin      = {"nimshot/cli": "nimshot"}.toTable()

# Dependencies

requires "nim >= 2.2.0"

task test, "run the tests (scenes, and the same film in three languages)":
  exec "nim r --hints:off tests/tscenes.nim"
  exec "nim r --hints:off tests/tlanguages.nim"
