# Virtual Network

Status: done

## Problem

The FullCode website will run on Azure Container Apps, with Python Azure Functions and a Key Vault behind it. The pipeline currently deploys only an empty resource group, so there is no network to put them in. The network has to come first: a Container Apps environment and its subnet size can't be changed after the environment is created.

## Goals

- One virtual network in each Development target, with three subnets: Container Apps, Functions and private endpoints.
- Each subnet is sized and delegated for its service, so later specs don't have to recreate it.
- The network is switched on per deployment target by its config file.
- The two networks don't overlap with each other or with the existing hub network, so they can be connected later.
- The address plan leaves room for the firewall and gateway in the target architecture (`docs/diagrams/isolated-network.pdf`).

## Non-goals

- Deploying Container Apps, Functions, Key Vault, storage or any private endpoint. Each gets its own spec.
- Private DNS zones. They come with the first private endpoint.
- Azure Firewall, NAT Gateway, Application Gateway, Front Door, route tables or a network security perimeter.
- Peering, VPN or any connection to another network.
- NSG rules for website traffic. The website spec adds them.
- Upgrading the `azurerm` provider. The locked version, 3.117.1, supports everything here. The upgrade gets its own spec.

## Requirements

1. **Virtual network.** `vnet-fc-dev-eus2-001` in each target's main resource group and region. The names are the same in both subscriptions, but the address spaces differ:

   | Target | Subscription | Address space |
   | --- | --- | --- |
   | `dev-zephyr-eastus2` | ZephyrWebbedDevelopment | `10.20.0.0/16` |
   | `dev-eastus2` | FullCode | `10.21.0.0/16` |

   `10.0.0.0/16` isn't used because `spfvnetdeveusvntnet` (resource group `rg-spf-dev-eus-nethub`) already has it in the FullCode subscription.
2. **Subnets.** Three subnets in each network:

   | Subnet | For | `dev-zephyr-eastus2` | `dev-eastus2` | Delegation |
   | --- | --- | --- | --- | --- |
   | `snet-fc-dev-eus2-001` | Container Apps environment | `10.20.16.0/23` | `10.21.16.0/23` | `Microsoft.App/environments` |
   | `snet-fc-dev-eus2-002` | Functions (Flex Consumption) outbound traffic | `10.20.2.0/24` | `10.21.2.0/24` | `Microsoft.App/environments` |
   | `snet-fc-dev-eus2-003` | Private endpoints | `10.20.3.0/24` | `10.21.3.0/24` | None |

   Container Apps and Functions use the same delegation, but Azure doesn't allow them to share a subnet, or to share one with private endpoints.
3. **Reserved ranges.** In each network, `10.x.1.0/24` (Application Gateway) and `10.x.4.0/24` (Azure Firewall) stay unused. They match the positions in the target architecture. The module's documentation lists them.
4. **Network security groups.** Each subnet has its own NSG, `nsg-fc-dev-eus2-001` to `-003`, matching the subnet's number. Azure doesn't support tags on subnets, so each NSG has a `Purpose` tag saying what its subnet is for: `ContainerApps` (`-001`), `Functions` (`-002`) or `PrivateEndpoints` (`-003`). The values have no spaces. The NSGs have only Azure's default rules for now, which block inbound traffic from the internet.
5. **Private endpoint subnet.** NSG rules apply to private endpoints in it (private endpoint network policies are on), and it has no default outbound internet access.
6. **Module.** The resources are in a new module, `infra/terraform/modules/virtual-network`. All names come from `modules/naming`, and all resources that support tags get the same tags as the main resource group.
7. **Switched on per target.** The shared root gets an optional `virtual_network` setting that holds the address space and the three subnet ranges. A config file that leaves it out gets no network. `dev-zephyr-eastus2` and `dev-eastus2` both set it.
8. **Validation.** A plan fails with a clear message if a range isn't valid CIDR, or if the Container Apps or Functions subnet is smaller than `/27`, the smallest size Azure allows for either.
9. **Protection.** The network, subnets, NSGs and NSG associations have `prevent_destroy`, as `infra/002-terraform-lifecycle-protection` requires.
10. **Outputs.** The root outputs the network ID and the three subnet IDs, named by purpose, for later specs to use. They are null when a target has no network.
11. **Resource provider.** `Microsoft.App` is registered in both subscriptions before the network is deployed, because two subnets are delegated to it. It was already registered in ZephyrWebbedDevelopment, and was registered in FullCode as part of this work.
12. **Result.** The PR plan for each target shows 10 resources to add (1 network, 3 subnets, 3 NSGs, 3 associations), nothing to change or destroy, and passes the naming policy. After deployment, a second run of each target shows `No changes.` Confirmed on 2026-12-31: `dev-eastus2` ([deployment](https://github.com/fc-foundation/FullCode/actions/runs/53000168756), [second run](https://github.com/fc-foundation/FullCode/actions/runs/53000447267)) and `dev-zephyr-eastus2` ([deployment](https://github.com/fc-foundation/FullCode/actions/runs/53000172881), [second run](https://github.com/fc-foundation/FullCode/actions/runs/53000451298)).
13. **Documentation.** `infra/terraform/README.md` covers the module, the `virtual_network` setting and the address plan.

## Decisions

- **Targets.** Both Development targets get a network. The networks are free, but later resources aren't, so each later spec decides which targets it deploys to.
- **Address space.** The networks may be connected to others later, so they don't use the diagram's `10.0.0.0/16`.
- **Subnet names.** Numbered, as `infra/001-infrastructure-naming` requires. The NSG's `Purpose` tag says what each is for, because Azure doesn't support tags on subnets.
- **Functions plan.** Flex Consumption. Moving to Premium (EP1) later would need the delegation `Microsoft.Web/serverFarms` instead.
- **Differences from the diagram.** The diagram uses AKS, `10.0.0.0/16` and a `Microsoft.Web/serverFarms` delegation for Functions. This spec takes precedence, and the diagram is updated separately.

## Open questions

- **Other networks.** Only the FullCode and ZephyrWebbedDevelopment subscriptions were checked for overlaps. Assuming no office, VPN or other network to be connected later uses `10.20.0.0/16` or `10.21.0.0/16`.
