# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/res/network/front-door-web-application-firewall-policy/CHANGELOG.md).

## 0.4.0

### Changes

- Removed the default GeoMatch custom rule and changed `customRules` to an empty list, so custom rules are only deployed when explicitly configured.
- Updated the `Microsoft.Network/FrontDoorWebApplicationFirewallPolicies` resource and tags API from `2024-02-01`/`2025-03-01` to `2026-04-01`.
- Added `2026-04-01` custom-rule and managed-rule-set type support, including CAPTCHA actions, JA4/ASN matching, group-by variables, and managed-rule-set exceptions.
- Updated lock and role-assignment cross-references to AVM common-types `0.7.0`.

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
