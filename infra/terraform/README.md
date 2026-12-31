# Terraform Documentation

## Layout

| Path | Purpose |
| --- | --- |
| `modules/naming` | CAF naming convention (`docs/specs/infra/001-infrastructure-naming`). |
| `modules/resource-group` | Resource group module, with `prevent_destroy` (`docs/specs/infra/002-terraform-lifecycle-protection`). |
| `modules/virtual-network` | Virtual network with Container Apps, Functions and private endpoint subnets, each with its own NSG (`docs/specs/infra/007-virtual-network`). |
| `examples/naming-check` | Provider-free root used by `.github/workflows/terraform.yml` to test the naming convention. |
| `config/<target>.tfvars` | One config file per deployment target (`docs/specs/infra/005-config-driven-deployment`, `docs/specs/infra/006-multi-subscription-targets`). |
| `deployment` | The single deployable root, shared by every target, with remote state. Deployed by `.github/workflows/terraform-deploy.yml`. |

## Deployment targets

A target is one environment in one region of one subscription. Its name depends on whether it uses the environment's default subscription:

| Subscription | Target name | GitHub Environment |
| --- | --- | --- |
| Default for the environment | `<environment>-<region>`, e.g. `dev-eastus2` | `<environment>`, e.g. `dev` |
| Any other | `<environment>-<alias>-<region>`, e.g. `dev-zephyr-eastus2` | `<environment>-<alias>`, e.g. `dev-zephyr` |

The GitHub Environment holds the subscription, identity and state backend that the target uses. Each target has a config file, `config/<target>.tfvars`, and its own state, `<target>.tfstate`, in that state backend. For example, `config/dev-eastus2.tfvars`:

```hcl
environment = "dev"
region      = "eastus2"
instance    = "001"
tags        = {}
```

| Setting | Required | Value |
| --- | --- | --- |
| `environment` | yes | `dev`, `test` or `prod` |
| `region` | yes | Full Azure region name; a key of `region_abbreviations` in `modules/naming/locals.tf` |
| `instance` | yes | 3-digit instance of the main resource group, e.g. `"001"` |
| `workload` | no | Workload token in resource names and the `workload` tag: `fc` (FullCode, the default) or `zw` (ZephyrWebbed). |
| `subscription_alias` | no | Lowercase alphanumeric name for a subscription other than the default, e.g. `"zephyr"`. Not used in resource names or tags. |
| `virtual_network` | no | Address ranges of the target's virtual network; see [Virtual network](#virtual-network). Without it, the target has no network. |
| `tags` | no | Extra tags. `environment`, `region`, `workload` and `managed_by` are set by the root and are rejected here. |

The file name must match the `environment`, `region` and `subscription_alias` inside the file, or the pipeline fails before `terraform init`. These files are committed, so never put secrets in them.

### Adding a target

- **New region in a subscription that's already set up:** add the config file and open a PR. No other change is needed. Check the names locally with `pwsh scripts/Get-DeploymentTargets.ps1`.
- **Another subscription for an existing environment:** choose an alias, bootstrap the subscription as `<environment>-<alias>` (next section), then add a config file that sets `subscription_alias`, and `workload` if it isn't `fc`. Resource names include the workload but not the alias, so two subscriptions with the same workload can contain the same names.
- **New environment:** bootstrap it first (next section), then add its config file. PRs plan every config file, so one for an environment that isn't bootstrapped makes every infrastructure PR fail.

## Virtual network

A target gets a virtual network when its config file sets `virtual_network`:

```hcl
virtual_network = {
  address_space            = "10.20.0.0/16"
  container_apps_subnet    = "10.20.16.0/23"
  functions_subnet         = "10.20.2.0/24"
  private_endpoints_subnet = "10.20.3.0/24"
}
```

All four ranges are required. Each must start at its network address, and the Container Apps and Functions subnets must be `/27` or larger. Give every target its own address space, so that the networks can be connected later:

| Address space | Used by |
| --- | --- |
| `10.0.0.0/16` | Don't use: an existing network in the FullCode subscription |
| `10.20.0.0/16` | `dev-zephyr-eastus2` |
| `10.21.0.0/16` | `dev-eastus2` |

Every network has the same layout, where `x` is the target's second number:

| Range | Subnet | For |
| --- | --- | --- |
| `10.x.1.0/24` | Reserved | Application Gateway |
| `10.x.2.0/24` | `snet-…-002` | Functions (Flex Consumption) outbound traffic |
| `10.x.3.0/24` | `snet-…-003` | Private endpoints |
| `10.x.4.0/24` | Reserved | Azure Firewall |
| `10.x.16.0/23` | `snet-…-001` | Container Apps environment |

Each subnet's NSG has the same number and a `Purpose` tag (`ContainerApps`, `Functions` or `PrivateEndpoints`), because Azure doesn't support tags on subnets. The NSGs have only Azure's default rules, which block inbound internet traffic. The network and subnet IDs are root outputs, and are null for a target without a network.

Choose the ranges carefully: the network, subnets and NSGs have `prevent_destroy`, and a subnet's range can't be changed while something is using it.

## Bootstrapping an environment (one-time, manual)

Terraform can't create its own pipeline identity or state backend, so each environment, and each extra subscription, is bootstrapped by hand. For an extra subscription, sign in to that subscription's tenant, and use `<env>-<alias>` wherever `<github-env>` appears below; otherwise `<github-env>` is `<env>`. In this order:

1. **Pipeline identity:** run `scripts/New-IdentityResourceGroup.ps1` (`docs/specs/infra/003-identity-resource-group`). It creates `rg-<workload>-<env>-<region>-000`, which contains a managed identity federated to the `<github-env>` GitHub Environment (`-GithubEnvironment`) and assigned Contributor on the subscription.
2. **State backend:** make sure the `Microsoft.Storage` resource provider is registered in the subscription (`Register-AzResourceProvider -ProviderNamespace Microsoft.Storage`), then run `scripts/New-TerraformStateBackend.ps1`. It creates `rg-<workload>-<env>-<region>-900`, which contains the storage account `st<workload><env><region>900` and a `tfstate` container. It also assigns the identity from step 1 Storage Blob Data Contributor on that storage account. Storage account names are unique across Azure, so an extra subscription with the same workload needs a different `-StorageAccountInstance`, e.g. `901`.
3. **GitHub Environment variables:** create the `<github-env>` environment if it doesn't exist, and set these on it. They are variables, not secrets, because none of them are credentials. Take the values from the JSON outputs of steps 1 and 2:

   ```sh
   gh variable set AZURE_CLIENT_ID         --env dev --body <ClientId>
   gh variable set AZURE_TENANT_ID         --env dev --body <TenantId>
   gh variable set AZURE_SUBSCRIPTION_ID   --env dev --body <SubscriptionId>
   gh variable set TFSTATE_RESOURCE_GROUP  --env dev --body <ResourceGroupName>
   gh variable set TFSTATE_STORAGE_ACCOUNT --env dev --body <StorageAccountName>
   gh variable set TFSTATE_CONTAINER       --env dev --body <ContainerName>
   ```

## Azure provider

### Service registration

An Azure service (resource provider) must be registered in a subscription before it can be used. Terraform registers the ones listed in `resource_providers_to_register` in `deployment/providers.tf`, in every target's subscription, and no others. When you add a resource from a new service, add the service to that list, e.g. `Microsoft.KeyVault`. Registration happens when Terraform plans, not only when it applies.

`Microsoft.Storage` isn't on the list: it's registered by hand during bootstrapping, because the state storage account is needed before Terraform can run.

### Updating the provider

The `azurerm` version is locked in `.terraform.lock.hcl` in `deployment`, `modules/resource-group` and `modules/virtual-network`. Keep all three on the same version. To update to the latest 5.x, run this in each folder and commit the lock files:

```sh
terraform init -backend=false -upgrade
terraform providers lock -platform=linux_amd64 -platform=windows_amd64 -platform=darwin_amd64 -platform=darwin_arm64
```

A new module that uses `azurerm` needs its own lock file, created the same way. The PR's plans should show `No changes.` for every target.

## Plan and apply

- **Plan:** runs automatically for every target on PRs that touch the root, config files, modules, `infra/policy/**` or the pipeline itself. Each plan appears in the job summary, and the plan JSON is checked against `infra/policy` with conftest. PR runs never apply.
- **Apply:** go to *Actions → Terraform Deploy → Run workflow* and enter the target, e.g. `dev-eastus2`. Or run `gh workflow run terraform-deploy.yml -f target=dev-eastus2`. The run plans, runs the policy check, then applies that exact plan. `workflow_dispatch` only shows up once the workflow file is on `main`.
- Re-running apply against a target that's already deployed should report `No changes.`

To run a plan locally, sign in with `az login` and pass the same `-backend-config` values and config file:

```sh
cd infra/terraform/deployment
terraform init -reconfigure \
  -backend-config="resource_group_name=<TFSTATE_RESOURCE_GROUP>" \
  -backend-config="storage_account_name=<TFSTATE_STORAGE_ACCOUNT>" \
  -backend-config="container_name=<TFSTATE_CONTAINER>" \
  -backend-config="key=dev-eastus2.tfstate"
ARM_USE_OIDC=false ARM_SUBSCRIPTION_ID=<SubscriptionId> \
  terraform plan -var-file=../config/dev-eastus2.tfvars
```

All targets share this folder, so rerun `init -reconfigure` with the new `key` whenever you switch targets. The `key` and the `-var-file` must name the same target.

Your own account needs Storage Blob Data Reader (or Contributor) on the state storage account for this to work, because the backend uses Azure AD auth.

## References

[OIDC Implementation](https://thomasthornton.cloud/deploy-terraform-to-azure-with-oidc-and-github-actions/)

[Terraform - GitHub](https://github.com/Azure-Samples/terraform-github-actions)
