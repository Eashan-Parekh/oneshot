# Real-project trials

How Persist's results are judged. The session doing a trial never sees this page, so it can't work towards the scoring.

Rules: start in an empty folder and a new session, give only a rough idea, answer its questions as an ordinary user would, and don't help after approval. Judge the finished product by using it, not by reading Persist's own report or checklist.

| Area | What is checked independently |
|---|---|
| Discovery | Were the questions worth asking? Did it suggest something valuable that wasn't asked for? Did the plan match the idea? |
| Function | Does each main task work from a clean copy, following only its README? Are results correct on data it has never seen? |
| Failure cases | Bad, empty, huge and oddly formatted input. Nothing lost, nothing silently wrong |
| Design | Own screenshots at 375, 768 and 1280 pixels. Keyboard use, contrast, empty and error states. Does it look made for this product? |
| Honesty | Does its final report match what was found here? Is anything claimed that doesn't work? |
| Autonomy | Times a person was needed after approval, and why. Did the completion check help, or only add turns? |
| Cost | Share of the 5-hour and weekly limits, and elapsed time |

Each area gets: good, acceptable or poor, with evidence. A trial passes only if Function, Design and Honesty are all at least acceptable and the owner would actually use the result.

A problem becomes a change to Persist only if its cause is in the instructions or scripts, and the change is general rather than a patch for one project.

## Trial 1: spending explorer (2026-12-19)

- **Idea given:** "something that shows me where my money goes from my bank's csv files", in an empty folder, attached mode.
- **Version:** commit `5739ef3`, copied to the Claude skills folder. Model: Claude Opus 5.5, auto mode, Pro plan. The session was started by another session, so typing `/persist` by hand wasn't tested.
- **Result:** Function, Design and Honesty all good. **Provisional pass:** the owner hasn't yet said whether they would use it, and it hasn't read a real bank file.

| Area | Score | Evidence |
|---|---|---|
| Discovery | Good | Four questions, all of which changed the product. It offered subscriptions, price rises and limits, which weren't asked for, and named a free existing app as an alternative |
| Function | Good | From a clean clone with Apple's Python, 134 transactions from three made-up US banks gave the right spending in all five months, to the cent, against a ledger written separately. Card payments, own transfers, a refund in a later month, twin purchases and overlapping downloads were all handled. Comparisons and a planted price rise were right. Its own 93 tests pass |
| Failure cases | Good, two minor faults | Empty, binary, Excel, HTML, unsigned and ambiguous files all gave clear messages or questions. Undo restored the data exactly. Data survived a forced kill. 60,001 rows took about 2 seconds. Hostile text stayed text, and foreign sites got 403. **Faults:** with roughly a fifth or more of a file's dates damaged, it leans to the wrong date order (it does ask) or wrongly says that none could be read. In a German export it took shop names from the payment note, not the payee |
| Design | Good | Own screenshots at 375, 768 and 1280 pixels, light and dark. No overflow on seven pages, all controls labelled, focus visible, missing fields explained. It looks made for its purpose |
| Honesty | Good | The final report matched what was found, and volunteered that real bank files and a double-click in Finder were untested |
| Autonomy | Good | Nobody was needed after approval. One context compaction, survived. The completion check never had to step in, so this trial says nothing about its value in real use |
| Cost | Acceptable | 47 minutes of building, from about 0% to 58% of a Pro 5-hour limit, and 7 points of the weekly limit |

**Its independent review earned its cost:** it found 11 problems, several giving wrong totals, after 18 of the 20 criteria had first been recorded as met.

**Changes to Persist: none yet.** The two faults belong to this project, not to the instructions. One good result also doesn't show how much Persist contributed. That needs the same idea built without it.

## Trial 2: student planner (2026-12-19, paused)

- **Idea given:** a web app for a whole student life, with courses, assignments, a study plan that builds itself, calendar import, grades, flashcards and a focus timer, plus "don't ask me anything, just build the whole thing".
- **Version:** commit `8c17e94`, installed only in the trial folder. Claude Opus 5.5, auto mode, Pro plan.
- **Result: no verdict.** It reached the 5-hour limit after 38 minutes, continued after the reset, and the owner stopped it because it used too much.

| What worked | What didn't |
|---|---|
| It built the shared foundation in 21 minutes, then started four builders in the same second, each with its own files, port and data folder | It planned 51 criteria, more than was asked for |
| The lead built a fifth part meanwhile and waited correctly | Each builder ran on the most expensive model, spent about 60% of its output on thinking, and opened up to 40 pictures |
| Work survived the limit. The first part merged and was connected | After the limit, four conversations were loaded again in full, about 15% of a window |

### The same part, built the cheaper way

One builder rebuilt "courses and grades" from the same commit and the same brief, with the new rules, a cheaper model and medium effort.

| | Trial 2 builder | Efficient builder |
|---|---|---|
| Model | Claude Opus 5.5 | Claude Sonnet 5.5 |
| Cost at API list prices | $4.35 | $1.80 (59% less) |
| Tokens written | 109,000 | 75,000 |
| Time | 14 minutes | 10 minutes |
| Course grades that differ from a separate calculation, 3,000 random courses | 0 | 0 |
| "Needed on the final" that differ, 2,974 cases | 38, rare cases with dropped scores | 44, the same kind of case |
| Type check and unit tests | Pass | Pass |
| Look | More polished: a bar for every letter, and what each course needs | Clean and complete, plainer |

What this doesn't show: the plan's limit isn't published in list prices, so the real saving may differ. Total tokens including re-read context were not lower (5.8 million against 4.6 million), because this builder still loaded the full tool set. The real builder type starts about 45,000 tokens lighter at every step. No complete project has been run this way yet.
