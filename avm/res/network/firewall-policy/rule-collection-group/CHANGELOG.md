# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/res/network/firewall-policy/rule-collection-group/CHANGELOG.md).

## 0.2.0

### Changes

- `ruleCollections` can now also be given in a simplified format: the rule collection type follows from the `action` (`Allow`, `Deny` or `DNAT`), a missing priority becomes 100 plus the position of the rule collection, and rules with a `kind` get their defaults (any source and destination when none is given, any port for network rules, the `Any` protocol for network and NAT rules, no TLS termination for application rules). Rule collections in the resource provider format are passed through unchanged, and both formats can be mixed.
- Added the exported types `ruleCollectionType`, `ruleType`, `applicationRuleType`, `networkRuleType`, `natRuleType`, `applicationProtocolType`, `httpHeaderType` and `ipProtocolType`.

### Breaking Changes

- None

## 0.1.0

### Changes

- Initial version

### Breaking Changes

- None
