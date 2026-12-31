# Azurerm Provider Upgrade

Status: done

## Problem

Terraform uses version 3.117.1 of the `azurerm` provider, the last 3.x release. New Azure features and fixes go into 5.x, currently 5.16.0. Container Apps, Functions and Key Vault come next, and building them on 3.x would mean rewriting parts of them later.

Only a resource group and a virtual network are deployed in each target, so the upgrade affects little now.

## Goals

- Every Terraform root and module that uses `azurerm` is on 5.x, locked to one version.
- No deployed Azure resource changes.
- The Azure services that the configuration needs are registered by Terraform, not by hand.

## Non-goals

- New Azure resources, or changes to existing ones.
- Upgrading Terraform (1.17.3) or conftest.
- Automatic provider updates, such as Dependabot.
- The 5.x preflight validation option. It doesn't support any resource type used here.

## Requirements

1. **Version.** `infra/terraform/deployment`, `modules/resource-group` and `modules/virtual-network` require `azurerm` `~> 5.0`. The upgrade goes straight from 3.x to 5.x, without deploying 4.x in between.
2. **Lock files.** All three folders have a committed `.terraform.lock.hcl` with the same version, 5.16.0, for linux_amd64, windows_amd64, darwin_amd64 and darwin_arm64. `modules/virtual-network` had no lock file before this.
3. **Resource provider registration.** The provider block sets `resource_providers_to_register` to `Microsoft.App` and `Microsoft.Network`. By default, 5.x registers nothing, while 3.x registered about 60 services. Later specs add the services they need to this list.
4. **Bootstrap steps.** `infra/terraform/README.md` no longer lists registering `Microsoft.App` as a manual step, and explains the list in requirement 3. `Microsoft.Storage` stays manual, because the state storage account is created before Terraform runs.
5. **No resource changes.** The PR plans for `dev-eastus2` and `dev-zephyr-eastus2` both show `No changes.` and pass the naming policy. If either shows a change, the PR isn't merged until it's understood.
6. **Sign-in.** The pipeline (OIDC) and local runs (Azure CLI) work as before. Both already set `ARM_SUBSCRIPTION_ID`, which has been required since 4.0.
7. **Deployment.** After the merge, the deploy workflow runs from `main` for both targets and shows `No changes.` Confirmed on 2026-12-31: [`dev-eastus2`](https://github.com/fc-foundation/FullCode/actions/runs/53009098809) and [`dev-zephyr-eastus2`](https://github.com/fc-foundation/FullCode/actions/runs/53009102591).
8. **Rollback.** If the upgrade causes a problem, reverting the PR restores 3.117.1. Before the first run from `main`, both state storage accounts are confirmed to have blob versioning on, so the earlier state can be restored if needed.

## Findings

Checked on 2026-12-31 against the official 4.0 and 5.0 upgrade guides, and with trial plans that changed nothing in Azure.

- **Breaking changes.** The guides list changes for two of the five resource types in use, and neither affects this configuration:
  - `azurerm_virtual_network`: `address_space` became a set (4.0), and `subnet.service_endpoints` was replaced (5.0). Nothing here reads single elements of `address_space` or uses inline subnets.
  - `azurerm_subnet`: old network policy settings were removed and the default for `private_endpoint_network_policies` changed (4.0), and `service_endpoints` was replaced (5.0). The module already uses the current setting, sets it explicitly, and has no service endpoints.
- **Provider-wide changes.** Resource provider registration is covered by requirement 3. Region names are no longer checked against Azure during the plan, but `modules/naming` already rejects unknown regions.
- **Trial plans.** Using a local copy of the real `dev-eastus2` state, 4.81.0 and 5.16.0 both show `No changes.` and pass the naming policy with only the version changed. 5.16.0 with the registration list from requirement 3 also shows `No changes.`
- **`dev-zephyr-eastus2`.** Only the pipeline can read its state, so the [PR plan](https://github.com/fc-foundation/FullCode/actions/runs/53008239942) was its first test. It showed `No changes.`
- **State.** The state format version of all five resource types is the same in 3.117.1 and 5.16.0. Both state storage accounts have versioning on and keep deleted state for 30 days.

## Decisions

- **Version range.** `~> 5.0`, which allows newer 5.x releases but not 6.0. The lock files keep the exact version fixed until someone updates them on purpose.
- **Who registers services.** Terraform does, so that a new subscription needs fewer manual steps. The pipeline identity's Contributor role allows it.
