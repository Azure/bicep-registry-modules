# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/res/network/firewall-policy/CHANGELOG.md).

## 0.5.0

### Changes

- `ruleCollectionGroups` is typed with the exported `ruleCollectionGroupType`. Its rule collections use `ruleCollectionType`, derived from the resource provider schema, so editors validate and autocomplete the rule collections and rules. Resolves #7715.
- `ruleCollections` is required on each rule collection group, so a group is never emptied by accident. Pass `[]` for a group without rule collections.
- Added tests for rule collection groups with NAT, network and application rules, and for deploying the rule collection groups separately to an existing policy.

### Breaking Changes

- `ruleCollections` of a rule collection group in `ruleCollectionGroups` no longer accepts `null`. In 0.4.0, `ruleCollections: null` deployed an empty group; pass `ruleCollections: []` instead. Omitting `ruleCollections` already failed in 0.4.0 and still does. The rule collections keep the resource provider format, and the standalone `rule-collection-group` child module still accepts `null`.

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
