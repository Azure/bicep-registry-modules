### Typed rule collections

`ruleCollectionGroups` (and `ruleCollections` of the `rule-collection-group` child module) take the rule collections in the resource provider format. They are typed with `ruleCollectionType`, which is derived from the `Microsoft.Network/firewallPolicies/ruleCollectionGroups` resource schema, so editors validate and autocomplete the rule collections and their rules. Set the `ruleCollectionType`, the priority and the source, destination, port and protocol of each rule explicitly: the module adds no defaults.

To get the same validation on a value you build in a variable first, import the exported types:

```bicep
import { ruleCollectionGroupType } from 'br/public:avm/res/network/firewall-policy:<version>'

var ruleCollectionGroups ruleCollectionGroupType[] = [ ... ]
```

`ruleCollectionType` is exported by the `rule-collection-group` child module.

### Deploying the rule collection groups separately

The policy and its rules can be deployed separately, for example the policy with the hub network and the rules from their own pipeline. Deploy the policy without `ruleCollectionGroups`, then deploy each group to the existing policy with the `avm/res/network/firewall-policy/rule-collection-group` child module. Redeploying the policy does not remove the groups.

Rule collection groups of one policy must be deployed one after the other, so use `@batchSize(1)` when deploying several. The 'Deploying the rule collection groups separately' example shows this.
