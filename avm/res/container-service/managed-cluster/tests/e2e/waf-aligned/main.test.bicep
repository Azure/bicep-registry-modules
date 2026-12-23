targetScope = 'subscription'

metadata name = 'WAF-aligned'
metadata description = 'This instance deploys the module in alignment with the best-practices of the Well-Architected Framework.'

// ========== //
// Parameters //
// ========== //

@description('Optional. The test resource group name. Defaults to a deployment-specific name.')
@maxLength(90)
// e.g., for a module 'network/private-endpoint' you could use 'dep-dev-network.privateendpoints-${serviceShort}-rg'
param resourceGroupName string = 'dep-${namePrefix}-aks-${serviceShort}-${uniqueString(deployment().name, resourceLocation)}-rg'

@description('Optional. The location to deploy resources to.')
param resourceLocation string = deployment().location

@description('Optional. A short identifier for the kind of deployment. Should be kept short to not run into resource-name length-constraints.')
// e.g., for a module 'network/private-endpoint' you could use 'npe' as a prefix and then 'waf' as a suffix for the waf-aligned test
param serviceShort string = 'cswaf'

@description('Optional. A token to inject into the name of each resource. This value can be automatically injected by the CI.')
param namePrefix string = '#_namePrefix_#'

@secure()
@description('Optional. HTTPS authentication key for the Flux source. Empty for the public test repository; still exercises secure parameter forwarding.')
param fluxHttpsKey string = ''

// ============ //
// Dependencies //
// ============ //

module nestedDependencies 'dependencies.bicep' = {
  scope: resourceGroup
  name: '${uniqueString(deployment().name, resourceLocation)}-nestedDependencies'
  params: {
    managedIdentityName: 'dep-${namePrefix}-msi-${serviceShort}'
    privateDnsZoneName: 'privatelink.${resourceLocation}.azmk8s.io'
    virtualNetworkName: 'dep-${namePrefix}-vnet-${serviceShort}'
    location: resourceLocation
  }
}

// Diagnostics
// ===========
module diagnosticDependencies '../../../../../../../utilities/e2e-template-assets/templates/diagnostic.dependencies.bicep' = {
  scope: resourceGroup
  name: '${uniqueString(deployment().name, resourceLocation)}-diagnosticDependencies'
  params: {
    storageAccountName: 'dep${namePrefix}diasa${serviceShort}01'
    logAnalyticsWorkspaceName: 'dep-${namePrefix}-law-${serviceShort}'
    eventHubNamespaceEventHubName: 'dep-${namePrefix}-evh-${serviceShort}'
    eventHubNamespaceName: 'dep-${namePrefix}-evhns-${serviceShort}'
    location: resourceLocation
  }
}

// General resources
// =================
resource resourceGroup 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: resourceGroupName
  location: resourceLocation
  tags: {
    SecurityControl: 'Ignore' // Temporary local test only. Remove before committing.
  }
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
      apiServerAccessProfile: {
        enablePrivateCluster: true
        privateDNSZone: nestedDependencies.outputs.privateDnsZoneResourceId
      }
      primaryAgentPoolProfiles: [
        {
          availabilityZones: [
            3
          ]
          count: 1
          enableAutoScaling: true
          maxCount: 3
          maxPods: 50
          minCount: 3
          mode: 'System'
          name: 'systempool'
          nodeTaints: [
            'CriticalAddonsOnly=true:NoSchedule'
          ]
          osDiskSizeGB: 0
          osType: 'Linux'
          type: 'VirtualMachineScaleSets'
          vmSize: 'Standard_D8ds_v5'
          vnetSubnetResourceId: '${nestedDependencies.outputs.vNetResourceId}/subnets/defaultSubnet'
        }
      ]
      agentPools: [
        {
          availabilityZones: [
            3
          ]
          count: 2
          enableAutoScaling: true
          maxCount: 3
          maxPods: 50
          minCount: 3
          minPods: 2
          mode: 'User'
          name: 'userpool1'
          nodeLabels: {}
          osDiskType: 'Ephemeral'
          osDiskSizeGB: 60
          osType: 'Linux'
          scaleSetEvictionPolicy: 'Delete'
          scaleSetPriority: 'Regular'
          type: 'VirtualMachineScaleSets'
          vmSize: 'Standard_D8ds_v5'
          vnetSubnetResourceId: '${nestedDependencies.outputs.vNetResourceId}/subnets/defaultSubnet'
        }
        {
          availabilityZones: [
            3
          ]
          count: 2
          enableAutoScaling: true
          maxCount: 3
          maxPods: 50
          minCount: 3
          minPods: 2
          mode: 'User'
          name: 'userpool2'
          nodeLabels: {}
          osDiskType: 'Ephemeral'
          osDiskSizeGB: 60
          osType: 'Linux'
          scaleSetEvictionPolicy: 'Delete'
          scaleSetPriority: 'Regular'
          type: 'VirtualMachineScaleSets'
          vmSize: 'Standard_D8ds_v5'
        }
      ]
      autoUpgradeProfile: {
        upgradeChannel: 'stable'
        nodeOSUpgradeChannel: 'Unmanaged'
      }
      maintenanceConfigurations: [
        {
          name: 'aksManagedAutoUpgradeSchedule'
          maintenanceWindow: {
            schedule: {
              weekly: {
                intervalWeeks: 1
                dayOfWeek: 'Sunday'
              }
            }
            durationHours: 4
            utcOffset: '+00:00'
            startDate: '2024-07-15'
            startTime: '00:00'
          }
        }
        {
          name: 'aksManagedNodeOSUpgradeSchedule'
          maintenanceWindow: {
            schedule: {
              weekly: {
                intervalWeeks: 1
                dayOfWeek: 'Sunday'
              }
            }
            durationHours: 4
            utcOffset: '+00:00'
            startDate: '2024-07-15'
            startTime: '00:00'
          }
        }
      ]
      networkPlugin: 'azure'
      networkPolicy: 'azure'
      skuTier: 'Standard'
      dnsServiceIP: '10.10.200.10'
      serviceCidr: '10.10.200.0/24'
      omsAgentEnabled: true
      monitoringWorkspaceResourceId: diagnosticDependencies.outputs.logAnalyticsWorkspaceResourceId
      disableLocalAccounts: true
      securityProfile: {
        defender: {
          securityMonitoring: {
            enabled: true
          }
          logAnalyticsWorkspaceResourceId: diagnosticDependencies.outputs.logAnalyticsWorkspaceResourceId
        }
      }
      diagnosticSettings: [
        {
          name: 'customSetting'
          logCategoriesAndGroups: [
            {
              category: 'kube-apiserver'
            }
            {
              category: 'kube-controller-manager'
            }
            {
              category: 'kube-scheduler'
            }
            {
              category: 'cluster-autoscaler'
            }
          ]
          metricCategories: [
            {
              category: 'AllMetrics'
            }
          ]
          eventHubName: diagnosticDependencies.outputs.eventHubNamespaceEventHubName
          eventHubAuthorizationRuleResourceId: diagnosticDependencies.outputs.eventHubAuthorizationRuleId
          storageAccountResourceId: diagnosticDependencies.outputs.storageAccountResourceId
          workspaceResourceId: diagnosticDependencies.outputs.logAnalyticsWorkspaceResourceId
        }
      ]
      managedIdentities: {
        userAssignedResourceIds: [
          nestedDependencies.outputs.managedIdentityResourceId
        ]
      }
      tags: {
        'hidden-title': 'This is visible in the resource name'
        Environment: 'Non-Prod'
        Role: 'DeploymentValidation'
      }
      aadProfile: {
        enableAzureRBAC: true
        managed: true
      }
      fluxExtension: {
        fluxConfigurations: [
          {
            name: 'namespaces'
            namespace: 'flux-system'
            scope: 'cluster'
            configurationProtectedSettings: {
              httpsKey: fluxHttpsKey
            }
            gitRepository: {
              url: 'https://github.com/Azure/arc-k8s-demo'
              repositoryRef: {
                commit: '3de5aa7c0351ce00c5d7f752d0accff74af1ee3d'
              }
              syncIntervalInSeconds: 60
              timeoutInSeconds: 180
            }
            kustomizations: {
              namespaces: {
                path: './namespaces'
                prune: true
                syncIntervalInSeconds: 60
                timeoutInSeconds: 180
              }
            }
          }
        ]
      }
    }
  }
]

module fluxValidation 'flux-validation.bicep' = {
  scope: resourceGroup
  name: '${uniqueString(deployment().name, resourceLocation)}-fluxValidation'
  params: {
    clusterName: testDeployment[1].outputs.name
    managedIdentityResourceId: nestedDependencies.outputs.managedIdentityResourceId
    managedIdentityPrincipalId: nestedDependencies.outputs.managedIdentityPrincipalId
  }
}
