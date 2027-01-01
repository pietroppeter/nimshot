# Package

version       = "0.0.1"
author        = "Pietro Peterlongo"
description   = "Films for Bloodshot, written in Nim, Python and TypeScript"
license       = "MIT"
srcDir        = "src"
installExt    = @["nim", "h", "c"]
namedBin      = {"nimshot/cli": "nimshot"}.toTable()

# Dependencies

requires "nim >= 2.2.0"

# The pages (docs/) need nimib, tabelline and more: `sh tools/setup.sh` puts them in deps/ (deps.lock).

task test, "run the tests (tests/all.nim), and the same film in three languages":
  exec "nim r --hints:off tests/all.nim"
  exec "nim r --hints:off tests/tlanguages.nim"
