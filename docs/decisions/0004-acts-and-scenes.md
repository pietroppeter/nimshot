---
title: A film can be laid out in acts and scenes, each with its own clock
domain: The design of the library
status: proposed
touches: what a user types
look: It came from reading "operetta-like" as a film in acts, which Pietro did not mean; it could be dropped, or replaced by sequences in the way of Remotion.
date: 2027-01-01
---

## Context

The first pull request read Pietro's "operetta-like framework" as a film in acts and scenes, and built `Score` in the three languages.
He meant the setup of the repository (decision 0001). The layer is small (one module per language) and the operetta uses it.

## Decision

- `Score` stays for now: `score.act(name)`, `score.scene(name, dur, overlap, gap)`, and on each scene `local`, `progress`, `fade`, `at`,
  `on` and `play`. Nothing below it depends on it.
- Pietro decides whether it stays, changes or goes.

## Consequences

- Sound cues placed with `scene.at(...)` move with their scene.
- Dropping it means rewriting the operetta and the starters, in three languages.
