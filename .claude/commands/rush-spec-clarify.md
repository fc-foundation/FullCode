---
description: Read-only check for drift between a spec and the current code
argument-hint: <project> <feature-name>
---

Arguments: `$ARGUMENTS`. The first word is `<project>` (e.g. `infra`), the second is `<feature-name>`. If only a feature name is given, search every project folder; if it matches in more than one, ask which project is meant.

Find the spec folder matching `docs/specs/<project>/<NNN>-<feature-name>/` (e.g. `docs/specs/infra/003-identity-resource-group/`) and read its `current-spec.md`. If no matching folder exists, stop and say so. For each item in its Requirements section, check whether the current code satisfies it.

Report, per requirement: met / partially met / not met / can't tell, with a one-line reason and a file reference where relevant.

This is read-only — do not edit code or the spec. If drift is found, suggest whether the fix is to update the code or update the spec.
