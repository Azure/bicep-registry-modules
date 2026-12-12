# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/res/network/firewall-policy/CHANGELOG.md).

## 0.5.0

### Changes

- `ruleCollectionGroups` now takes rule collections in a simplified format: the rule collection type follows from the `action` (`Allow`, `Deny` or `DNAT`), a missing priority becomes 100 plus the position of the rule collection, and rules with a `kind` get their defaults (any source and destination when none is given, any port for network rules, the `Any` protocol for network and NAT rules, no TLS termination for application rules).
- `ruleCollectionGroups` is typed with the exported `ruleCollectionGroupType`, so editors validate and autocomplete the rule collection groups.
- Added tests for the simplified format and for deploying the rule collection groups separately to an existing policy.

### Breaking Changes

- `ruleCollectionGroups` no longer accepts rule collections in the resource provider format (with `ruleCollectionType`, `action: { type: ... }` and rules with `ruleType`). Convert them to the simplified format: set `action` to `Allow`, `Deny` or `DNAT`, drop `ruleCollectionType`, and rename `ruleType` to `kind` on each rule. `httpHeadersToInsert` becomes `httpHeaders`.

## 0.4.0

### Changes

- Added the optional typed `explicitProxy` settings object, independent of DNS `enableProxy`, with a secure `pacFile` property. Resolves #7580.
- Added unit coverage and an explicit proxy deployment example.

### Breaking Changes

- None

## 0.3.6

### Changes

- Fixed child module deployment names creation to prevent conflicts when two Firewall Policies are deployed in the same resource group at the same time.
- Updated API version for `Microsoft.Resources/deployments` to `2025-04-01` for telemetry deployment resource.

### Breaking Changes

- None

## 0.3.5

### Changes

- Publishing child module `avm/res/network/firewall-policy/rule-collection-group`

### Breaking Changes

- None

## 0.3.4

### Changes

- Updated child module deployment names to use stable identifiers instead of `deployment().name` to prevent deployment history accumulation when using Azure Deployment Stacks.

### Breaking Changes

- None

## 0.3.3

### Changes

- Allowed DNS servers to be provided and set without enabling DNS proxy. Fixing issue [6071](https://github.com/Azure/bicep-registry-modules/issues/6071).

### Breaking Changes

- None

## 0.3.2

### Changes

- Added type for `tags` parameter
- Updated LockType to 'avm-common-types version' `0.6.0`, enabling custom notes for locks.

### Breaking Changes

- None

## 0.3.1

### Changes

- Initial version
- Updated ReadMe with AzAdvertizer reference

### Breaking Changes

- None
