targetScope = 'subscription'

metadata name = 'Using the simplified rule format'
metadata description = 'This instance deploys the module with rule collection groups in the simplified format: the rule collection type follows from the action, priorities are numbered and the rules get their defaults. A rule collection in the resource provider format is mixed in.'

// ========== //
// Parameters //
// ========== //

@description('Optional. The name of the resource group to deploy for testing purposes.')
@maxLength(90)
param resourceGroupName string = 'dep-${namePrefix}-network.firewallpolicies-${serviceShort}-rg'

@description('Optional. The location to deploy resources to.')
param resourceLocation string = deployment().location

@description('Optional. A short identifier for the kind of deployment. Should be kept short to not run into resource-name length-constraints.')
param serviceShort string = 'nfpsim'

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
              // DNAT creates a NAT rule collection
              name: 'dnat-inbound'
              action: 'DNAT'
              rules: [
                {
                  kind: 'NatRule'
                  name: 'rdp-jumphost'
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
              // Allow and Deny create a filter rule collection. Without a priority, it gets 100 plus its position.
              name: 'allow-network'
              action: 'Allow'
              rules: [
                {
                  kind: 'NetworkRule'
                  name: 'dns'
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
                  // Any source and the Any protocol by default
                  kind: 'NetworkRule'
                  name: 'azure-monitor'
                  destinationAddresses: [
                    'AzureMonitor'
                  ]
                  destinationPorts: [
                    '443'
                  ]
                }
              ]
            }
            {
              name: 'allow-application'
              action: 'Allow'
              rules: [
                {
                  kind: 'ApplicationRule'
                  name: 'windows-update'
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
                  kind: 'ApplicationRule'
                  name: 'microsoft-learn'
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
              // A rule collection in the resource provider format is passed through unchanged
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
                  sourceAddresses: [
                    '*'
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
            {
              // Any source, destination, port and protocol by default
              name: 'deny-all'
              action: 'Deny'
              priority: 4000
              rules: [
                {
                  kind: 'NetworkRule'
                  name: 'deny-any'
                }
              ]
            }
          ]
        }
      ]
    }
  }
]
