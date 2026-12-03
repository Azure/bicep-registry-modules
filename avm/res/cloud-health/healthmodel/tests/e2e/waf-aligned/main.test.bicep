targetScope = 'subscription'

metadata name = 'WAF-aligned'
metadata description = 'Deploys an Azure Monitor health model aligned with the Well-Architected Framework.'

// ========== //
// Parameters //
// ========== //

@description('Optional. The name of the resource group to deploy for testing purposes.')
@maxLength(90)
param resourceGroupName string = 'dep-${namePrefix}-cloud-health.healthmodel-${serviceShort}-rg'

@description('Optional. Sets a short deployment identifier. Use a short value to meet resource name limits.')
param serviceShort string = 'chhwaf'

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
      diagnosticSettings: [
        {
          name: 'customSetting'
          workspaceResourceId: diagnosticDependencies.outputs.logAnalyticsWorkspaceResourceId
        }
      ]
      tags: {
        'hidden-title': 'This is visible in the resource name'
        Environment: 'Non-Prod'
        Role: 'DeploymentValidation'
      }
      authenticationSettings: [
        {
          name: 'sharedauth'
          managedIdentityName: 'SystemAssigned'
        }
      ]
      signalDefinitions: [
        {
          name: 'heartbeat'
          properties: {
            signalKind: 'LogAnalyticsQuery'
            displayName: 'Heartbeat'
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
      discoveryRules: [
        {
          name: 'resources'
          authenticationSettingName: 'sharedauth'
          specification: {
            kind: 'ResourceGraphQuery'
            resourceGraphQuery: 'Resources | project id | take 1'
          }
          addRecommendedSignals: 'Disabled'
          addResourceHealthSignal: 'Disabled'
          discoverRelationships: 'Disabled'
        }
      ]
      entities: [
        {
          name: 'platformroot'
          displayName: 'Platform Root'
          healthObjective: 99
          impact: 'Standard'
          signalGroups: {
            azureLogAnalytics: {
              authenticationSetting: 'sharedauth'
              logAnalyticsWorkspaceResourceId: diagnosticDependencies.outputs.logAnalyticsWorkspaceResourceId
              signals: [
                {
                  name: 'heartbeat'
                  signalKind: 'LogAnalyticsQuery'
                  signalDefinitionName: 'heartbeat'
                }
              ]
            }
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
                'heartbeat'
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
          displayName: 'Manual Child'
          impact: 'Limited'
        }
      ]
      relationships: [
        {
          name: 'rootToPlatform'
          parentEntityName: '${namePrefix}${serviceShort}001'
          childType: 'Entity'
          childEntityName: 'platformroot'
        }
        {
          name: 'platformToManual'
          parentEntityName: 'platformroot'
          childType: 'Entity'
          childEntityName: 'manualchild'
        }
      ]
    }
  }
]
