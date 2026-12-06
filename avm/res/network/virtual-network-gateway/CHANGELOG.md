# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/res/network/virtual-network-gateway/CHANGELOG.md).

## 0.14.0

### Changes

- Added support for Point-to-Site user groups via the new `virtualNetworkGatewayPolicyGroups` and `vngClientConnectionConfigurations` parameters, so VPN clients can get an address pool based on their Entra ID group, certificate group or RADIUS group.

### Breaking Changes

- None

## 0.13.0

### Changes

- Added support for configuring multiple VPN client root certificates.

### Breaking Changes

- None

## 0.12.0

### Changes

- None

### Breaking Changes

- Updated the diagnostic implementation to avoid automatically enabling both metrics and logs when only one is specified.

## 0.11.1

### Changes

- Publishing child module `avm/res/network/virtual-network-gateway/nat-rule`

### Breaking Changes

- None

## 0.11.0

### Changes

- Fixed Point-to-Site VPN client configuration so Entra ID and certificate authentication can be configured together in `vpnClientConfiguration`.
- Removed unsupported non-Availability Zone VPN gateway SKUs (`VpnGw1` to `VpnGw5`) from the `skuName` allowed values.

### Breaking Changes

- Deployments can no longer specify non-Availability Zone VPN gateway SKUs (`VpnGw1` to `VpnGw5`). Use the corresponding `VpnGw1AZ` to `VpnGw5AZ` SKUs instead.

## 0.10.1

### Changes

- Fixed hardcoded Public IP `dnsSettings.domainNameLabelScope` (preview feature) by making it optional/configurable to avoid deployment failures in regions where the feature isn't available.
- Updated existing `Microsoft.Network/publicIPAddresses` API version to `2025-01-01`.
- Updated referenced `br/public:avm/res/network/public-ip-address` module version to `0.10.0`.

### Breaking Changes

- None

## 0.10.0

### Changes

- Fixed ExpressRoute gateway deployments by setting publicIPAddress to null when gatewayType is ExpressRoute, as Azure now manages these IPs automatically.

### Breaking Changes

- Updated referenced `avm/res/network/public-ip-address` module version to `0.9.0` which uses `availabilityZones` instead of `zones`.

## 0.9.0

### Changes

- Updated LockType to 'avm-common-types version' `0.6.0`, enabling custom notes for locks.

### Breaking Changes

- Changed `vpnType` calculatation from `PolicyBased` to `RouteBased` for ExpressRouteGateways. If not an ExpressRouteGateway, the specified `vpnType` will be used

## 0.8.0

### Changes

- Added support for the Maintenance Configuration extension via the `maintenanceConfiguration` parameter. Recommended for WAF-reliability alignment
- Updated ReadMe with AzAdvertizer reference

### Breaking Changes

- Renamed `publicIpZones` parameter to `publicIpAvailabilityZones`, added a type and an allowed set only allowing `[1,2,3]`

## 0.7.0

### Changes

- Initial version

### Breaking Changes

- None
