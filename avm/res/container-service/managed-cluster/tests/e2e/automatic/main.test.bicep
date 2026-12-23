targetScope = 'subscription'

metadata name = 'Using only defaults and use AKS Automatic mode'
metadata description = '''
This instance deploys the module with the set of automatic parameters.

AKS Automatic provides an opinionated, fully-managed cluster experience that automates node provisioning,
scaling, security, and other operational tasks. For more information, see the
[AKS Automatic documentation](https://learn.microsoft.com/azure/aks/intro-aks-automatic).
'''

// ========== //
// Parameters //
// ========== //

@description('Optional. The name of the resource group to deploy for testing purposes.')
@maxLength(90)
param resourceGroupName string = 'dep-${namePrefix}-containerservice.managedclusters-${serviceShort}-rg'

@description('Optional. The location to deploy resources to.')
param resourceLocation string = deployment().location

@description('Optional. A short identifier for the kind of deployment. Should be kept short to not run into resource-name length-constraints.')
param serviceShort string = 'csauto'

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
  tags: {
    SecurityControl: 'Ignore' // Temporary local test only. Remove before committing.
  }
}

@batchSize(1)
module testDeployment '../../../main.bicep' = [
  for iteration in ['init', 'idem']: {
    scope: resourceGroup
    name: '${uniqueString(deployment().name, resourceLocation)}-test-${serviceShort}-${iteration}'
    params: {
      name: '${namePrefix}${serviceShort}001'
      autoUpgradeProfile: {
        nodeOSUpgradeChannel: 'NodeImage'
      }
      disableLocalAccounts: true
      enableKeyvaultSecretsProvider: true
      enableSecretRotation: true
      aadProfile: {
        enableAzureRBAC: true
        managed: true
      }
      maintenanceConfigurations: [
        {
          name: 'aksManagedAutoUpgradeSchedule'
          maintenanceWindow: {
            schedule: {
              daily: null
              weekly: {
                intervalWeeks: 1
                dayOfWeek: 'Sunday'
              }
              absoluteMonthly: null
              relativeMonthly: null
            }
            durationHours: 4
            utcOffset: '+00:00'
            startDate: '2024-07-03'
            startTime: '00:00'
          }
        }
      ]
      managedIdentities: {
        systemAssigned: true
      }
      nodeProvisioningProfile: {
        mode: 'Auto'
      }
      nodeResourceGroupProfile: {
        restrictionLevel: 'ReadOnly'
      }
      outboundType: 'managedNATGateway'
      primaryAgentPoolProfiles: [] // AKS Automatic manages its system node pools.
      publicNetworkAccess: 'Enabled'
      skuName: 'Automatic'
      workloadAutoScalerProfile: {
        keda: {
          enabled: true
        }
        verticalPodAutoscaler: {
          enabled: true
        }
      }
      webApplicationRoutingEnabled: true
      defaultIngressControllerType: 'Internal'
    }
  }
]
