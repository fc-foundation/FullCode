---
description: "Step 1: write or update a feature spec for the user to review"
argument-hint: <project> <feature-name> [short description]
---

Arguments: `$ARGUMENTS`. The first word is `<project>`, the second is `<feature-name>`, and anything after that is a short description.

Specs live at `docs/specs/<project>/<NNN>-<feature-name>/current-spec.md`, for example `docs/specs/infra/003-identity-resource-group/current-spec.md`. Use lowercase kebab-case for both names.

First read `docs/specs/README.md` (branches, statuses, approving, stories) and `docs/specs/PROJECT-RULES.md`.

1. Resolve the project:
   - If `docs/specs/<project>/` exists, use it.
   - If it doesn't exist, or the project seems to have been left out, list the existing project folders and confirm with the user before creating a new one.
2. Look for an existing folder matching `docs/specs/<project>/<NNN>-<feature-name>/`, on the current branch, on `origin/main` and on the spec's own branch (see "Finding a spec" in the README):
   - **Not found:** this is a new spec. Set `<NNN>` to the highest index used in that project plus 1, zero-padded to 3 digits (`001` for a new project). Each project has its own numbering. Count the specs that are still on their own branches too: `git branch -a --list "*feature/<project>-*"`.
   - **Found, not finished:** update it.
   - **Found, `done`:** update it if this is a change to the same feature. If the purpose is different, or it takes over from the whole spec, suggest a new spec that names this one under `Replaces`, and ask which the user wants.
   - **Found, `replaced`:** stop and point to the spec that replaced it.
3. Switch to the spec's branch, or create it from the latest `origin/main`, as described under Branches in the README. If there are uncommitted changes that belong to something else, stop and ask what to do with them.
4. Write the spec, following `docs/specs/TEMPLATE.md`:
   - Use the description (if any) as the starting point for the story and the problem.
   - Look things up in the code, the other specs and Azure (read-only) before asking about them.
   - Fill in every section as best you can from what's given. Write at least one story, and say how each requirement is proven.
   - List the specs that must be done first under `Depends on`.
   - Ask up to 3 clarifying questions only if something material is missing or ambiguous — otherwise make reasonable assumptions and note them under Open questions.
   - When referring to a spec in another project, include the project (e.g. `infra/004-terraform`), since indexes repeat across projects.
5. Check the spec before showing it: every requirement can be tested, nothing contradicts another spec, and it follows the project rules. If it needs an exception to a rule, say so under Open questions, with the rule's number and the reason.
6. Set the spec's Status:
   - `draft` if a question only the user can answer is still open, otherwise `in-review`.
   - If you changed the requirements of a spec that was `approved`, `in-progress` or `done`, set it back to `in-review`. If its `current-plan.md` is `approved` or `in-progress`, set that back to `in-review` too, because it was written for the old requirements. If the spec was `done`, add a new story for the change, because the old one is finished.
   - Never set `approved` yourself. Only do it when the user says they approve the spec.
7. Finish by linking the spec and listing the assumptions, open questions and rule exceptions the user should check:
   - If it's `draft`, point to `/rush-spec-clarify <project> <feature-name>`.
   - If it's `in-review`, ask the user to approve it or say what to change. If they approve it, do the steps under Approving in the README, then point to `/rush-spec-plan <project> <feature-name>`. Don't start the plan until they ask.

Do not write a plan, or write or edit any code, in this command — spec only.
