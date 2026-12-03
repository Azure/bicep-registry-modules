targetScope = 'subscription'

metadata name = 'Using large parameter set'
metadata description = 'Deploys most module features. It uses unequal child counts and both relationship routes.'

// ========== //
// Parameters //
// ========== //

@description('Optional. The name of the resource group to deploy for testing purposes.')
@maxLength(90)
param resourceGroupName string = 'dep-${namePrefix}-cloud-health.healthmodel-${serviceShort}-rg'

@description('Optional. Sets a short deployment identifier. Use a short value to meet resource name limits.')
param serviceShort string = 'chhmax'

@description('Optional. A token to inject into the name of each resource. This value can be automatically injected by the CI.')
param namePrefix string = '#_namePrefix_#'

// The test uses a region that supports CloudHealth 2026-11-01.
#disable-next-line no-hardcoded-location
var enforcedLocation = 'centralus'

// ============ //
// Dependencies //
// ============ //

// General resources
// =================
resource resourceGroup 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: resourceGroupName
  location: enforcedLocation
}

// Diagnostics
// ===========
module diagnosticDependencies '../../../../../../../utilities/e2e-template-assets/templates/diagnostic.dependencies.bicep' = {
  scope: resourceGroup
  name: '${uniqueString(deployment().name, enforcedLocation)}-diagnosticDependencies'
  params: {
    storageAccountName: 'dep${namePrefix}diasa${serviceShort}01'
    logAnalyticsWorkspaceName: 'dep-${namePrefix}-law-${serviceShort}'
    eventHubNamespaceEventHubName: 'dep-${namePrefix}-evh-${serviceShort}'
    eventHubNamespaceName: 'dep-${namePrefix}-evhns-${serviceShort}'
    location: enforcedLocation
  }
}

// ============== //
// Test Execution //
// ============== //

@batchSize(1)
module testDeployment '../../../main.bicep' = [
  for iteration in ['init', 'idem']: {
    scope: resourceGroup
    name: '${uniqueString(deployment().name, enforcedLocation)}-test-${serviceShort}-${iteration}'
    params: {
      name: '${namePrefix}${serviceShort}001'
      location: enforcedLocation
      managedIdentities: {
        systemAssigned: true
      }
      lock: {
        kind: 'CanNotDelete'
        name: 'myCustomLockName'
      }
      tags: {
        'hidden-title': 'This is visible in the resource name'
        Environment: 'Non-Prod'
        Role: 'DeploymentValidation'
      }
      roleAssignments: [
        {
          principalId: deployer().objectId
          roleDefinitionIdOrName: 'Reader'
        }
      ]
      diagnosticSettings: [
        {
          name: 'customSetting'
          workspaceResourceId: diagnosticDependencies.outputs.logAnalyticsWorkspaceResourceId
        }
      ]
      // One authentication setting, referenced by both discovery rules below.
      authenticationSettings: [
        {
          name: 'sharedauth'
          managedIdentityName: 'SystemAssigned'
        }
      ]
      // Two discovery rules with unequal, distinct queries.
      discoveryRules: [
        {
          name: 'vmrule'
          authenticationSettingName: 'sharedauth'
          specification: {
            kind: 'ResourceGraphQuery'
            resourceGraphQuery: 'Resources | where type == \'microsoft.compute/virtualmachines\' | project id'
          }
          addRecommendedSignals: 'Enabled'
          discoverRelationships: 'Disabled'
        }
        {
          name: 'sarule'
          authenticationSettingName: 'sharedauth'
          specification: {
            kind: 'ResourceGraphQuery'
            resourceGraphQuery: 'Resources | where type == \'microsoft.storage/storageaccounts\' | project id'
          }
          addRecommendedSignals: 'Enabled'
          addResourceHealthSignal: 'Enabled'
          discoverRelationships: 'Disabled'
        }
      ]
      // Two authored entities: a parent root and a manually tracked child (used by the direct selector route).
      entities: [
        {
          name: 'platformroot'
          displayName: 'Platform Root'
          healthObjective: 99
          impact: 'Standard'
          signalGroups: {
            dependencies: {
              aggregationType: 'BestOf'
              ignoreUnknown: true
            }
          }
          signalAggregationGroups: [
            {
              name: 'platform-signals'
              aggregationType: 'BestOf'
              ignoreUnknown: true
              members: [
                'declared-signal'
              ]
            }
          ]
          alerts: {
            degraded: {
              severity: 'Sev2'
              description: 'Platform degraded'
            }
            unhealthy: {
              severity: 'Sev1'
              description: 'Platform unhealthy'
            }
          }
        }
        {
          name: 'manualchild'
          displayName: 'Manually Tracked Dependency'
          impact: 'Limited'
        }
      ]
      // Three relationships covering both selector routes with unequal targets:
      // - two via the discovery route (childType == 'DiscoveryRule'), resolved to each rule's returned entityName
      // - one via the direct route (childType == 'Entity'), pointing at an authored entity
      relationships: [
        {
          name: 'rootToVms'
          parentEntityName: 'platformroot'
          childType: 'DiscoveryRule'
          childDiscoveryRuleName: 'vmrule'
        }
        {
          name: 'rootToStorage'
          parentEntityName: 'platformroot'
          childType: 'DiscoveryRule'
          childDiscoveryRuleName: 'sarule'
        }
        {
          name: 'rootToManual'
          parentEntityName: 'platformroot'
          childType: 'Entity'
          childEntityName: 'manualchild'
        }
      ]
      // Two signal definitions of different kinds, proving the discriminated union accepts distinct shapes
      // side by side in the same array.
      signalDefinitions: [
        {
          name: 'cpuHighSignalDef'
          properties: {
            signalKind: 'AzureResourceMetric'
            displayName: 'High CPU'
            metricName: 'Percentage CPU'
            metricNamespace: 'microsoft.compute/virtualmachines'
            aggregationType: 'Average'
            timeGrain: 'PT5M'
            evaluationRules: {
              unhealthyRule: {
                operator: 'GreaterThan'
                threshold: 90
              }
            }
          }
        }
        {
          name: 'heartbeatSignalDef'
          properties: {
            signalKind: 'LogAnalyticsQuery'
            displayName: 'Missing Heartbeat'
            queryText: 'Heartbeat | summarize count()'
            evaluationRules: {
              unhealthyRule: {
                operator: 'LessThan'
                threshold: 1
              }
            }
          }
        }
      ]
    }
  }
]
