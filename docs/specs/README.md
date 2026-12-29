# Specs

Specs are grouped by project, with one folder per feature: `docs/specs/<project>/<NNN>-<feature-name>/`. Each contains a `current-spec.md` that follows [TEMPLATE.md](TEMPLATE.md).

- `<project>` is the area of the repo the spec belongs to, in lowercase kebab-case.
- `<NNN>` is a zero-padded 3-digit index, assigned when the spec is created: the highest index in that project plus 1. Each project numbers its specs separately, starting at `001`.

Projects:
- [infra/](infra/) — Azure infrastructure, Terraform and the deployment pipeline.

Workflow:
1. `/rush-spec-create <project> <feature-name>` — draft or update the spec.
2. `/rush-spec-implement <project> <feature-name>` — plan against the spec (Plan Mode), then implement on approval.
3. `/rush-spec-plan <project> <feature-name>` — save the approved plan into `<spec-folder>/plan.md` and track it on the repo's GitHub Project board.
4. `/rush-spec-clarify <project> <feature-name>` — read-only check for drift between the spec and the current code.

Specs stay in the repo as the source of truth; update them when requirements change rather than letting them go stale.
