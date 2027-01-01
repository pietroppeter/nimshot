---
title: Decisions are recorded, and this repository starts from narry's stage (Operetta)
domain: How we work
status: accepted
touches: how we work
look: The rules came with the stage. Any of them can be changed for this library.
date: 2027-01-01
---

## Context

Pietro asked for an "operetta-like" setup, as in narry and his other repositories (1 January 2027): Operetta is the way of working of [A month of building with Claude](https://pietroppeter.github.io/claude-artifacts/a-month-with-claude/#part-two), and narry's stage is its latest form. Several coding agents work on this library, each without the memory of the others. narry was built the same way, and its site, its
rules and its checks are known to work.

## Decision

- The repository starts from the stage of [narry](https://github.com/pietroppeter/narry) at commit `d828282725f550dd2e5a8dc0915cd57cd54546b1`: steps with a post
  each, a roadmap that a step is claimed on, decision records, the human decisions, side quests, a plan and a milestone for each phase.
- A choice that a later session could reasonably make another way is a file here, `NNNN-slug.md`: short and dated, with the context, the
  decision and what follows from it. On `main` it is not rewritten: a new record replaces it.

## Consequences

- What improves the framework here can go back to narry's stage, and the other way round, by hand: nothing keeps the two in step.
