# scripts

Development, build, and deployment helper scripts.

- `Get-DeploymentTargets.ps1`: resolves deployment targets from `infra/terraform/config/` and checks that each file name matches its contents, and works out each target's GitHub Environment. Used by `terraform-deploy.yml`, and can be run locally (`docs/specs/infra/005-config-driven-deployment`).
- `New-IdentityResourceGroup.ps1`: manual bootstrap of an environment's pipeline managed identity and its GitHub OIDC federation. `-GithubEnvironment` names the GitHub Environment it trusts (`docs/specs/infra/003-identity-resource-group`, `docs/specs/infra/006-multi-subscription-targets`).
- `New-TerraformStateBackend.ps1`: manual bootstrap of an environment's Terraform remote state storage account and container. Run it after `New-IdentityResourceGroup.ps1` (`docs/specs/infra/004-terraform`).
- `Test-NamingConvention.ps1`: runs the conftest naming-convention check locally, mirroring the `naming-check` CI job.
