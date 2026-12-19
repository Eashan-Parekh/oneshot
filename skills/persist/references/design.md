# Interface quality

Read this for any project a person will look at. Design criteria carry the same weight as features.

## Before building

Use a design skill if one is installed, or recommend one during discovery. Either way, write a direction in `brief.md` that fits this product and its users: the feeling it should give, type, colour, spacing, and the generic look you are avoiding. A budgeting tool for students and a legal archive should not end up looking alike. Follow an existing brand or design system if there is one.

## Criteria to include

Adapt these to the project:

- Every main task can be completed in a real browser, with no console errors.
- The layout works at phone, tablet and desktop widths (about 375, 768 and 1280 pixels), with no sideways scrolling or clipped text.
- Empty, loading, error and long-content states are designed, not accidental.
- Everything works by keyboard with visible focus, controls are labelled, and text contrast meets WCAG AA.
- Screenshots have been reviewed against the design direction and the problems fixed.

## Looking at it

Run the real product and use it as its user would. Use whichever browser tool is available: a built-in browser, a browser MCP server, or Playwright installed in the project.

Take screenshots and open them. Reading the code does not tell you how a page looks. Judge what you see: is the most important thing obvious, do spacing and alignment feel deliberate, does it look made for this product, would you show it to someone?

Fix the biggest problems first, then look again. One honest round is the minimum. Stop when a fresh look turns up only matters of taste.

With no way to open a browser, leave the visual criteria open or mark them `[!]`. Do not pass them from code alone. For mobile, desktop and terminal interfaces, apply the same idea with a simulator, the running app, or captured output.
