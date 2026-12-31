## The Score: scenes one after the other, overlaps, gaps, acts and local clocks.
import std/unittest
import nimshot/[core, scenes]

suite "scenes":
  test "scenes follow each other, overlap and gap":
    var score = Score()
    score.act("I")
    let a = score.scene("a", 2.0)
    let b = score.scene("b", 1.0, overlap = 0.5)
    score.act("II")
    let c = score.scene("c", 1.0, gap = 0.25)
    check a.start == 0.0 and a.stop == 2.0
    check b.start == 1.5 and b.stop == 2.5
    check c.start == 2.75 and score.duration == 3.75
    check a.act == "I" and c.act == "II"
    check score["b"].start == 1.5
  test "local clock, progress and fade":
    var score = Score()
    discard score.scene("intro", 1.0)
    let s = score.scene("main", 2.0)
    check s.local(2.0) == 1.0
    check s.progress(2.0) == 0.5
    check s.progress(0.0) == 0.0 and s.progress(9.0) == 1.0
    check not s.on(0.5) and s.on(1.0) and not s.on(3.0)
    check s.on(0.9, pad = 0.2)
    check s.fade(2.0) == 1.0 and s.fade(1.0) == 0.0
  test "play injects local and progress":
    var score = Score()
    let s = score.scene("x", 4.0)
    var seen = -1.0
    s.play(1.0): seen = local + progress
    check seen == 1.25
  test "a film registered from a score lasts as long as the score":
    var score = Score()
    discard score.scene("x", 3.0)
    proc draw(t: Time) = disc("d", 0, 10, 10, 5, rgb(255, 255, 255))
    film(score, draw)
    check duration() == 3.0
    check frame(1.0).len == 1
