# Multi-Subscription Deployment Targets

Status: done

## Problem

An environment can only be deployed to one Azure subscription. `infra/005-config-driven-deployment` names a target `<environment>-<region>` and runs it in the GitHub Environment called `<environment>`, which holds a single set of subscription, identity and state backend values. All `dev` targets therefore go to the `FullCode` subscription.

Operators need a second Development deployment in the `ZephyrWebbedDevelopment` subscription, running alongside the current one. That subscription is in a different Microsoft Entra tenant, so the existing pipeline identity and state backend can't serve it.

## Goals

- Development deploys to `ZephyrWebbedDevelopment` through the existing pipeline, as its own target.
- The current `dev-eastus2` target keeps its name, state, GitHub Environment and resources.
- The two deployments share no credentials, identity or state.
- The workload token is a setting of each target. Both dev targets use `fc`.
- Adding another subscription later needs bootstrap and a config file, not code changes.

## Non-goals

- Moving or retiring the `FullCode` dev deployment.
- Deploying to `ZephyrWebbedProduction`, or setting up `test`/`prod`.
- Adding a new environment name. Both deployments are `dev`, so the `dev`/`test`/`prod` rule in `infra/001-infrastructure-naming` is unchanged. Only its workload token rule changes (requirement 11).
- Deploying one target to several subscriptions in a single Terraform run.
- Deploying any new resource types.
- Splitting plan and apply into separate jobs, or adding approvals.

## Requirements

1. **Optional subscription alias.** A config file may set `subscription_alias`, a short lowercase alphanumeric name for a subscription other than the environment's default. The shared root declares it as an optional variable, and a value in any other format fails validation. It doesn't affect resource names or tags.
2. **Target and file names.** With an alias, the target is `<environment>-<alias>-<region>`; without one it stays `<environment>-<region>`. The new target is `dev-zephyr-eastus2`, in `infra/terraform/config/dev-zephyr-eastus2.tfvars`. `scripts/Get-DeploymentTargets.ps1` accepts both forms and still fails if the file name doesn't match the values inside.
3. **One GitHub Environment per environment and subscription.** The target script also outputs the GitHub Environment name: `<environment>-<alias>` with an alias, otherwise `<environment>`. The deploy job runs in that GitHub Environment, so `dev-zephyr-eastus2` uses `dev-zephyr` and its own six `AZURE_*` and `TFSTATE_*` variables.
4. **Separate state and locking.** The state key stays `<target>.tfstate`, in the state backend of the target's own subscription. The workflow's `concurrency` group uses the full target name, so the two dev targets don't queue behind each other.
5. **Identity bootstrap.** `scripts/New-IdentityResourceGroup.ps1` takes the GitHub Environment name as a parameter separate from `-Environment`, and uses it in the federated credential's subject and name. For the new target the subject ends in `environment:dev-zephyr`. Resource names still use `dev`, and `-Workload fc` gives `rg-fc-dev-eus2-000` and `id-fc-dev-eus2-000`. Re-running it for the existing `dev` identity changes nothing.
6. **State backend bootstrap.** The `Microsoft.Storage` resource provider is registered in the new subscription first; the script's storage name check fails without it. `scripts/New-TerraformStateBackend.ps1` is then run against the new subscription with `-Workload fc`, `-ResourceGroupInstance 900` and `-StorageAccountInstance 901`, which gives `rg-fc-dev-eus2-900` and `stfcdeveus2901`. Storage account names are unique across Azure, and `stfcdeveus2900` belongs to the `dev-eastus2` deployment.
7. **Bootstrap order.** PRs plan every config file, so `dev-zephyr-eastus2.tfvars` comes after the bootstrap:
   1. Update `New-IdentityResourceGroup.ps1` (requirement 5). Unchanged, it would create an identity that trusts `dev`, not `dev-zephyr`.
   2. Sign in to the `ZephyrWebbedDevelopment` tenant and run it, creating a new federated identity with `Contributor` on that subscription. The existing identity can't be reused across tenants.
   3. Register `Microsoft.Storage` and create the state backend (requirement 6). The script grants the identity from step 2 access to the state.
   4. Create the `dev-zephyr` GitHub Environment and set its six variables.
   5. Open the PR with the workflow, script and root changes and the config file. Its plan is the first test of the new identity.
   6. Merge, then dispatch `dev-zephyr-eastus2` from `main`.
8. **Result.** The first plan of `dev-zephyr-eastus2` shows one resource to add, `rg-fc-dev-eus2-001` with the tag `workload = "fc"`, in `ZephyrWebbedDevelopment`, and passes the naming policy. After the apply, a second run shows `No changes.`
9. **No effect on current dev.** After the change, a plan of `dev-eastus2` shows `No changes.`
10. **Documentation.** `infra/terraform/README.md` covers the alias, the workload setting, the naming of targets and GitHub Environments, and how to add a subscription. These specs get a short note pointing here:
    - `infra/001-infrastructure-naming`: the workload token is set per target and can be `fc` or `zw` (its requirement 3).
    - `infra/003-identity-resource-group`: the federated subject uses the GitHub Environment name, which can differ from `-Environment`.
    - `infra/004-terraform`: an environment can have more than one state backend and set of GitHub Environment variables.
    - `infra/005-config-driven-deployment`: target naming, the `workload` setting, state keys, GitHub Environment selection and the `concurrency` group (its requirements 1, 2, 4, 5 and 6), and its non-goal of one identity and state backend per environment.
11. **Workload per target.** A config file may set `workload`, which is used in resource names and the `workload` tag. It defaults to `fc`, so `dev-eastus2.tfvars` doesn't change; `dev-zephyr-eastus2.tfvars` sets `fc` explicitly. The naming module and `infra/policy/naming.rego` accept only `fc` and `zw`, and any other value fails at plan time. No current target uses `zw`.
12. **Replacing the `zw` deployment.** `dev-zephyr-eastus2` was first deployed with `zw`, which was a mistake. Changing the workload renames every resource, which Azure can't do in place, so they are recreated in this order:
    1. Bootstrap a new identity and state backend with `fc` (requirements 5 and 6), leaving the `zw` ones in place.
    2. Point `AZURE_CLIENT_ID`, `TFSTATE_RESOURCE_GROUP` and `TFSTATE_STORAGE_ACCOUNT` on the `dev-zephyr` GitHub Environment at them.
    3. Only then open the PR that sets `workload = "fc"`. The new state backend is empty, so the plan shows one resource to add. Against the old state it would be a replacement, which `prevent_destroy` blocks.
    4. Merge, deploy, and confirm requirement 8. Don't deploy this target between steps 2 and 4.
    5. Delete the old identity's role assignments, then `rg-zw-dev-eus2-000`, `rg-zw-dev-eus2-001` and `rg-zw-dev-eus2-900`.

## Open questions

None are open. Resolved on 2026-12-30, with the workload, naming and storage answers revised on 2026-12-31:

- **Alias.** `zephyr`. It appears in the target, state key and GitHub Environment names, so changing it after the first apply means moving state.
- **Workload.** `fc`, the same as `dev-eastus2`. It was briefly `zw` (requirement 12). The alias stays `zephyr`: it names the target, state key and GitHub Environment, and isn't part of resource names.
- **Region and instance.** `eastus2` and `001`, the same as the current dev deployment. Both subscriptions contain `rg-fc-dev-eus2-000`, `-001` and `-900`, and an identity named `id-fc-dev-eus2-000`, so check the subscription, not just the name.
- **Operator access.** The operator is `Owner` on `ZephyrWebbedDevelopment`, which is enough for both bootstrap scripts.
- **Existing workloads.** `ZephyrWebbedDevelopment` holds nothing except this deployment, so subscription-wide `Contributor` for the pipeline affects nothing else today.
- **State storage name.** `stfcdeveus2901` was available when checked. If it has been taken by the time of the bootstrap, use another `9xx` instance.
- **Who can deploy.** `dev-zephyr` has no protection rules, the same accepted risk as `dev` in `infra/004-terraform`. Revisit before the subscription holds anything important or another contributor joins.

## Implementation notes

- **R1, R2, R3:** `scripts/Get-DeploymentTargets.ps1` reads the optional `subscription_alias`, checks the file name against it, and adds `github_environment` to the job matrix. The alias is declared in `infra/terraform/deployment/variables.tf` only so that config files can set it.
- **R3, R4:** `terraform-deploy.yml` takes its GitHub Environment from `github_environment` and its `concurrency` group from the target name.
- **R5:** `scripts/New-IdentityResourceGroup.ps1` has a mandatory `-GithubEnvironment`, which must be `-Environment` or start with `<Environment>-`. For `dev` it still produces the credential name and subject of the live `dev` identity.
- **R11:** `workload` is passed from the root through `modules/resource-group` to `modules/naming`. The allowed tokens are in `modules/naming/variables.tf` and `infra/policy/naming.rego`, which have to be kept in sync.
- **First deployed with the workload `zw` (replaced, see requirement 12).** The `zw` names in the notes below are from that deployment.
- **Bootstrapped (R6, R7, 2026-12-30).** The operator ran the bootstrap from a local wrapper script. Checked afterwards with `az`:
  - `id-zw-dev-eus2-000` trusts only `environment:dev-zephyr`. Its only roles are `Contributor` on the subscription and `Storage Blob Data Contributor` on `stzwdeveus2900`.
  - `stzwdeveus2900` uses TLS 1.2 and HTTPS only, with no public blob access, versioning on and 30-day soft delete. The `tfstate` container is private.
  - The `dev-zephyr` GitHub Environment exists with its six variables.
- **Verified locally:**
  - A plan of `dev-eastus2` against its real state shows `No changes.` (R9).
  - A plan with the new target's settings and local state shows only `rg-zw-dev-eus2-001` to add, and passes conftest.
  - Bad aliases, workloads, file names and target names are rejected.
- **Verified in the pipeline (2026-12-30):**
  - PR run [52842181331](https://github.com/fc-foundation/FullCode/actions/runs/52842181331) showed 1 to add for `dev-zephyr-eastus2` and `No changes.` for `dev-eastus2` (R8, R9). The first plan in the new subscription took about 3.5 minutes, because the `azurerm` provider registered its resource providers there.
  - `workflow_dispatch` run [52843836983](https://github.com/fc-foundation/FullCode/actions/runs/52843836983) on `main` created `rg-zw-dev-eus2-001` in `ZephyrWebbedDevelopment`.
  - A second dispatch, run [52844098452](https://github.com/fc-foundation/FullCode/actions/runs/52844098452), showed `No changes.` (R8).
- **Switched from `zw` to `fc` (R12, 2026-12-31), so Status moves to `done`:**
  - The new identity `id-fc-dev-eus2-000` and state storage `stfcdeveus2901` were bootstrapped, and the `dev-zephyr` GitHub Environment was pointed at them.
  - PR run [52973880958](https://github.com/fc-foundation/FullCode/actions/runs/52973880958) showed 1 to add for `dev-zephyr-eastus2` and `No changes.` for `dev-eastus2` (R8, R9).
  - `workflow_dispatch` run [52976850597](https://github.com/fc-foundation/FullCode/actions/runs/52976850597) created `rg-fc-dev-eus2-001`, and run [52977053482](https://github.com/fc-foundation/FullCode/actions/runs/52977053482) showed `No changes.` (R8).
  - The old identity's role assignments and `rg-zw-dev-eus2-000`, `-001` and `-900` were deleted. Run [52978913669](https://github.com/fc-foundation/FullCode/actions/runs/52978913669) afterwards still showed `No changes.`
