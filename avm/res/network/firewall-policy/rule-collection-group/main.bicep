metadata name = 'Firewall Policy Rule Collection Groups'
metadata description = 'This module deploys a Firewall Policy Rule Collection Group.'

@description('Conditional. The name of the parent Firewall Policy. Required if the template is used in a standalone deployment.')
param firewallPolicyName string

@description('Required. The name of the rule collection group to deploy.')
param name string

@description('Required. Priority of the Firewall Policy Rule Collection Group resource.')
param priority int

@description('Optional. Group of Firewall Policy rule collections. Each rule collection can be given in the resource provider format (with `ruleCollectionType`) or in the simplified format described by the exported `ruleCollectionType` (with `action` as a string and rules with `kind`). The simplified format derives the rule collection type from the action, numbers the priorities and fills in the rule defaults. Both formats can be mixed.')
param ruleCollections array?

@description('Optional. Enable/Disable usage telemetry for module.')
param enableTelemetry bool = true

var telemetryIdPrefix = loadJsonContent('metadata.json', 'telemetryIdPrefix')

// Rule collections in the resource provider format (with a `ruleCollectionType`) are passed through unchanged.
// Rule collections in the simplified format are converted:
// - `DNAT` becomes a NAT rule collection, `Allow` and `Deny` a filter rule collection.
// - A missing priority becomes 100 plus the position of the collection in the group.
// - Rules with a `kind` get their defaults: any source and destination when none is given, any port for
//   network rules, the `Any` protocol for network and NAT rules and no TLS termination for application rules.
//   Rules in the resource provider format (with a `ruleType`) are passed through unchanged.
var formattedRuleCollections = [
  for (ruleCollection, index) in (ruleCollections ?? []): contains(ruleCollection, 'ruleCollectionType')
    ? ruleCollection
    : {
        name: ruleCollection.name
        priority: ruleCollection.?priority ?? (100 + index)
        ruleCollectionType: ruleCollection.action == 'DNAT'
          ? 'FirewallPolicyNatRuleCollection'
          : 'FirewallPolicyFilterRuleCollection'
        action: {
          type: ruleCollection.action
        }
        rules: map(
          ruleCollection.?rules ?? [],
          rule =>
            contains(rule, 'kind')
              ? {
                  name: rule.name
                  ruleType: rule.kind
                  // Sources
                  sourceAddresses: (empty(rule.?sourceAddresses ?? []) && empty(rule.?sourceIpGroups ?? []))
                    ? ['*']
                    : (rule.?sourceAddresses ?? [])
                  sourceIpGroups: rule.?sourceIpGroups ?? []
                  // Destinations
                  destinationAddresses: (empty(rule.?destinationAddresses ?? []) && empty(rule.?fqdnTags ?? []) && empty(rule.?targetFqdns ?? []) && empty(rule.?targetUrls ?? []) && empty(rule.?webCategories ?? []) && empty(rule.?destinationIpGroups ?? []) && empty(rule.?destinationFqdns ?? []))
                    ? ['*']
                    : (rule.?destinationAddresses ?? [])
                  fqdnTags: rule.?fqdnTags ?? []
                  targetFqdns: rule.?targetFqdns ?? []
                  targetUrls: rule.?targetUrls ?? []
                  webCategories: rule.?webCategories ?? []
                  destinationIpGroups: rule.?destinationIpGroups ?? []
                  destinationFqdns: rule.?destinationFqdns ?? []
                  destinationPorts: rule.?destinationPorts ?? ((rule.kind == 'NetworkRule') ? ['*'] : [])
                  // Protocols
                  protocols: rule.?protocols
                  ipProtocols: rule.?ipProtocols ?? ((rule.kind != 'ApplicationRule') ? ['Any'] : [])
                  // Other settings
                  httpHeadersToInsert: rule.?httpHeaders ?? []
                  terminateTLS: rule.?terminateTLS ?? ((rule.kind == 'ApplicationRule') ? false : null)
                  translatedAddress: rule.?translatedAddress
                  translatedFqdn: rule.?translatedFqdn
                  translatedPort: rule.?translatedPort
                }
              : rule
        )
      }
]

#disable-next-line no-deployments-resources
resource avmTelemetry 'Microsoft.Resources/deployments@2025-04-01' = if (enableTelemetry) {
  name: '${telemetryIdPrefix}.${replace('-..--..-', '.', '-')}.${substring(uniqueString(deployment().name), 0, 4)}'
  properties: {
    mode: 'Incremental'
    template: {
      '$schema': 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#'
      contentVersion: '1.0.0.0'
      resources: []
      outputs: {
        telemetry: {
          type: 'String'
          value: 'For more information, see https://aka.ms/avm/TelemetryInfo'
        }
      }
    }
  }
}

resource firewallPolicy 'Microsoft.Network/firewallPolicies@2024-10-01' existing = {
  name: firewallPolicyName
}

resource ruleCollectionGroup 'Microsoft.Network/firewallPolicies/ruleCollectionGroups@2024-10-01' = {
  name: name
  parent: firewallPolicy
  properties: {
    priority: priority
    ruleCollections: formattedRuleCollections
  }
}

@description('The name of the deployed rule collection group.')
output name string = ruleCollectionGroup.name

@description('The resource ID of the deployed rule collection group.')
output resourceId string = ruleCollectionGroup.id

@description('The resource group of the deployed rule collection group.')
output resourceGroupName string = resourceGroup().name

// =============== //
//   Definitions   //
// =============== //

@export()
@description('A rule collection in the simplified format. The module derives the rule collection type from the action, numbers the priority when it is left out and fills in the rule defaults.')
type ruleCollectionType = {
  @description('Required. Name of the rule collection.')
  name: string

  @description('Required. Action of the rule collection. `DNAT` creates a NAT rule collection, `Allow` and `Deny` create a filter rule collection.')
  action: ('Allow' | 'Deny' | 'DNAT')

  @description('Optional. Priority of the rule collection, lower is processed earlier. Defaults to 100 plus the position of the rule collection in the group.')
  @minValue(100)
  @maxValue(65000)
  priority: int?

  @description('Optional. Rules of the rule collection.')
  rules: ruleType[]?
}

@export()
@discriminator('kind')
@description('A rule in the simplified format.')
type ruleType = applicationRuleType | networkRuleType | natRuleType

@export()
@description('An application rule in the simplified format.')
type applicationRuleType = {
  @description('Required. Kind of the rule.')
  kind: 'ApplicationRule'

  @description('Required. Name of the rule.')
  name: string

  @description('Optional. Source IP addresses or ranges. Defaults to `*` when no source IP groups are given either.')
  sourceAddresses: string[]?

  @description('Optional. Resource IDs of the source IP groups.')
  sourceIpGroups: string[]?

  @description('Optional. Destination IP addresses or service tags. Defaults to `*` when no other destination is given.')
  destinationAddresses: string[]?

  @description('Optional. FQDN tags.')
  fqdnTags: string[]?

  @description('Optional. Destination FQDNs.')
  targetFqdns: string[]?

  @description('Optional. Destination URLs. Requires the Premium tier.')
  targetUrls: string[]?

  @description('Optional. Web categories.')
  webCategories: string[]?

  @description('Required. Application protocols and ports.')
  protocols: applicationProtocolType[]

  @description('Optional. Terminate TLS connections for this rule. Requires the Premium tier. Defaults to `false`.')
  terminateTLS: bool?

  @description('Optional. HTTP headers to insert.')
  httpHeaders: httpHeaderType[]?
}

@export()
@description('A network rule in the simplified format.')
type networkRuleType = {
  @description('Required. Kind of the rule.')
  kind: 'NetworkRule'

  @description('Required. Name of the rule.')
  name: string

  @description('Optional. Source IP addresses or ranges. Defaults to `*` when no source IP groups are given either.')
  sourceAddresses: string[]?

  @description('Optional. Resource IDs of the source IP groups.')
  sourceIpGroups: string[]?

  @description('Optional. Destination IP addresses or service tags. Defaults to `*` when no other destination is given.')
  destinationAddresses: string[]?

  @description('Optional. Resource IDs of the destination IP groups.')
  destinationIpGroups: string[]?

  @description('Optional. Destination FQDNs. Requires DNS proxy.')
  destinationFqdns: string[]?

  @description('Optional. Destination ports or port ranges. Defaults to `*`.')
  destinationPorts: string[]?

  @description('Optional. Network protocols. Defaults to `Any`.')
  ipProtocols: ipProtocolType[]?
}

@export()
@description('A NAT (DNAT) rule in the simplified format.')
type natRuleType = {
  @description('Required. Kind of the rule.')
  kind: 'NatRule'

  @description('Required. Name of the rule.')
  name: string

  @description('Optional. Source IP addresses or ranges. Defaults to `*` when no source IP groups are given either.')
  sourceAddresses: string[]?

  @description('Optional. Resource IDs of the source IP groups.')
  sourceIpGroups: string[]?

  @description('Required. Destination IP addresses, the public IP addresses of the firewall.')
  destinationAddresses: string[]

  @description('Required. Destination ports.')
  destinationPorts: string[]

  @description('Optional. Network protocols. Defaults to `Any`.')
  ipProtocols: ipProtocolType[]?

  @description('Conditional. The translated address. Required if `translatedFqdn` is not set.')
  translatedAddress: string?

  @description('Conditional. The translated FQDN. Required if `translatedAddress` is not set.')
  translatedFqdn: string?

  @description('Required. The translated port.')
  translatedPort: string
}

@export()
@description('An application protocol of an application rule.')
type applicationProtocolType = {
  @description('Required. Port number.')
  @minValue(1)
  @maxValue(64000)
  port: int

  @description('Required. Protocol type.')
  protocolType: ('Http' | 'Https' | 'Mssql')
}

@export()
@description('An HTTP header to insert.')
type httpHeaderType = {
  @description('Required. Name of the header.')
  headerName: string

  @description('Required. Value of the header.')
  headerValue: string
}

@export()
@description('A network protocol.')
type ipProtocolType = ('Any' | 'ICMP' | 'TCP' | 'UDP')
