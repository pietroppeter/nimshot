## Every fast test in one program: `nim r tests/all.nim`. A test is a module that runs when it is
## imported; a new one adds its name here. `tests/tlanguages.nim` (the same film in Nim, Python and
## TypeScript gives the same pixels) is slower and needs ffmpeg, Python and bun: CI runs it apart.
import test_version
import tscenes

echo "all tests pass"
