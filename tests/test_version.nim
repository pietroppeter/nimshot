## The version is the package's: version.nim and nimshot.nimble agree.
import std/strutils
import nimshot

const package = staticRead("../nimshot.nimble")
doAssert nimshotVersion.len > 0
doAssert ("\"" & nimshotVersion & "\"") in package, "nimshot.nimble and version.nim disagree"
