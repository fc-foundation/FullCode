# FullCode

FullCode Network Foundation and Site.

## Spec-driven development

Specs live in `docs/specs/<project>/<NNN>-<feature-name>/current-spec.md`, grouped by project (e.g. `infra`) with one folder per feature. Before working on a spec, read `docs/specs/README.md`: it defines the statuses, branches, approvals, and how stories are tracked on the GitHub Project board. Every spec, plan and change follows `docs/specs/PROJECT-RULES.md`.

Commands, in order. Each takes `<project> <feature-name>`:
1. `/rush-spec-create` — write or update the spec.
2. `/rush-spec-clarify` — settle the spec's open questions with the user.
3. `/rush-spec-plan` — write `current-plan.md` in the spec's folder.
4. `/rush-spec-implement` — carry out the approved plan.
5. `/rush-spec-check` — read-only check of the result against every requirement. Also finds drift between a finished spec and the code.

- Never set a spec or plan to `approved` unless the user says they approve it, and never implement a plan that isn't approved.
- Only the user can start `/rush-spec-implement`, by typing it. If they ask for it in other words, tell them to type it.
- Never set a spec to `done` until `/rush-spec-check` shows every requirement met.
- Small changes don't need a spec (see "When you need a spec" in the README), but all work gets a work item on the board.

Specs are the source of truth: update them when requirements change instead of letting them drift from the code.
