---
description: "Step 3: write the implementation plan for an approved spec, for the user to review"
argument-hint: <project> <feature-name>
---

Arguments: `$ARGUMENTS`. The first word is `<project>` (e.g. `infra`), the second is `<feature-name>`. If only a feature name is given, search every project folder; if it matches in more than one, ask which project is meant.

First read `docs/specs/README.md` (branches, statuses, approving) and `docs/specs/PROJECT-RULES.md`. Find the spec folder matching `docs/specs/<project>/<NNN>-<feature-name>/` (e.g. `docs/specs/infra/003-identity-resource-group/`). If it isn't on the current branch, look for it as described under "Finding a spec" in the README. Switch to the spec's branch, unless there are uncommitted changes that belong to something else: then stop and ask what to do with them. Read its `current-spec.md`. If there is no matching folder on any branch, stop and say so — don't guess at requirements.

1. Check the spec's Status:
   - `approved`: continue. If any step under Approving in the README hasn't been done yet, do it first. If a question only the user can answer is still open, stop and ask it.
   - `in-review`: list its assumptions and open questions, and ask the user whether they approve the spec. If they do, do the steps under Approving in the README and continue. Otherwise stop.
   - `draft`: stop. It can't be approved until its questions are answered, so list them and point to `/rush-spec-clarify`.
   - `in-progress`: work has started, so say so and ask whether they want to change the plan.
   - `done` or `replaced`: stop and say so. A change to a finished spec starts with `/rush-spec-create`.
2. Explore the code and check anything the plan depends on, read-only. If a requirement can't be met as written, stop and suggest a spec change instead of planning around it. If a spec under `Depends on` isn't `done`, say so, because this plan can't be implemented until it is.
3. Always write the plan to `<spec-folder>/current-plan.md`, following `docs/specs/PLAN-TEMPLATE.md`. Showing it only in the chat is not enough. If a plan exists, update it, or replace it if it's `done` (git keeps the old one).
4. Compare the plan with the spec before showing it, and fix what you find:
   - Every requirement is covered by a step and by a check under Verification, and every step that builds something names the requirements it covers.
   - No step does anything the spec doesn't ask for.
   - The plan follows the project rules.
   - Everything that changes Azure or GitHub, costs money or is hard to undo is listed under "Check before approving".
5. Set the plan's Status to `in-review`, or `draft` if a question only the user can answer is still open. Never set `approved` yourself. Only do it when the user says they approve the plan.
6. Finish by confirming that `current-plan.md` exists, linking it, summarizing the plan in a few lines, and pointing out what's under "Check before approving". Ask the user to approve it or say what to change. If they ask for changes, update `current-plan.md` and keep it `in-review`. If they approve it, do the steps under Approving in the README, then tell them to type `/rush-spec-implement <project> <feature-name>` when they're ready. Don't start implementing yourself.

Do not use Plan Mode: `current-plan.md` is what the user reviews. In this command, edit only `current-plan.md`, plus what the approval steps change. Don't edit code, change Azure, or push.
