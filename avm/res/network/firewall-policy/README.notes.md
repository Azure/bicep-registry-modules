### Rule collection format

The rule collections in `ruleCollectionGroups` (and in `ruleCollections` of the `rule-collection-group` child module) use a simplified format: a rule collection has `action` set to `Allow`, `Deny` or `DNAT`, and its rules have a `kind` (`ApplicationRule`, `NetworkRule` or `NatRule`). The module converts them to the resource provider format and fills in the rest:

- `DNAT` creates a NAT rule collection, `Allow` and `Deny` create a filter rule collection.
- A rule collection without a `priority` gets 100 plus its position in the group.
- A rule without a source gets `*` as source address, unless it has source IP groups.
- A rule without a destination gets `*` as destination address, unless it has destination IP groups, FQDNs, FQDN tags, URLs or web categories.
- A network rule without ports gets `*`, and network and NAT rules without protocols get `Any`.
- An application rule gets `terminateTLS: false` unless set, and `httpHeaders` is passed as `httpHeadersToInsert`.

The resource provider format (`ruleCollectionType`, `action: { type: ... }`, rules with `ruleType`) is no longer accepted. To convert, set `action` to the action type, drop `ruleCollectionType`, and rename `ruleType` to `kind` and `httpHeadersToInsert` to `httpHeaders`.

The parameters are typed, so editors autocomplete them. To get the same autocomplete on a value you build in a variable first, import the exported types:

```bicep
import { ruleCollectionGroupType } from 'br/public:avm/res/network/firewall-policy:<version>'

var ruleCollectionGroups ruleCollectionGroupType[] = [ ... ]
```

The rule types (`ruleCollectionType`, `ruleType`, `applicationRuleType`, `networkRuleType`, `natRuleType`) are exported by the `rule-collection-group` child module.

### Deploying the rule collection groups separately

The policy and its rules can be deployed separately, for example the policy with the hub network and the rules from their own pipeline. Deploy the policy without `ruleCollectionGroups`, then deploy each group to the existing policy with the `avm/res/network/firewall-policy/rule-collection-group` child module. Redeploying the policy does not remove the groups.

Rule collection groups of one policy must be deployed one after the other, so use `@batchSize(1)` when deploying several. The 'Deploying the rule collection groups separately' example shows this.
