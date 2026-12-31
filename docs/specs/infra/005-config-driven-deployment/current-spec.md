# Config-Driven Deployment

Status: done

> **Extended by `006-multi-subscription-targets`:** a target in a subscription other than the environment's default is named `<environment>-<alias>-<region>`, and a config file can set `workload`, which was fixed at `fc` and still defaults to it. This changes requirements 1, 2, 4, 5 and 6, and the non-goal of one identity and state backend per environment.

## Problem

`004-terraform` deploys infrastructure from one Terraform root per environment (`infra/terraform/environments/<env>/`). Environment, region and instance are hardcoded as `locals` in that root's `main.tf` (`dev` / `eastus2` / `001`). There are two problems with this:

- **Adding a deployment means copying code.** Deploying to a new environment or a second region means copying the root folder and editing its locals. Each copy then drifts from the others separately.
- **The deploy target isn't something you can point the pipeline at.** `terraform-deploy.yml` chooses a folder by environment name and has no idea of region. The same environment can't be deployed to more than one region without adding another folder, and nothing records which environment/region pairs exist except the folder tree.

Operators need a deployment to be driven by a configuration file that names the environment and region, so that adding or changing a deployment target is a config change, not a code change.

## Goals

- One configuration file per environment + region pair (e.g. `dev-eastus2`) fully describes a deployment target. Operators don't edit Terraform code to add a target.
- A single shared Terraform root deploys any target when given its configuration file.
- Each environment + region pair has its own Terraform state, so deployments to different regions don't share or lock each other's state.
- The deploy pipeline plans and applies a target chosen by its configuration file.
- The `dev` / `eastus2` target defined in `004-terraform` moves to the new layout and still produces `rg-fc-dev-eus2-001`. It was already applied under `004`, so its resource group has to be tracked by the new state (requirement 8).

## Non-goals

- Deploying more than one region in a single Terraform run or a single state. Each env + region pair is its own deployment.
- Per-region state backends or per-region pipeline identities. Each environment keeps the one identity (`003`) and one state backend (`004`) it already has. Every region in that environment stores its state there under a different key.
- Bootstrapping `test`/`prod` identities, state backends or GitHub Environments. Adding a config file for an environment that hasn't been bootstrapped is allowed, but the pipeline for it will fail at authentication until that environment is set up (see `003`/`004`).
- Deploying any new resource types. The root still deploys only the main resource group.
- A non-Terraform config format (YAML/JSON). Config files are native `.tfvars`.
- Changing the naming convention, the `naming`/`resource-group` modules, or `lifecycle { prevent_destroy = true }` (`001`, `002`).
- Auto-apply on merge to `main`. Apply stays manual (`004`).

## Requirements

1. **Configuration files.** Deployment targets are defined by `.tfvars` files in `infra/terraform/config/`, one per environment + region pair, named `<environment>-<region>.tfvars` using the full Azure region name (e.g. `dev-eastus2.tfvars`). Each file sets at least:
   - `environment`: `dev`, `test` or `prod`
   - `region`: a key of `region_abbreviations` in `infra/terraform/modules/naming/locals.tf`
   - `instance`: 3-digit instance of the main resource group (e.g. `"001"`)
   - `tags`: map of extra tags. Optional, defaults to `{}`.
2. **File name matches contents.** The pipeline fails before `terraform init` if a config file's name doesn't equal `<environment>-<region>.tfvars` built from the values inside it. This stops a file named for one target from deploying another.
3. **Single shared root.** One deployable root, `infra/terraform/deployment/`, replaces `infra/terraform/environments/dev/`. It declares `environment`, `region`, `instance` and `tags` as input variables. `environment` and `region` are validated against the same allowed values as the naming module, so a bad config fails at plan time with a clear message. It has no hardcoded environment or region, and is only ever run with `-var-file=../config/<target>.tfvars`. It keeps the current provider/backend setup: `azurerm ~> 3.0`, OIDC, partial `azurerm` backend with `use_azuread_auth`, and a committed `.terraform.lock.hcl`.
4. **Same resources and tags as today.** For `dev-eastus2.tfvars` with `instance = "001"`, the root creates `rg-fc-dev-eus2-001` in `eastus2`. Its tags are those in the config file merged with `environment`, `region`, `workload = "fc"` and `managed_by = "terraform"`. Those four are set by the root. A config that sets any of them, in any letter case, fails at plan time (Azure tag names are case-insensitive).
5. **State per target.** The backend state key is `<environment>-<region>.tfstate` (e.g. `dev-eastus2.tfstate`), stored in that environment's existing state backend (from the `TFSTATE_*` variables on the GitHub Environment). Concurrent runs against different targets in the same environment don't block each other on state locks.
6. **Pipeline chooses by config.** `.github/workflows/terraform-deploy.yml` changes so that:
   - **Manual dispatch** takes a `target` input (e.g. `dev-eastus2`) instead of `environment`. The job reads the environment from that config file and runs in the matching GitHub Environment, so the OIDC subject `environment:<env>` still matches `003`'s federated credential. Steps stay the same: init → validate → plan → conftest → apply. Plan and apply both use the target's config file and state key.
   - **Pull requests** plan every config file in `infra/terraform/config/` (a matrix built from the directory listing) when the root, modules, policy, config files or the workflow change. They never apply. Fork PRs are still skipped.
   - The `concurrency` group is per target (`terraform-deploy-<environment>-<region>`), replacing the per-environment group.
   - The plan summary heading names the target.
7. **Adding a target is config-only.** Deploying an already-bootstrapped environment to a new region needs only a new config file. No changes to the root, the modules or the workflow logic.
8. **Replacing the dev root.** `environments/dev/` is removed. `dev` was applied under `004` on 2026-09-27, which created `rg-fc-dev-eus2-001` and recorded it in `dev.tfstate`. The resource group was imported into `dev-eastus2.tfstate` on 2026-12-30, so the first apply of `dev-eastus2` must show no creates or destroys, only an in-place update that adds the `region` tag. `dev.tfstate` is kept as a backup and must not be deployed from. `prevent_destroy` stays in place.
9. **Guardrails kept.** Conftest naming policy runs on every target's plan before apply. There is still no destroy job. Rerunning an apply on an unchanged target gives `No changes.` (`004` R7–R9).
10. **Static checks.** `terraform.yml`'s `fmt-validate` job covers `infra/terraform/deployment` (with `init -backend=false`), and `terraform fmt -check` covers `infra/terraform/config/`.
11. **Documentation.** `infra/terraform/README.md` describes the config file format, how to add a target (new region in an existing environment, versus a new environment that first needs `003`/`004` bootstrap) and how to dispatch plan/apply for a target. `004-terraform`'s "Directory layout" decision is marked as superseded by this spec.

## Open questions

- **Dispatch input type.** GitHub `choice` inputs are a static list in the workflow file, so a new config file would also need a new option. A free-text `target` input checked against `infra/terraform/config/` avoids that, but is easier to mistype. **Resolved:** a free-text `target` input that must match an existing config file, so R7 holds strictly (config-only).
- **Root folder name.** Assuming `infra/terraform/deployment/`. `environments/` is removed instead of reused, because it no longer holds one folder per environment.
- **What goes in config vs. root.** Assuming config holds only per-target values (`environment`, `region`, `instance`, extra `tags`) and `workload` stays fixed at `fc` in the root. Future per-target settings (SKUs, address spaces, etc.) are added as root variables and set in config files as resources are added.
- **State backend region.** A target in a region other than the backend's (e.g. `dev-westus2` while state lives in `stfcdeveus2900`) stores state across regions. Assuming that's acceptable, since state is small and per-region backends are a non-goal.
- **PR plan fan-out.** Planning every target on every infra PR is cheap with one target, but grows with the number of targets and needs every referenced environment bootstrapped. A target for a not-yet-bootstrapped environment would fail PR plans. Assuming PRs plan all targets, and config files for environments without bootstrap aren't committed until those environments are set up.

## Implementation notes

- **R1, R7:** `infra/terraform/config/dev-eastus2.tfvars`. `.gitignore` ignored every `*.tfvars`, so it now has an exception for `infra/terraform/config/*.tfvars`. These files are committed and must not contain secrets.
- **R2, R6:** `scripts/Get-DeploymentTargets.ps1` resolves one target or all of them, checks each file name against its contents, and outputs the job matrix. It reads `environment` and `region` as unindented `key = "value"` lines, not with a full HCL parser.
- **R3, R4, R8:** `infra/terraform/deployment/` was moved from `environments/dev/`, with the lock file unchanged. Allowed values for `environment`, `region` and `instance` are checked by `modules/naming` instead of being copied into the root.
- **R5, R6, R9:** `terraform-deploy.yml` has a `targets` job with no Azure access, followed by a `plan-apply` matrix job with one entry per target. Only `plan-apply` has `id-token: write`.
- **R10:** `terraform.yml` validates the new root and checks the format of `config/`.
- **R11:** `infra/terraform/README.md`, `scripts/README.md` and the `004` spec are updated. `New-TerraformStateBackend.ps1` no longer outputs `StateKey`, because state keys now belong to targets.
- **Verified locally:**
  - `fmt -check`, `init -backend=false`, `validate` and `actionlint` 1.7.7 pass.
  - `terraform test` with a mocked `azurerm` provider plans only `rg-fc-dev-eus2-001` in `eastus2` with the expected tags. Changing only the region to `westus2` gives `rg-fc-dev-wus2-001`. A bad environment, region, instance or reserved tag fails with a clear message.
  - The resolver rejects unknown, malformed and mismatched targets, and missing or duplicate keys.
- **Verified in the pipeline (2026-12-29):** PR run [52587775381](https://github.com/fc-foundation/FullCode/actions/runs/52587775381) planned `dev-eastus2` through OIDC and the remote backend, and passed conftest.
- **Applied locally (2026-12-30), not through the pipeline:**
  - The first apply failed because `rg-fc-dev-eus2-001` already existed but wasn't in `dev-eastus2.tfstate`. It was imported with `terraform import` (R8).
  - The operator then applied the plan (0 to add, 1 to change, 0 to destroy), which added the `region` tag. A new plan against the remote state shows `No changes.`
- **Pipeline deployment verified (2026-12-30), so Status moves to `done`:** `workflow_dispatch` run [52782041514](https://github.com/fc-foundation/FullCode/actions/runs/52782041514) of `dev-eastus2` on `main` showed `No changes.`, passed conftest, and its apply finished with 0 added, 0 changed, 0 destroyed.
