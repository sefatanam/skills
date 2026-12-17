---
name: ms-dev
description: Sefat's combined code style and review style for the MS project, an ASP.NET Core plus Angular 11 repo (TypeScript 4.0, RxJS 6, ESLint, Prettier) with a ClientApp/.eslintrc.new-code.json. Covers writing, fixing, refactoring, testing, reviewing and committing code, what the reviewer accepts and sends back (120 merged MRs), and how a senior developer's accepted client MRs are shaped (34 merged MRs). Use before planning, writing, fixing, refactoring, testing, reviewing or committing code in any branch or worktree of that repo, including small fixes and tickets, and whenever Sefat asks for "my code style" or "my review style". Not for other repositories.
metadata:
  author: sefatanam
  version: "1.0.0"
---

# MS dev

Write code that passes CI, that Sefat would have written, and that the reviewer accepts without sending back.

This applies only to an Angular 11 plus .NET checkout with a `ClientApp/.eslintrc.new-code.json`. Anywhere else, say so and stop.

If `references/local.md` exists, read it now. `references/local-review.md` and `references/local-backend.md`, if present, hold the MRs behind the review patterns and the backend specifics. They are gitignored and hold the project's names, paths and exceptions. This skill is published, so never copy from the `local*` files into its other files.

## Precedence

1. What Sefat says in this conversation.
2. The checkout's `AGENTS.md` and its config files. They can change per branch, so if one disagrees with this skill, follow it and mention the drift.
3. This skill.
4. The surrounding code.
5. Generic Angular or TypeScript advice and skills. These usually assume modern versions that do not compile here.

Rules carry a tag, so you know how hard to hold them:

- **[enforced]** a compiler or CI fails without it.
- **[project]** written in `AGENTS.md`.
- **[stated]** Sefat said it.
- **[observed]** inferred from Sefat's commits or past sessions. A default: depart from it with a reason.
- **[reviewed]** a reviewer asked for it in 3 or more merged MRs. Treat it as a rule. [references/review-patterns.md](references/review-patterns.md) has the evidence.
- **[habit]**, **[common]**, **[seen]**, **[avoid]** how accepted client MRs were shaped: in 10 or more, 5 to 9, 2 to 4 of 34 MRs, or a habit that breaks a project rule and must not be copied. [references/accepted-mr-habits.md](references/accepted-mr-habits.md) has the evidence.

## Read what the change needs

| Changing or reviewing | Read first |
|---|---|
| `.ts`, `.html`, `.css`, specs, i18n | [references/angular-typescript.md](references/angular-typescript.md) |
| `.cs`, SQL scripts, API contracts | [references/backend.md](references/backend.md) |
| Planning a change, reviewing a diff, or before handing over any change | [references/review-patterns.md](references/review-patterns.md): what the reviewer accepts and sends back |
| Planning a ticket, or writing Angular or TypeScript client code | [references/accepted-mr-habits.md](references/accepted-mr-habits.md): where the fix goes, templates, null handling, specs; and [references/idioms.md](references/idioms.md) for code patterns |
| Before handing over client changes, or any lint question | [references/lint-format.md](references/lint-format.md) |

## Solving an issue

1. If `trail` is installed, run `trail ask "<ticket words>" --source`. Earlier sessions may have ruled out the obvious fix.
2. Find the cause before editing. If reading cannot prove it, say what runtime evidence is needed. A value that looks empty may be valid: `'0'` can be a real selection.
3. Check the callers of anything shared.
4. Look for an existing helper, pipe, constant, component or type, and check that it is correct for this input before reusing it. Do not duplicate logic: if it exists in two places, extract it once.
5. Keep the diff to the ticket's lines. Note anything else worth fixing for a follow-up ticket instead of fixing it here.
6. Make the change under the rules below.

## How Sefat wants code shaped

- **[stated]** Prefer a short inline read over a new state field that mirrors it. This does not license method calls in templates.
- **[stated]** Reusable helpers live in a util folder, not beside the component.
- **[observed]** Use the project's existing utils folder. Do not create a second utils root. A helper with a single consumer can stay a private method of that component.
- **[observed]** Fix at the narrowest point that owns the problem: the subscriber before the shared emitter, scoped CSS before `styles.css`, a guard in the service before each caller.
- **[observed]** A rule used in several places gets one pure function and a spec. Keep an old entry point as a thin delegate when callers should not change.
- **[observed]** Loaders load. They do not set defaults or overwrite saved user choices.
- **[observed]** Several small readable templates beat one generic template with a switch and a bag of optional inputs.
- **[observed]** Use guard clauses with braces, descriptive names and few comments. A comment explains why.
- **[reviewed]** Simplify: drop redundant checks, needless `async`, one-use variables and extra arrays. Prefer `for...of`, optional chaining and a `switch` over a long `if` chain.
- **[observed]** In a legacy file, match its naming (`_service` or `service`) and layout. Do not modernise or reformat lines the ticket does not need.

## Shipping

- **[project]** The branch is the ticket key alone, cut from `develop`. The commit subject is `<KEY> <ticket title in the ticket's language>`, with no colon after the key. Changes land by MR, and nothing is force pushed.
- **[project]** Write tests with the change. Logic gets a spec, including the failing value. A pure CSS, constant or config tweak does not need one. Say which you chose. Run the build and test commands in `AGENTS.md`.
- **[observed]** Each commit compiles by itself. Stage by explicit path, because config files often hold local-only edits.
- Commit, push or open an MR only when asked. Run `trail check` first if it is installed.

## Reviewing a diff or branch

When Sefat asks for a review, check the diff against the rules above and [references/review-patterns.md](references/review-patterns.md), then run the changed-lines check in [references/lint-format.md](references/lint-format.md). Do not edit the code unless asked.

Report each finding as `file:line`, the rule it breaks with its tag, and what to change. Put the most serious first. Say when a rule is only **[observed]** and the code has a reason to depart from it.

## Handing over

Before you report, review your own diff as the reviewer would: work through the checklist at the end of [references/review-patterns.md](references/review-patterns.md) and the "Before handover" list in [references/accepted-mr-habits.md](references/accepted-mr-habits.md). Cut anything the ticket did not need, and offer a follow-up ticket for what you left.

Report in a few lines:

- what changed and why there;
- which checks ran, with results, and which did not;
- any rule you departed from, and why;
- anything that still needs a check in the browser, such as overflow, long German text or the empty and error states, and whether you saw it or not.

When Sefat corrects the style or the review feedback, offer to add the correction as **[stated]**: general rules here, project details in `references/local.md`.
