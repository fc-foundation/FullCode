# FullCode

FullCode Network Foundation and Site.

## Spec-driven development

Specs live in `docs/specs/<project>/<NNN>-<feature-name>/current-spec.md`, grouped by project (e.g. `infra`) with one folder per feature (see `docs/specs/README.md` and `docs/specs/TEMPLATE.md`).

Workflow:
- `/rush-spec-create <project> <feature-name>` — draft or update a spec.
- `/rush-spec-implement <project> <feature-name>` — enter Plan Mode against the spec, then implement on approval.
- `/rush-spec-plan <project> <feature-name>` — save the approved plan into the spec's folder and track it on the repo's GitHub Project board.
- `/rush-spec-clarify <project> <feature-name>` — read-only drift check between spec and code.

Specs are the source of truth: update them when requirements change instead of letting them drift from the code.
