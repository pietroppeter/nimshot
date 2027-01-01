---
title: One film model, in Nim; Python and TypeScript are thin front ends over it
domain: The design of the library
status: proposed
touches: what a user types
look: Python and TypeScript could each have their own model and talk to Bloodshot through a file (the tape); today they call Nim for every shape.
date: 2027-01-01
---

## Context

The proof of concept wrote the same film three times. Nim compiled it into the library that Bloodshot's generic player links.
Python reached nimshot through nimpy, and TypeScript through QuickJS-ng compiled into the same library.

## Decision

- `src/nimshot/core.nim` holds the film: shapes, labels, cues and the time helpers. Python (`python/`) and TypeScript (`typescript/`)
  call it, and add only what is idiomatic in their language: a decorator, dataclasses, typed objects, the `Score`.
- For Bloodshot, every film is a Nim film: the same nine `bloodshot_nf_*` functions, in one static library.
- A change to the API goes in all three languages, and the operetta, written three times, must give the same pixels (`tests/tlanguages.nim`).

## Consequences

- A fix or a new shape is written once, in Nim.
- Each call crosses from Python or JavaScript into Nim, so a film with thousands of shapes needs batch calls (phase 1).
- A language without a Nim bridge cannot make films until there is a tape file (phase 2).
