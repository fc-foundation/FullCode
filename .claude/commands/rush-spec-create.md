---
description: Draft or update a feature spec in docs/specs/<project>/
argument-hint: <project> <feature-name> [short description]
---

Arguments: `$ARGUMENTS`. The first word is `<project>`, the second is `<feature-name>`, and anything after that is a short description.

Specs live at `docs/specs/<project>/<NNN>-<feature-name>/current-spec.md`, for example `docs/specs/infra/003-identity-resource-group/current-spec.md`. Use lowercase kebab-case for both names.

1. Resolve the project:
   - If `docs/specs/<project>/` exists, use it.
   - If it doesn't exist, or the project seems to have been left out, list the existing project folders and confirm with the user before creating a new one.
2. Look for an existing folder matching `docs/specs/<project>/<NNN>-<feature-name>/`.
   - If found, update its `current-spec.md`.
   - If not found, set `<NNN>` to the highest index already used in that project folder plus 1, zero-padded to 3 digits (`001` for a new project). Each project has its own numbering. Create `docs/specs/<project>/<NNN>-<feature-name>/current-spec.md` from `docs/specs/TEMPLATE.md`.
3. Write the spec:
   - Use the description (if any) as the starting point for the problem/goal.
   - Fill in Problem, Goals, Non-goals, and Requirements as best you can from what's given.
   - Ask up to 3 clarifying questions only if something material is missing or ambiguous — otherwise make reasonable assumptions and note them under Open questions.
   - When referring to a spec in another project, include the project (e.g. `infra/004-terraform`), since indexes repeat across projects.
   - Leave Status as `draft` unless the user says otherwise.

Do not write or edit any code in this command — spec only.
