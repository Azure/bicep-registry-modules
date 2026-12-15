targetScope = 'subscription'

metadata name = 'Deploying the rule collection groups separately'
metadata description = 'This instance deploys the policy without rules. The rule collection groups are then deployed separately to the existing policy, addressed by its resource ID, one group at a time, as a separate rules pipeline would. The groups are typed with the exported `ruleCollectionGroupType`.'

// ========== //
// Parameters //
// ========== //

@description('Optional. The name of the resource group to deploy for testing purposes.')
@maxLength(90)
param resourceGroupName string = 'dep-${namePrefix}-network.firewallpolicies-${serviceShort}-rg'

@description('Optional. The location to deploy resources to.')
param resourceLocation string = deployment().location

@description('Optional. A short identifier for the kind of deployment. Should be kept short to not run into resource-name length-constraints.')
param serviceShort string = 'nfprcg'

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

module nestedDependencies 'dependencies.bicep' = {
  scope: resourceGroup
  name: '${uniqueString(deployment().name, resourceLocation)}-nestedDependencies'
  params: {
    ipGroupName: 'dep-${namePrefix}-ipg-${serviceShort}'
    location: resourceLocation
  }
}

// ============== //
// Test Execution //
// ============== //

// The policy itself, without rule collection groups
@batchSize(1)
module testDeployment '../../../main.bicep' = [
  for iteration in ['init', 'idem']: {
    scope: resourceGroup
    name: '${uniqueString(deployment().name, resourceLocation)}-test-${serviceShort}-${iteration}'
    params: {
      name: '${namePrefix}${serviceShort}001'
      location: resourceLocation
      tier: 'Standard'
    }
  }
]

// The rules, deployed separately to the existing policy
// ======================================================
import { ruleCollectionGroupType } from '../../../main.bicep'

var firewallPolicyResourceId = resourceId(
  subscription().subscriptionId,
  resourceGroupName,
  'Microsoft.Network/firewallPolicies',
  '${namePrefix}${serviceShort}001'
)

var ipGroupResourceId = resourceId(
  subscription().subscriptionId,
  resourceGroupName,
  'Microsoft.Network/ipGroups',
  'dep-${namePrefix}-ipg-${serviceShort}'
)

var ruleCollectionGroups ruleCollectionGroupType[] = [
  {
    name: 'platform-landing-zones'
    priority: 300
    ruleCollections: [
      {
        name: 'on-prem'
        priority: 100
        ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
        action: {
          type: 'Allow'
        }
        rules: [
          {
            ruleType: 'NetworkRule'
            name: 'on-prem-to-sql'
            description: 'SQL from the on-premises networks.'
            sourceIpGroups: [
              ipGroupResourceId
            ]
            destinationAddresses: [
              '10.0.2.0/24'
            ]
            destinationPorts: [
              '1433'
            ]
            ipProtocols: [
              'TCP'
            ]
          }
        ]
      }
    ]
  }
  {
    name: 'application-landing-zones'
    priority: 400
    ruleCollections: [
      {
        name: 'internet'
        priority: 100
        ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
        action: {
          type: 'Allow'
        }
        rules: [
          {
            ruleType: 'ApplicationRule'
            name: 'github'
            description: 'HTTPS to GitHub.'
            sourceIpGroups: [
              ipGroupResourceId
            ]
            targetFqdns: [
              'github.com'
              '*.github.com'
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
    ]
  }
]

// Rule collection groups of one policy must be deployed one after the other
@batchSize(1)
module ruleCollectionGroupDeployment '../../../rule-collection-group/main.bicep' = [
  for (ruleCollectionGroup, index) in ruleCollectionGroups: {
    scope: az.resourceGroup(split(firewallPolicyResourceId, '/')[4])
    name: '${uniqueString(deployment().name, resourceLocation)}-rcg-${serviceShort}-${index}'
    params: {
      firewallPolicyName: last(split(firewallPolicyResourceId, '/'))
      name: ruleCollectionGroup.name
      priority: ruleCollectionGroup.priority
      ruleCollections: ruleCollectionGroup.?ruleCollections
    }
    dependsOn: [
      nestedDependencies
      testDeployment
    ]
  }
]
