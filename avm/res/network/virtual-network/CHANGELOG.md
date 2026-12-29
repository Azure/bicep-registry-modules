# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/res/network/virtual-network/CHANGELOG.md).

## 0.12.0

### Changes

- Added support for configuring the virtual network `extendedLocation` property.
- Added an opt-in setting to deploy the remote virtual network peering before the local peering.
- Updated the virtual network, subnet, and virtual network peering API versions to `2026-03-01`.

### Breaking Changes

- None

## 0.11.0

### Changes

- Added support for configuring summarized gateway prefixes advertised by VPN and ExpressRoute gateways.

### Breaking Changes

- None

## 0.10.2

### Changes

- Added support for the Virtual Network-level `ipamPoolPrefixAllocations` parameter, enabling IPAM Pool prefix allocations for the Virtual Network address space as an alternative to explicit `addressPrefixes`.

### Breaking Changes

- None

## 0.10.1

### Changes

- Fixed child module deployment names creation to prevent conflicts when two Virtual Networks are deployed in the same resource group at the same time.

### Breaking Changes

- None

## 0.10.0

### Changes

- None

### Breaking Changes

- Updated the diagnostic implementation to avoid automatically enabling both metrics and logs when only one is specified.

## 0.9.0

### Changes

- Added support for `subnet.ipAllocations` & `subnet.serviceGateway`
- Added support for `peering.enableOnlyIPv6Peering`
- Added diverse types
- Updated references of `avm-common-types` to `0.7.0`

### Breaking Changes

- None

## 0.8.1

### Changes

- Publishing child module `avm/res/network/virtual-network/virtual-network-peering`

### Breaking Changes

- None

## 0.8.0

### Changes

- Added support for private endpoint virtual network policies (parameter `enablePrivateEndpointVNetPolicies`). These are used to enable virtual networks to support more than 1000 private endpoints or more than 4000 private endpoints in peered virtual networks.

### Breaking Changes

- Set default value for private endpoint virtual network policies (parameter `enablePrivateEndpointVNetPolicies`) to 'Disabled'. Any virtual networks deployed before this version which enabled high scale private endpoints need to add a parameter or risk that feature being disabled by this new default value.

## 0.7.2

### Changes

- Updated child module deployment names to use stable identifiers instead of `deployment().name` to prevent deployment history accumulation when using Azure Deployment Stacks.

### Breaking Changes

- None

## 0.7.1

### Changes

- Updated LockType to 'avm-common-types version' `0.6.0`, enabling custom notes for locks.
- Export peeringType and subnetType to enable intellisense formatting
- Introduced [`avm/res/network/virtual-network/virtual-network-peering`](/Azure/bicep-registry-modules/blob/main/avm/res/network/virtual-network/virtual-network-peering) as child module

### Breaking Changes

- None

## 0.7.0

### Changes

- Initial version
- Updated ReadMe with AzAdvertizer reference

### Breaking Changes

- None
