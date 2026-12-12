# Firewall Policy Rule Collection Groups `[Microsoft.Network/firewallPolicies/ruleCollectionGroups]`

This module deploys a Firewall Policy Rule Collection Group.

You can reference the module as follows:
```bicep
module firewallPolicy 'br/public:avm/res/network/firewall-policy/rule-collection-group:<version>' = {
  params: { (...) }
}
```
For examples, please refer to the [Usage Examples](#usage-examples) section.

## Navigation

- [Resource Types](#Resource-Types)
- [Parameters](#Parameters)
- [Outputs](#Outputs)
- [Data Collection](#Data-Collection)

## Resource Types

| Resource Type | API Version | References |
| :-- | :-- | :-- |
| `Microsoft.Network/firewallPolicies/ruleCollectionGroups` | 2024-10-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.network_firewallpolicies_rulecollectiongroups.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Network/2024-10-01/firewallPolicies/ruleCollectionGroups)</li></ul> |

## Parameters

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`name`](#parameter-name) | string | The name of the rule collection group to deploy. |
| [`priority`](#parameter-priority) | int | Priority of the Firewall Policy Rule Collection Group resource. |

**Conditional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`firewallPolicyName`](#parameter-firewallpolicyname) | string | The name of the parent Firewall Policy. Required if the template is used in a standalone deployment. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`enableTelemetry`](#parameter-enabletelemetry) | bool | Enable/Disable usage telemetry for module. |
| [`ruleCollections`](#parameter-rulecollections) | array | Rule collections of the group. The module derives the rule collection type from the action, numbers the priorities when they are left out and fills in the rule defaults. |

### Parameter: `name`

The name of the rule collection group to deploy.

- Required: Yes
- Type: string

### Parameter: `priority`

Priority of the Firewall Policy Rule Collection Group resource.

- Required: Yes
- Type: int

### Parameter: `firewallPolicyName`

The name of the parent Firewall Policy. Required if the template is used in a standalone deployment.

- Required: Yes
- Type: string

### Parameter: `enableTelemetry`

Enable/Disable usage telemetry for module.

- Required: No
- Type: bool
- Default: `True`

### Parameter: `ruleCollections`

Rule collections of the group. The module derives the rule collection type from the action, numbers the priorities when they are left out and fills in the rule defaults.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`action`](#parameter-rulecollectionsaction) | string | Action of the rule collection. `DNAT` creates a NAT rule collection, `Allow` and `Deny` create a filter rule collection. |
| [`name`](#parameter-rulecollectionsname) | string | Name of the rule collection. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`priority`](#parameter-rulecollectionspriority) | int | Priority of the rule collection, lower is processed earlier. Defaults to 100 plus the position of the rule collection in the group. |
| [`rules`](#parameter-rulecollectionsrules) | array | Rules of the rule collection. |

### Parameter: `ruleCollections.action`

Action of the rule collection. `DNAT` creates a NAT rule collection, `Allow` and `Deny` create a filter rule collection.

- Required: Yes
- Type: string
- Allowed:
  ```Bicep
  [
    'Allow'
    'Deny'
    'DNAT'
  ]
  ```

### Parameter: `ruleCollections.name`

Name of the rule collection.

- Required: Yes
- Type: string

### Parameter: `ruleCollections.priority`

Priority of the rule collection, lower is processed earlier. Defaults to 100 plus the position of the rule collection in the group.

- Required: No
- Type: int
- MinValue: 100
- MaxValue: 65000

### Parameter: `ruleCollections.rules`

Rules of the rule collection.

- Required: No
- Type: array
- Discriminator: `kind`

<h4>The available variants are:</h4>

| Variant | Description |
| :-- | :-- |
| [`ApplicationRule`](#variant-rulecollectionsruleskind-applicationrule) | An application rule. |
| [`NetworkRule`](#variant-rulecollectionsruleskind-networkrule) | A network rule. |
| [`NatRule`](#variant-rulecollectionsruleskind-natrule) | A NAT (DNAT) rule. |

### Variant: `ruleCollections.rules.kind-ApplicationRule`
An application rule.

To use this variant, set the property `kind` to `ApplicationRule`.

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`kind`](#parameter-rulecollectionsruleskind-applicationrulekind) | string | Kind of the rule. |
| [`name`](#parameter-rulecollectionsruleskind-applicationrulename) | string | Name of the rule. |
| [`protocols`](#parameter-rulecollectionsruleskind-applicationruleprotocols) | array | Application protocols and ports. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`destinationAddresses`](#parameter-rulecollectionsruleskind-applicationruledestinationaddresses) | array | Destination IP addresses or service tags. Defaults to `*` when no other destination is given. |
| [`fqdnTags`](#parameter-rulecollectionsruleskind-applicationrulefqdntags) | array | FQDN tags. |
| [`httpHeaders`](#parameter-rulecollectionsruleskind-applicationrulehttpheaders) | array | HTTP headers to insert. |
| [`sourceAddresses`](#parameter-rulecollectionsruleskind-applicationrulesourceaddresses) | array | Source IP addresses or ranges. Defaults to `*` when no source IP groups are given either. |
| [`sourceIpGroups`](#parameter-rulecollectionsruleskind-applicationrulesourceipgroups) | array | Resource IDs of the source IP groups. |
| [`targetFqdns`](#parameter-rulecollectionsruleskind-applicationruletargetfqdns) | array | Destination FQDNs. |
| [`targetUrls`](#parameter-rulecollectionsruleskind-applicationruletargeturls) | array | Destination URLs. Requires the Premium tier. |
| [`terminateTLS`](#parameter-rulecollectionsruleskind-applicationruleterminatetls) | bool | Terminate TLS connections for this rule. Requires the Premium tier. Defaults to `false`. |
| [`webCategories`](#parameter-rulecollectionsruleskind-applicationrulewebcategories) | array | Web categories. |

### Parameter: `ruleCollections.rules.kind-ApplicationRule.kind`

Kind of the rule.

- Required: Yes
- Type: string
- Allowed:
  ```Bicep
  [
    'ApplicationRule'
  ]
  ```

### Parameter: `ruleCollections.rules.kind-ApplicationRule.name`

Name of the rule.

- Required: Yes
- Type: string

### Parameter: `ruleCollections.rules.kind-ApplicationRule.protocols`

Application protocols and ports.

- Required: Yes
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`port`](#parameter-rulecollectionsruleskind-applicationruleprotocolsport) | int | Port number. |
| [`protocolType`](#parameter-rulecollectionsruleskind-applicationruleprotocolsprotocoltype) | string | Protocol type. |

### Parameter: `ruleCollections.rules.kind-ApplicationRule.protocols.port`

Port number.

- Required: Yes
- Type: int
- MinValue: 1
- MaxValue: 64000

### Parameter: `ruleCollections.rules.kind-ApplicationRule.protocols.protocolType`

Protocol type.

- Required: Yes
- Type: string
- Allowed:
  ```Bicep
  [
    'Http'
    'Https'
    'Mssql'
  ]
  ```

### Parameter: `ruleCollections.rules.kind-ApplicationRule.destinationAddresses`

Destination IP addresses or service tags. Defaults to `*` when no other destination is given.

- Required: No
- Type: array

### Parameter: `ruleCollections.rules.kind-ApplicationRule.fqdnTags`

FQDN tags.

- Required: No
- Type: array

### Parameter: `ruleCollections.rules.kind-ApplicationRule.httpHeaders`

HTTP headers to insert.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`headerName`](#parameter-rulecollectionsruleskind-applicationrulehttpheadersheadername) | string | Name of the header. |
| [`headerValue`](#parameter-rulecollectionsruleskind-applicationrulehttpheadersheadervalue) | string | Value of the header. |

### Parameter: `ruleCollections.rules.kind-ApplicationRule.httpHeaders.headerName`

Name of the header.

- Required: Yes
- Type: string

### Parameter: `ruleCollections.rules.kind-ApplicationRule.httpHeaders.headerValue`

Value of the header.

- Required: Yes
- Type: string

### Parameter: `ruleCollections.rules.kind-ApplicationRule.sourceAddresses`

Source IP addresses or ranges. Defaults to `*` when no source IP groups are given either.

- Required: No
- Type: array

### Parameter: `ruleCollections.rules.kind-ApplicationRule.sourceIpGroups`

Resource IDs of the source IP groups.

- Required: No
- Type: array

### Parameter: `ruleCollections.rules.kind-ApplicationRule.targetFqdns`

Destination FQDNs.

- Required: No
- Type: array

### Parameter: `ruleCollections.rules.kind-ApplicationRule.targetUrls`

Destination URLs. Requires the Premium tier.

- Required: No
- Type: array

### Parameter: `ruleCollections.rules.kind-ApplicationRule.terminateTLS`

Terminate TLS connections for this rule. Requires the Premium tier. Defaults to `false`.

- Required: No
- Type: bool

### Parameter: `ruleCollections.rules.kind-ApplicationRule.webCategories`

Web categories.

- Required: No
- Type: array

### Variant: `ruleCollections.rules.kind-NetworkRule`
A network rule.

To use this variant, set the property `kind` to `NetworkRule`.

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`kind`](#parameter-rulecollectionsruleskind-networkrulekind) | string | Kind of the rule. |
| [`name`](#parameter-rulecollectionsruleskind-networkrulename) | string | Name of the rule. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`destinationAddresses`](#parameter-rulecollectionsruleskind-networkruledestinationaddresses) | array | Destination IP addresses or service tags. Defaults to `*` when no other destination is given. |
| [`destinationFqdns`](#parameter-rulecollectionsruleskind-networkruledestinationfqdns) | array | Destination FQDNs. Requires DNS proxy. |
| [`destinationIpGroups`](#parameter-rulecollectionsruleskind-networkruledestinationipgroups) | array | Resource IDs of the destination IP groups. |
| [`destinationPorts`](#parameter-rulecollectionsruleskind-networkruledestinationports) | array | Destination ports or port ranges. Defaults to `*`. |
| [`ipProtocols`](#parameter-rulecollectionsruleskind-networkruleipprotocols) | array | Network protocols. Defaults to `Any`. |
| [`sourceAddresses`](#parameter-rulecollectionsruleskind-networkrulesourceaddresses) | array | Source IP addresses or ranges. Defaults to `*` when no source IP groups are given either. |
| [`sourceIpGroups`](#parameter-rulecollectionsruleskind-networkrulesourceipgroups) | array | Resource IDs of the source IP groups. |

### Parameter: `ruleCollections.rules.kind-NetworkRule.kind`

Kind of the rule.

- Required: Yes
- Type: string
- Allowed:
  ```Bicep
  [
    'NetworkRule'
  ]
  ```

### Parameter: `ruleCollections.rules.kind-NetworkRule.name`

Name of the rule.

- Required: Yes
- Type: string

### Parameter: `ruleCollections.rules.kind-NetworkRule.destinationAddresses`

Destination IP addresses or service tags. Defaults to `*` when no other destination is given.

- Required: No
- Type: array

### Parameter: `ruleCollections.rules.kind-NetworkRule.destinationFqdns`

Destination FQDNs. Requires DNS proxy.

- Required: No
- Type: array

### Parameter: `ruleCollections.rules.kind-NetworkRule.destinationIpGroups`

Resource IDs of the destination IP groups.

- Required: No
- Type: array

### Parameter: `ruleCollections.rules.kind-NetworkRule.destinationPorts`

Destination ports or port ranges. Defaults to `*`.

- Required: No
- Type: array

### Parameter: `ruleCollections.rules.kind-NetworkRule.ipProtocols`

Network protocols. Defaults to `Any`.

- Required: No
- Type: array
- Allowed:
  ```Bicep
  [
    'Any'
    'ICMP'
    'TCP'
    'UDP'
  ]
  ```

### Parameter: `ruleCollections.rules.kind-NetworkRule.sourceAddresses`

Source IP addresses or ranges. Defaults to `*` when no source IP groups are given either.

- Required: No
- Type: array

### Parameter: `ruleCollections.rules.kind-NetworkRule.sourceIpGroups`

Resource IDs of the source IP groups.

- Required: No
- Type: array

### Variant: `ruleCollections.rules.kind-NatRule`
A NAT (DNAT) rule.

To use this variant, set the property `kind` to `NatRule`.

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`destinationAddresses`](#parameter-rulecollectionsruleskind-natruledestinationaddresses) | array | Destination IP addresses, the public IP addresses of the firewall. |
| [`destinationPorts`](#parameter-rulecollectionsruleskind-natruledestinationports) | array | Destination ports. |
| [`kind`](#parameter-rulecollectionsruleskind-natrulekind) | string | Kind of the rule. |
| [`name`](#parameter-rulecollectionsruleskind-natrulename) | string | Name of the rule. |
| [`translatedPort`](#parameter-rulecollectionsruleskind-natruletranslatedport) | string | The translated port. |

**Conditional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`translatedAddress`](#parameter-rulecollectionsruleskind-natruletranslatedaddress) | string | The translated address. Required if `translatedFqdn` is not set. |
| [`translatedFqdn`](#parameter-rulecollectionsruleskind-natruletranslatedfqdn) | string | The translated FQDN. Required if `translatedAddress` is not set. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`ipProtocols`](#parameter-rulecollectionsruleskind-natruleipprotocols) | array | Network protocols. Defaults to `Any`. |
| [`sourceAddresses`](#parameter-rulecollectionsruleskind-natrulesourceaddresses) | array | Source IP addresses or ranges. Defaults to `*` when no source IP groups are given either. |
| [`sourceIpGroups`](#parameter-rulecollectionsruleskind-natrulesourceipgroups) | array | Resource IDs of the source IP groups. |

### Parameter: `ruleCollections.rules.kind-NatRule.destinationAddresses`

Destination IP addresses, the public IP addresses of the firewall.

- Required: Yes
- Type: array

### Parameter: `ruleCollections.rules.kind-NatRule.destinationPorts`

Destination ports.

- Required: Yes
- Type: array

### Parameter: `ruleCollections.rules.kind-NatRule.kind`

Kind of the rule.

- Required: Yes
- Type: string
- Allowed:
  ```Bicep
  [
    'NatRule'
  ]
  ```

### Parameter: `ruleCollections.rules.kind-NatRule.name`

Name of the rule.

- Required: Yes
- Type: string

### Parameter: `ruleCollections.rules.kind-NatRule.translatedPort`

The translated port.

- Required: Yes
- Type: string

### Parameter: `ruleCollections.rules.kind-NatRule.translatedAddress`

The translated address. Required if `translatedFqdn` is not set.

- Required: No
- Type: string

### Parameter: `ruleCollections.rules.kind-NatRule.translatedFqdn`

The translated FQDN. Required if `translatedAddress` is not set.

- Required: No
- Type: string

### Parameter: `ruleCollections.rules.kind-NatRule.ipProtocols`

Network protocols. Defaults to `Any`.

- Required: No
- Type: array
- Allowed:
  ```Bicep
  [
    'Any'
    'ICMP'
    'TCP'
    'UDP'
  ]
  ```

### Parameter: `ruleCollections.rules.kind-NatRule.sourceAddresses`

Source IP addresses or ranges. Defaults to `*` when no source IP groups are given either.

- Required: No
- Type: array

### Parameter: `ruleCollections.rules.kind-NatRule.sourceIpGroups`

Resource IDs of the source IP groups.

- Required: No
- Type: array

## Outputs

| Output | Type | Description |
| :-- | :-- | :-- |
| `name` | string | The name of the deployed rule collection group. |
| `resourceGroupName` | string | The resource group of the deployed rule collection group. |
| `resourceId` | string | The resource ID of the deployed rule collection group. |

## Data Collection

The software may collect information about you and your use of the software and send it to Microsoft. Microsoft may use this information to provide services and improve our products and services. You may turn off the telemetry as described in the [repository](https://aka.ms/avm/telemetry). There are also some features in the software that may enable you and Microsoft to collect data from users of your applications. If you use these features, you must comply with applicable law, including providing appropriate notices to users of your applications together with a copy of Microsoft's privacy statement. Our privacy statement is located at <https://go.microsoft.com/fwlink/?LinkID=824704>. You can learn more about data collection and use in the help documentation and our privacy statement. Your use of the software operates as your consent to these practices.
