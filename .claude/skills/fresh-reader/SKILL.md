---
name: fresh-reader
description: Use when a devlog post is written and before its pull request is merged or its preview is shown to Pietro, to have an agent who knows nothing of the work read the page and to rewrite the sentences it could not follow.
---

# A fresh reader for a new post

Whoever did the work knows what a short sentence stands for, and does not see that the page never says it. Pietro kept finding such sentences in the posts, and on 29 December 2026 he decided that a fresh reader checks every new post.

## Steps

1. Build the post and write its words to a file outside the repository:

   ```sh
   nim r docs/devlog/<name>.nim
   nim r tools/pagetext.nim docs/devlog/<name>/index.html > /tmp/page.txt
   ```

2. Start a new agent with the request of *The whole page*, below, repair what it finds, and build again. Then start **one** more agent, a new one and not a copy of yourself, with the request below and the path of the file. Tell it nothing else: not what the post is about, not what you are unsure of.
3. For each sentence it returns, look up in your work what the sentence was meant to say, and write that. Do not polish the sentence that is there. If the reader understood something else than you meant, the sentence is wrong even if it can be
   read your way.
4. A finding may be left as it is only when the page explains it where a reader has already been. Say in the pull request how many sentences the reader returned, how many you rewrote, and why the others stay.
5. Read your new sentences once more by the list below. Another reader is not needed, unless you rewrote a whole section.

The reader finds only a part of what is unclear, so it does not replace your own reading.

## The request

> Read the file PATH: it is the text of a web page, and `[a drawing]` stands where a picture is. Read only that file: open no other file and search for nothing. You are a programmer who has never heard of this project and has not
> followed its work.
>
> List the sentences that you cannot fully understand from what the page has said up to there. Look above all for: a sentence that sounds good and does not say what happened; an image or a saying in place of the literal words; a "this", "it",
> "one" or "ours" that could mean two things; a word of the project that is used before it is explained; a fact without the reason that a reader needs to believe it.
>
> For each: quote it exactly, say in one sentence what is unclear, and say what you guess it means, or that you cannot tell. Put the ones that stopped you most first, at most 15. If there are fewer, give fewer. Do not comment on style,
> length or spelling, and do not suggest a new wording.

## The whole page

The request above finds sentences. It does not find what no sentence says: Pietro read *Drawing with distances* after its rewrite and could not tell what the page was for, whether a GPU or narry drew the picture, or what the arrays did. So another new agent gets the request below,
with the same file. On the old text of that post it found all of these gaps. It comes first, because its repairs move sections and add some.

> Read the file PATH: it is the text of a web page, and `[a drawing]` stands where a picture is. Read only that file: open no other file and search for nothing. You are a programmer who has never heard of this project and has not followed its work.
>
> Read it once from the start to the end, as on a phone. Then answer from the page alone, a sentence or two for each. For each answer quote the sentence of the page that told you, or write NOT SAID, or SAID TOO LATE with the place where you needed it.
>
> 1. What is the page for: what does it want to show or find out, and what should you know at the end that you did not know before?
> 2. For the main picture, program or number of the page: what made it, on what (a processor, a GPU, a browser, a machine of a test), when (while you read, or before), and with which code?
> 3. What does the library that the site is about do here, and what is done without it? Why is it used where it is used?
> 4. What is the authors' own work, and what comes from others? Who are they?
> 5. Follow the way from the first simple example to the main result. Which step is missing, or only named and not explained?
> 6. In each piece of code: which language is it, and which name or type would you have to look up, because the page does not say what it is?
> 7. What would you ask the authors first? At most five questions, the one that matters most first.
>
> Do not comment on style and do not suggest a wording.

What to do with the answers:

- 1 to 4 must be answerable near the top of the page. If one is NOT SAID or SAID TOO LATE, write it there: what the page wants to find out, a small table of what is computed where and with what when there are several pictures, what is ours and what is not.
- 5: add the missing step, with its code when it is short, or say that it is left out and link where it is.
- 6: say the language of each piece of code, and explain each type and name once, before the code.
- 7: answer on the page a question that the sources answer. Say that another is open, when it matters.

## How to rewrite

- Name the thing: "the matrix product" or "GitHub's test machine", not "the line" or "a computer with nothing of ours".
- Say who does what, in a whole sentence. Length is fine when it makes the meaning clear.
- Take the literal words when there are some: no image, no saying, no last line that only sounds good.
- Give the reason together with the fact it explains.

| Before | After |
| --- | --- |
| One name, one home. | Which library each function of NumPy, SciPy and scikit-learn goes in, so that none is written twice. |
| The tracer was never told. | The tracer does not use this formula: it only follows the rays. |
| What was right at home was wrong abroad. | The first model did well on its own test but often failed on digits drawn in the page. |
