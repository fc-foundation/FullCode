# Terraform Documentation

## Layout

| Path | Purpose |
| --- | --- |
| `modules/naming` | CAF naming convention (`docs/specs/infra/001-infrastructure-naming`). |
| `modules/resource-group` | Resource group module, with `prevent_destroy` (`docs/specs/infra/002-terraform-lifecycle-protection`). |
| `examples/naming-check` | Provider-free root used by `.github/workflows/terraform.yml` to test the naming convention. |
| `config/<environment>-<region>.tfvars` | One config file per deployment target (`docs/specs/infra/005-config-driven-deployment`). |
| `deployment` | The single deployable root, shared by every target, with remote state. Deployed by `.github/workflows/terraform-deploy.yml`. |

## Deployment targets

A target is one environment in one region. Each has a config file, `config/<environment>-<region>.tfvars`, and its own state, `<environment>-<region>.tfstate`, in that environment's state backend. For example, `config/dev-eastus2.tfvars`:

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
| `tags` | no | Extra tags. `environment`, `region`, `workload` and `managed_by` are set by the root and are rejected here. |

The file name must match the `environment` and `region` inside the file, or the pipeline fails before `terraform init`. These files are committed, so never put secrets in them.

### Adding a target

- **New region in an existing environment:** add the config file and open a PR. No other change is needed. Check the names locally with `pwsh scripts/Get-DeploymentTargets.ps1`.
- **New environment:** bootstrap it first (next section), then add its config file. PRs plan every config file, so one for an environment that isn't bootstrapped makes every infrastructure PR fail.

## Bootstrapping an environment (one-time, manual)

Terraform can't create its own pipeline identity or state backend, so each environment is bootstrapped by hand, in this order:

1. **Pipeline identity:** run `scripts/New-IdentityResourceGroup.ps1` (`docs/specs/infra/003-identity-resource-group`). It creates `rg-fc-<env>-<region>-000`, which contains a managed identity federated to the `<env>` GitHub Environment and assigned Contributor on the subscription.
2. **State backend:** run `scripts/New-TerraformStateBackend.ps1`. It creates `rg-fc-<env>-<region>-900`, which contains the storage account `stfc<env><region>900` and a `tfstate` container. It also assigns the identity from step 1 Storage Blob Data Contributor on that storage account.
3. **GitHub Environment variables:** set these on the `<env>` environment. They are variables, not secrets, because none of them are credentials. Take the values from the JSON outputs of steps 1 and 2:

   ```sh
   gh variable set AZURE_CLIENT_ID         --env dev --body <ClientId>
   gh variable set AZURE_TENANT_ID         --env dev --body <TenantId>
   gh variable set AZURE_SUBSCRIPTION_ID   --env dev --body <SubscriptionId>
   gh variable set TFSTATE_RESOURCE_GROUP  --env dev --body <ResourceGroupName>
   gh variable set TFSTATE_STORAGE_ACCOUNT --env dev --body <StorageAccountName>
   gh variable set TFSTATE_CONTAINER       --env dev --body <ContainerName>
   ```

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
