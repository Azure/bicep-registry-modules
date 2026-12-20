targetScope = 'subscription'

metadata name = 'Using rule collection groups'
metadata description = 'This instance deploys the module with a NAT rule collection and filter rule collections with network and application rules, typed with the exported `ruleCollectionGroupType`.'

// ========== //
// Parameters //
// ========== //

@description('Optional. The name of the resource group to deploy for testing purposes.')
@maxLength(90)
param resourceGroupName string = 'dep-${namePrefix}-network.firewallpolicies-${serviceShort}-rg'

@description('Optional. The location to deploy resources to.')
param resourceLocation string = deployment().location

@description('Optional. A short identifier for the kind of deployment. Should be kept short to not run into resource-name length-constraints.')
param serviceShort string = 'nfprc'

@description('Optional. A token to inject into the name of each resource.')
param namePrefix string = '#_namePrefix_#'

// ============ //
// Dependencies //
// ============ //

// General resources
// =================
resource resourceGroup 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: resourceGroupName
  location: resourceLocation
}

// ============== //
// Test Execution //
// ============== //

@batchSize(1)
module testDeployment '../../../main.bicep' = [
  for iteration in ['init', 'idem']: {
    scope: resourceGroup
    name: '${uniqueString(deployment().name, resourceLocation)}-test-${serviceShort}-${iteration}'
    params: {
      name: '${namePrefix}${serviceShort}001'
      location: resourceLocation
      tier: 'Standard'
      ruleCollectionGroups: [
        {
          name: 'port-forwarding'
          priority: 100
          ruleCollections: [
            {
              name: 'dnat-inbound'
              priority: 100
              ruleCollectionType: 'FirewallPolicyNatRuleCollection'
              action: {
                type: 'DNAT'
              }
              rules: [
                {
                  ruleType: 'NatRule'
                  name: 'rdp-jumphost'
                  description: 'RDP from the management network to the jump host.'
                  sourceAddresses: [
                    '203.0.113.0/24'
                  ]
                  destinationAddresses: [
                    '198.51.100.10'
                  ]
                  destinationPorts: [
                    '3389'
                  ]
                  ipProtocols: [
                    'TCP'
                  ]
                  translatedAddress: '10.0.0.4'
                  translatedPort: '3389'
                }
              ]
            }
          ]
        }
        {
          name: 'general'
          priority: 200
          ruleCollections: [
            {
              name: 'allow-network'
              priority: 100
              ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
              action: {
                type: 'Allow'
              }
              rules: [
                {
                  ruleType: 'NetworkRule'
                  name: 'dns'
                  description: 'DNS to the DNS servers.'
                  sourceAddresses: [
                    '10.0.0.0/16'
                  ]
                  destinationAddresses: [
                    '10.0.1.4'
                    '10.0.1.5'
                  ]
                  destinationPorts: [
                    '53'
                  ]
                  ipProtocols: [
                    'TCP'
                    'UDP'
                  ]
                }
                {
                  ruleType: 'NetworkRule'
                  name: 'azure-monitor'
                  description: 'HTTPS to Azure Monitor, addressed by its service tag.'
                  sourceAddresses: [
                    '10.0.0.0/16'
                  ]
                  destinationAddresses: [
                    'AzureMonitor'
                  ]
                  destinationPorts: [
                    '443'
                  ]
                  ipProtocols: [
                    'TCP'
                  ]
                }
              ]
            }
            {
              name: 'allow-application'
              priority: 200
              ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
              action: {
                type: 'Allow'
              }
              rules: [
                {
                  ruleType: 'ApplicationRule'
                  name: 'windows-update'
                  description: 'Windows Update, addressed by its FQDN tag.'
                  sourceAddresses: [
                    '10.0.0.0/16'
                  ]
                  fqdnTags: [
                    'WindowsUpdate'
                  ]
                  protocols: [
                    {
                      port: 80
                      protocolType: 'Http'
                    }
                    {
                      port: 443
                      protocolType: 'Https'
                    }
                  ]
                }
                {
                  ruleType: 'ApplicationRule'
                  name: 'microsoft-learn'
                  description: 'HTTPS to Microsoft Learn.'
                  sourceAddresses: [
                    '10.0.0.0/16'
                  ]
                  targetFqdns: [
                    'learn.microsoft.com'
                  ]
                  protocols: [
                    {
                      port: 443
                      protocolType: 'Https'
                    }
                  ]
                }
              ]
            }
            {
              name: 'deny-smb'
              priority: 3000
              ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
              action: {
                type: 'Deny'
              }
              rules: [
                {
                  ruleType: 'NetworkRule'
                  name: 'smb'
                  description: 'SMB out of the virtual network.'
                  sourceAddresses: [
                    '10.0.0.0/16'
                  ]
                  destinationAddresses: [
                    '*'
                  ]
                  destinationPorts: [
                    '445'
                  ]
                  ipProtocols: [
                    'TCP'
                  ]
                }
              ]
            }
          ]
        }
      ]
    }
  }
]
