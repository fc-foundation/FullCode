---
description: "Step 4: carry out an approved plan"
argument-hint: <project> <feature-name>
disable-model-invocation: true
---

Arguments: `$ARGUMENTS`. The first word is `<project>` (e.g. `infra`), the second is `<feature-name>`. If only a feature name is given, search every project folder; if it matches in more than one, ask which project is meant.

First read `docs/specs/README.md` (branches, statuses, approving, the board) and `docs/specs/PROJECT-RULES.md`. Find the spec folder matching `docs/specs/<project>/<NNN>-<feature-name>/` (e.g. `docs/specs/infra/003-identity-resource-group/`). If it isn't on the current branch, look for it as described under "Finding a spec" in the README. Switch to the spec's branch, unless there are uncommitted changes that belong to something else: then stop and ask what to do with them. Read its `current-spec.md` and `current-plan.md`. If there is no matching folder on any branch, or no plan, stop and say which command creates it.

1. Check that work can start:
   - Every spec under `Depends on` must be `done`. If one isn't, stop and say so.
   - The spec must be `approved` or `in-progress`. If it isn't, stop and say what it needs first.
   - Plan `in-review`: summarize it and ask the user whether they approve it. If they do, do the steps under Approving in the README and continue. Otherwise stop.
   - Plan `draft` or `done`: stop and say so.
   - Plan `approved` or `in-progress`: continue. If any step under Approving in the README hasn't been done yet, do it first.
2. Set the spec and the plan to `in-progress`, and move the unfinished stories to In progress.
3. Start at the first unchecked step, so that work picks up where it left off. Follow the steps in order, and check off each one in `current-plan.md` once it's finished and verified. Approving the plan approves the actions its steps name, including commits, pull requests, board updates and deployments, but nothing else.
4. Before opening a pull request, run every check the plan lists for it. Don't open it while one is failing.
5. Never merge a pull request. Stop at each step marked **You**, and say what the user needs to do. They can reply or type this command again to continue.
6. If something doesn't go as planned, small fixes that keep the same outcome are fine; add them under Notes in the plan. Stop if the approach, the resources, the cost or a requirement would change: update the plan (and the spec, if a requirement changes), set what changed back to `in-review`, and ask the user to approve it.
7. When everything is built and deployed, run `/rush-spec-check <project> <feature-name>`:
   - **Every requirement met:** copy the result into the plan under Check result, then set the spec and the plan to `done`. If the spec names another one under `Replaces`, set that one to `replaced` and add its `Replaced by:` line.
   - **Anything else:** fix it and check again. If a requirement can't be met as written, stop and ask the user to change the requirement. Never set `done` while one isn't met.
8. Keep the stories in the right column as the work moves, and summarize what changed and where. If work remains, leave the spec and the plan `in-progress` and say what's left.

Do not use Plan Mode: the plan is already written and approved.
