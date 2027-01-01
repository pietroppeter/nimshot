---
name: clear-post
description: Use when a devlog post is drafted, or a published one is to be made clearer, to have it rewritten, checked against its sources and read by somebody who knows nothing of the work.
---

# A post that is clear at one reading

Whoever did the work writes short sentences that stand for things the page never says. We tried several ways of writing the same passages, and Claude judges who did not know which was which compared them; on the passages Pietro had judged, they agreed with him in 23 of 27 pairs. A finished draft, rewritten by a new agent with the
guidelines below and with the code and the data at hand, was the clearest each time in the last round (decision 0136). Guidelines given for the first draft help less.

## Steps

1. **Draft.** Whoever did the work writes the post, with the facts, the reasons and the links.
2. **Rewrite.** A new agent gets the request *The rewrite* below, and the post's name.
3. **Check.** Another new agent gets *The check*. Rewriters sharpen: "often" becomes "always", one case becomes a rule. Send its findings to the rewriter, who corrects the text.
4. **Read.** Two more new agents read the words of the built page, as the skill `fresh-reader` says: the first is asked what the whole page is for, how its main picture or number was made and what narry does in it, the second lists the sentences it cannot follow. Send its findings to the rewriter too.
5. **Look at it yourself**: read `git diff` once for lost jokes, lost facts and sentences changed for nothing, and see the page at a phone's width.

Agents that work at the same time touch only their own post and its data folder, and none of them commits.

## The guidelines


The reader is a programmer who knows NumPy, not this project, and reads once, on a phone.

1. Name the thing. "The matrix product", not "the line". Use one name for one thing, all the way through.
2. The subject of a sentence is the person or the program that acts. Tables do not ask, answer or fight.
3. Use the literal phrase. No image, no aphorism, no closing line that sounds good, no announcement ("The reason is simple").
4. Every "it", "that", "one", "ours" has one possible meaning. If in doubt, repeat the noun.
5. Say the result first, then the reason, in the same place. With a number, say which way is better ("0.81 times NumPy's time, so narry is faster").
6. Explain a term, and say who a person or what a project is, the first time, in half a sentence.
7. Say why a step was done before showing what it did. Say what a table or a piece of code shows before it.
8. Simple words, whole sentences, one idea in each. Length is fine when it makes the meaning clear. Add nothing you cannot find in what you were given.
9. Open a section with what happened, the cause, and what was done about it, in two or three sentences. The details follow in the order in which a reader asks for them.
10. A heading says the finding ("The processor guessed, and was often wrong"), not a riddle and not only a topic.
11. Code and tables are there to help the argument. Explain every name in the code that the reader has not met. In a new text, leave out rows and lines that the argument does not use, or write the idea in a few lines of Python or Nim.
12. Keep the degree of certainty: a guess stays a guess, one case stays one case ("in rows of ten"), "slower than some" does not become "slower".
13. **A sentence that is already clear stays as it is**, also when it is short, playful or lively. Before you change one, say to yourself what a reader would not understand in it. If you cannot, leave it. The same goes for headings.
14. When a reader stops at a sentence, ask first whether the page needs it. Take it out when the argument holds without it, and explain it only when it does not. In the evaluation of 31 December 2026 the old text was preferred where the new one had added details that nobody had asked for.

**Before:** "GitHub lends computers with nothing of ours on them, and each installed the package."
**After:** "We tested the installation on GitHub's hosted machines, which start each run from a clean system, so no earlier copy of the library can hide a missing file."

**Before:** "Four that it has do the job."
**After:** "The program needs four functions, and the library already has all of them."

## The rewrite

> You rewrite the prose of one devlog post of this repository, so that a reader who knows NumPy, and nothing of the project, understands every sentence at one reading. What the post says does not change; how it says it does.
>
> 1. Read `.claude/skills/clear-post/SKILL.md`, *The guidelines*. Read the post, `docs/devlog/NAME.nim`, whole, its folder `docs/devlog/data/NAME/`, and what it links in `src/` and `docs/`.
> 2. For each section, list for yourself every place where the reader lacks a reason, a meaning, or what a word points to. Look the missing thing up; do not guess it. Whatever is not on the list stays as it is.
> 3. Rewrite those places in the .nim file: the text of `nbText`, captions, notes, folds, the words of tables, the lede in the first line.
>    - No other file changes. The first line keeps its date, number and title. The sections keep their order and their number. A heading changes only when it is a riddle, and never when another page links its anchor (search `docs/*.nim`, `docs/devlog/*.nim`, `docs/data` and `AGENTS.md`).
>    - Keep every fact, number, link, quotation, code block and figure, and every `{...}` that computes a number. A new number comes from the sources. The words of Pietro and of any other person, where quoted, stay to the letter.
>    - The post speaks from its own day: do not bring in what happened later, nor today's version of a file where it differs.
>    - A guess stays a guess, one case stays one case. "Every", "each time" and "only" need a source. Where the original contradicts its sources, correct it and report it.
>    - Blocks only: no HTML, no colours. Plain English, no em-dash.
>    - The post may become a quarter longer, not more. Explain a term once, at its first use on the page.
> 4. Write `docs/devlog/data/NAME/content.md` from the finished text: at most 500 words, plain Markdown, no style. First line: `<!-- What this post says, in short, for agents and for whoever rewrites it. -->`. Then `# Title`, `## Point`, `## Facts` (with reasons, units, and which way is better), `## Terms`, `## Not known`, `## Links`.
> 5. Build it: `nim r docs/devlog/NAME.nim`. Do not commit.
>
> Reply only with: errors of the original you corrected, each with old, new and source; headings you changed; words before and after.

## The check

> Compare `docs/devlog/NAME.nim` with the version in `git show origin/main:docs/devlog/NAME.nim`, and with its sources: `docs/devlog/data/NAME/`, the code and the pages it links. Change nothing. List each statement of the new text, and of `content.md`, that the sources do not support, that is stronger or more general than they are, or that
> changes what the old text said without a source; and each fact, reason, link or joke of the old text that was lost. For each: the sentence, what the source says and where it is, and a correction. Do not comment on style. If there is nothing, say so.
