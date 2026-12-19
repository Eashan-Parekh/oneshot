# Large projects and parallel work

The aim is to finish sooner at the same quality. Parallel work rarely fails in the building. It fails because pieces don't fit together, or because nobody connected them.

## 1. Lay the foundation yourself

Build and commit what every piece will rely on: project setup with the dependencies you expect to need, the data model, shared types and interfaces, design tokens and common components, the test command, and one feature working from end to end. That feature is the pattern the others copy. A mistake here is repeated in every piece, so check it properly before you divide anything.

## 2. Divide

Write `.oneshot/plan.md`, a table of the pieces: what each one does, the criteria it covers, the files it owns, what it needs first, and its state.

- **Cut by feature, not by layer.** Each piece should be something you can use and check by itself.
- **One owner per file.** Files that every piece would touch, such as routes, schema, navigation and the dependency list, stay with you. Prepare the entry points in the foundation, or connect the pieces as you merge them.
- **Work in rounds.** A piece can start once everything it needs is merged.
- **Keep pieces sizeable**, at least ten minutes of work each. Run as many at once as are truly independent, usually two to five.

## 3. Brief the builders

Commit first, because a builder's copy holds only committed files. Then start the round's builders together, in one message and in the background, each with `isolation: "worktree"`. A builder knows only what you tell it, so include:

- What the product is, what this piece must do, its criteria word for word, and which files to read first.
- The files it owns and the interfaces it must match. It leaves everything else alone and reports what it needs changed there.
- The commit to build on. A copy can start from an older one, so the first step is `git merge --ff-only <commit>`.
- How to set up what Git ignores, such as installed packages, and its own port and data folder so that builders don't collide.
- The boundaries from `SKILL.md`, and to leave `.oneshot/` alone.
- To use what it builds, not only write it, and to commit each time something works.
- To end with a short report: what works and how that was checked, what doesn't, and what still has to be connected.

Record in `now.md` who is building what.

If worktrees aren't available, builders can share the folder as long as their files are strictly separate and only you commit.

## 4. While they build

Take on something that doesn't overlap, such as sample data, end-to-end tests or documentation. Leave their pieces to them. With nothing useful left, end your turn. You are woken when a builder finishes, and the completion check allows for the wait.

## 5. Merge one piece at a time

Read the report, look over the change, merge the branch, connect it, run the tests, and use the feature in the real product. Send sizeable fixes back to the same builder, which still has the context. Then remove its worktree and branch, and update `plan.md`. The next round starts from the merged result.

Once everything is merged, go through the whole product as its user would. The faults left at this point are mostly between pieces: a feature nothing links to, two names or looks for the same thing, the same helper written twice.

## When builders stop early

A usage limit or a crash can end them. Their commits stay on their branches, and `oneshot.sh status` lists every copy with unmerged work. Continue from there instead of starting again.

## Usage

Several builders use up a plan's limit several times faster. Once it runs out, everything waits for the reset, and the run ends later than it would have alone. If you can see how much is left, look before each round, and start fewer builders when it is low.

## Other work that divides well

Research, test passes and the final review can be split too. Subagents that only read need no worktree. For one change repeated across dozens of files, a workflow fits better if this session has that tool.
