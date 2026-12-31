# Project rules

Every spec, plan and change follows these rules, even if the spec doesn't repeat them. The spec in brackets explains the rule.

- **Exceptions:** a spec that needs one says so under Open questions, with the rule's number and the reason. Approving the spec approves the exception.
- **Changing a rule:** only when you agree. Change it here, in the same pull request as the work that needs it.

## All projects

1. **Everything here is public:** the repo, pull requests, work items, the Project board and workflow logs. Never put secrets, tokens, personal details or customer data in any of them.
2. **Pull requests only.** Nothing reaches `main` without a pull request that you merge.
3. **All work is tracked.** Every spec has a story on the Project board, and every small change has a work item. See [README.md](README.md#stories-and-the-board).
4. **Docs stay current.** A pull request that changes a setting, module or setup step updates the README that describes it.

## infra

### Security
5. **No stored credentials.** The pipeline signs in to Azure with a federated identity, and Terraform reaches its state with an Azure sign-in. Don't add client secrets or storage account keys. (`infra/003`, `infra/004`)

### Azure resources
6. **Names** come from `infra/terraform/modules/naming`. A new resource type is added to `modules/naming/locals.tf` and `infra/policy/naming.rego` together. (`infra/001`)
7. **Delete protection.** Every resource in a module has `lifecycle { prevent_destroy = true }`, so its name and region can't change once it's deployed. Never work around this to get a plan through. (`infra/002`, `infra/004`)
8. **Tags.** Every resource that supports tags gets the target's shared tags. `Purpose` tag values have no spaces, e.g. `PrivateEndpoints`. (`infra/005`, `infra/007`)
9. **Set per target.** Anything that differs between targets is a setting in `infra/terraform/config/<target>.tfvars`, not in the code. Each spec says which targets get a new resource, and the others don't change. (`infra/005`, `infra/007`)
10. **New Azure services** are added to `resource_providers_to_register` in `infra/terraform/deployment/providers.tf`. (`infra/008`)

### Terraform code
11. **New modules** that use `azurerm` have a `versions.tf` and a committed `.terraform.lock.hcl`, on the same provider version as the other modules. Every new module is added to the list in `.github/workflows/terraform.yml`. (`infra/007`, `infra/008`)
12. **Matching versions.** `TF_VERSION` and `CONFTEST_VERSION` are the same in both workflows. (`infra/004`)

### Deployment
13. **Deploy by hand, from `main`,** with the Terraform Deploy workflow. Merging never deploys. (`infra/004`, `infra/005`)
14. **Prove it.** The pull request's plan shows exactly the changes the spec expects for every target, and passes the naming policy. After deployment, a second run shows `No changes.` (`infra/004`, `infra/005`)

### Scripts
15. **Manual setup scripts** are PowerShell, in `scripts/`, with Verb-Noun names. Every parameter is required, they are safe to run again, and they are described in `scripts/README.md`. (`infra/003`, `infra/004`)
