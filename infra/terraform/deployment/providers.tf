# Authenticates with the pipeline's federated managed identity via GitHub
# Actions OIDC. Client, tenant, and subscription IDs come from the
# ARM_CLIENT_ID / ARM_TENANT_ID / ARM_SUBSCRIPTION_ID environment variables —
# no client secret.
provider "azurerm" {
  features {}

  # Azure services that Terraform registers in the target's subscription. The
  # provider registers nothing else, so add each new service here before using
  # it, e.g. "Microsoft.KeyVault".
  resource_providers_to_register = [
    "Microsoft.App",
    "Microsoft.Network",
  ]

  use_oidc = true
}
