# Large projects and parallel work

The aim is to finish sooner at the same quality. Parallel work rarely fails in the building. It fails because pieces don't fit together, or because nobody connected them.

## 1. Lay the foundation yourself

Build and commit what every piece will rely on: project setup with the dependencies you expect to need, the data model, shared types and interfaces, design tokens and common components, the test command, and one feature working from end to end. That feature is the pattern the others copy. A mistake here is repeated in every piece, so check it properly before you divide anything.

## 2. Divide

Write `.oneshot/plan.md`, a table of the pieces: what each one does, the criteria it covers, the files it owns, what it needs first, and its state.

- **Cut by feature, not by layer.** Each piece should be something you can use and check by itself.
- **One owner per file.** Files that every piece would touch, such as routes, schema, navigation and the dependency list, stay with you. Prepare the entry points in the foundation, or connect the pieces as you merge them.
- **Work in rounds.** A piece can start once everything it needs is merged.
- **Keep pieces large.** Every builder has to read the foundation first, so combine related parts until there are about as many pieces as the level allows builders at once. More builders than independent pieces gains nothing.

## 3. Brief the builders

Put what every builder needs to know in `.oneshot/builders.md`: what the product is, how to run it, the conventions to follow, and the few files worth reading first. Keep it to about a page. Commit it with everything else, because a builder's copy holds only committed files.

Then start the round's builders together, in one message, with the agent type `oneshot:builder`. It sets a cheaper model, medium effort, a separate worktree and the working rules. If that type isn't available, use a general-purpose agent with `model: "sonnet"`, `effort: "medium"` and `isolation: "worktree"`. At the max level, pass your own model. Tell each one:

- What its piece must do, with the criteria word for word, and to read `.oneshot/builders.md`.
- The files it owns and the interfaces it must match. It leaves everything else alone and reports what it needs changed there.
- The commit to build on. A copy can start from an older one, so the first step is `git merge --ff-only <commit>`.
- How to set up what Git ignores, such as installed packages, and its own port and data folder so that builders don't collide.
- For a general-purpose agent, also the boundaries from `SKILL.md`, to leave `.oneshot/` alone, to use what it builds, to commit each time something works, to keep its reading and pictures few, and to end with a short report.

Say what is needed, not how to write it. A long brief costs you as much as code.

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

Several builders use up a plan's limit several times faster. Once it runs out, everything waits for the reset, and then every open conversation has to be loaded again in full, which is expensive in itself. If you can see how much is left, look before each round. With less than about a quarter left, finish and merge what is in progress instead of starting more builders.

## Other work that divides well

Research, test passes and the final review can be split too. Subagents that only read need no worktree. For one change repeated across dozens of files, a workflow fits better if this session has that tool.
