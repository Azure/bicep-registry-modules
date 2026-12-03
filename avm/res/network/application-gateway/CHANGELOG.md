# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/res/network/application-gateway/CHANGELOG.md).

## 0.11.0

### Changes

- Exported `sslCertificateType` with `@secure()` on `properties.data` and `properties.password` and typed `sslCertificates` as `sslCertificateType[]` so inline PFX payloads and passwords are not stored in plaintext in deployment inputs while preserving optional fields from the resource schema.

### Breaking Changes

- None

## 0.10.0

### Changes

- None

### Breaking Changes

- Updated the diagnostic implementation to avoid automatically enabling both metrics and logs when only one is specified.

## 0.9.0

### Changes

- Updated API version to `2025-05-01`
- Added 'entraJWTValidationConfig' resource-derived parameter to populate new property in API version '2025-03-01'.
- Changed the maxvalue for 'capacity' parameter from 10 to 125.
- Updated API version for avmTelemtry deployment, 'Microsoft.Resources/deployments', to '2025-04-01'.
- Removed 'Microsoft.Network/applicationGateways' Delegation from for Private Endpoint Subnets in e2e tests dependencies templates.
- Added 'Network Contributor' built-in role to array of built-in roles in AppGW template to encourage least privilege access.

### Breaking Changes

- None

## 0.8.0

### Changes

- Updated API version to `2025-01-01`
- Updated avm modules to latest versions

### Breaking Changes

- None

## 0.7.2

### Changes

- Updated API version to `2024-10-01`
- Added many resource-derived types for improved module usability

### Breaking Changes

- None

## 0.7.1

### Changes

- Updated LockType to 'avm-common-types version' `0.6.0`, enabling custom notes for locks.
- Updated `privateEndpoints` parameter type to 'avm-common-types' `0.6.1`, adding a type to its `tags` property

### Breaking Changes

- None

## 0.7.0

### Changes

- Updated ReadMe with AzAdvertizer reference

### Breaking Changes

- Renamed parameter `zones` to `availabilityZones`
- Added `availabilityZones` allowed set, enforcing users to provide zones as integer values

## 0.6.0

### Changes

- Initial version

### Breaking Changes

- None
