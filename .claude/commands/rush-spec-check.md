---
description: "Step 5: check the finished work, or any finished spec, against every requirement (read-only)"
argument-hint: <project> <feature-name>
---

Arguments: `$ARGUMENTS`. The first word is `<project>` (e.g. `infra`), the second is `<feature-name>`. If only a feature name is given, search every project folder; if it matches in more than one, ask which project is meant.

First read `docs/specs/PROJECT-RULES.md`. Find the spec folder matching `docs/specs/<project>/<NNN>-<feature-name>/` (e.g. `docs/specs/infra/003-identity-resource-group/`) and read its `current-spec.md`, and its `current-plan.md` if there is one. Check the code on the current branch. If the spec isn't there, look for it as described under "Finding a spec" in `docs/specs/README.md`, and ask whether to switch. If there is no matching folder on any branch, nothing has been built for it yet, or it's `replaced`, stop and say so.

1. Check each item in the Requirements section against what exists now, not against what the plan or an earlier report says. Read the code, and look at the evidence the requirement names under "Proven by", such as a test, a plan, a workflow run or a read-only Azure check. Older specs don't have "Proven by", so use the requirement's own wording.
2. Check that the result also follows the spec's Decisions and the project rules, and doesn't include anything the spec doesn't ask for.
3. Report a table with one row per requirement: met / partly met / not met / can't tell, a one-line reason, and a link to the file or run that shows it. Then list anything found in step 2. Say which branch and which targets you checked.
4. Give the verdict. The check passes only if every requirement is met. "Can't tell" isn't a pass, so say what's needed to find out. For everything else, suggest whether to fix the code or change the spec.

This is read-only: don't edit code, the spec or the plan, and don't change Azure or GitHub. When `/rush-spec-implement` runs this check, it records the result in the plan.
