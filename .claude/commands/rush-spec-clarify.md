---
description: "Step 2: settle a spec's open questions with the user and write the answers into the spec"
argument-hint: <project> <feature-name>
---

Arguments: `$ARGUMENTS`. The first word is `<project>` (e.g. `infra`), the second is `<feature-name>`. If only a feature name is given, search every project folder; if it matches in more than one, ask which project is meant.

First read `docs/specs/README.md` (branches, statuses, approving) and `docs/specs/PROJECT-RULES.md`. Find the spec folder matching `docs/specs/<project>/<NNN>-<feature-name>/` (e.g. `docs/specs/infra/003-identity-resource-group/`). If it isn't on the current branch, look for it as described under "Finding a spec" in the README. Switch to the spec's branch, unless there are uncommitted changes that belong to something else: then stop and ask what to do with them. Read its `current-spec.md`. If there is no matching folder on any branch, stop and say so.

1. Check the spec's Status:
   - `draft` or `in-review`: continue.
   - `approved` or `in-progress`: say that changing it means approving it again, and ask whether to go on.
   - `done` or `replaced`: stop and say so. A change to a finished spec starts with `/rush-spec-create`. To compare it with the code, use `/rush-spec-check`.
2. Find what still needs settling:
   - everything under Open questions
   - requirements that are vague, can't be tested, or don't say how they're proven
   - missing security, cost or dependency details
   - conflicts with the project rules or another spec
   - what should happen when something fails, if that matters and the spec doesn't say
   - assumptions that would be expensive or hard to undo if they're wrong
3. Answer what you can yourself from the code, the other specs and read-only checks. Only ask about things that are the user's to decide.
4. Ask the user, most important first and at most 4 questions at a time. Use everyday words, say why each one matters, and recommend an answer.
5. Write each answer into the spec: update every requirement, story or cost it affects, remove the question from Open questions, and add the choice and the reason under Decisions. Leave nothing in the spec that contradicts the answer.
6. Set the Status to `in-review`, or `draft` if a question only the user can answer is still open. If requirements changed and `current-plan.md` is `approved` or `in-progress`, set that back to `in-review` too. Never set `approved` yourself.
7. Finish by linking the spec, saying what changed, and listing any assumptions that are left. If nothing needed settling, say so. If it's `in-review`, ask the user to approve it or say what to change. If they approve it, do the steps under Approving in the README, then point to `/rush-spec-plan <project> <feature-name>`. Don't start the plan until they ask.

In this command, edit only the spec and the plan's Status. Don't write a plan, or write or edit any code.
