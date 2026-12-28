# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/res/network/front-door-web-application-firewall-policy/CHANGELOG.md).

## 0.4.0

### Changes

- Removed the default GeoMatch custom rule and changed `customRules` to an empty list, so custom rules are only deployed when explicitly configured.

### Breaking Changes

- Removed the default `ApplyGeoFilter` custom rule. Deployments that omit `customRules` no longer create that rule.

## 0.3.3

### Changes

- Added type for `tags` parameter
- Updated LockType to 'avm-common-types version' `0.6.0`, enabling custom notes for locks.

### Breaking Changes

- None

## 0.3.2

### Changes

- Initial version
- Updated ReadMe with AzAdvertizer reference

### Breaking Changes

- None
