---
title: Bloodshot is the reference; the preview is for writing films
domain: Bloodshot
status: proposed
touches: how we work
look: The preview could have been made the judge, so that CI could check films, but it does not draw what Bloodshot draws.
date: 2027-01-01
---

## Context

Bloodshot renders a 7 s film in about 100 s on four cloud cores and needs clang-19, wgpu and FFmpeg's headers: CI cannot build it on
every pull request. `nimshot preview` draws the same shapes on the CPU in about 3 s, with no motion blur, cinema grade or checks.

## Decision

- A film works when Bloodshot's checks pass (`nimshot verify`) and it renders (`nimshot render`), at the commit in `reference/PIN`.
- The preview is for writing films and for CI: there it checks that the three languages give the same pixels.
- A new Bloodshot pin is a pull request that verifies and renders the examples again.

## Consequences

- CI does not prove that a film works in Bloodshot; a thread does, in the cloud, before it says so.
- What the preview and Bloodshot draw differently is written down (the operetta's faint spotlight is brighter in Bloodshot).
