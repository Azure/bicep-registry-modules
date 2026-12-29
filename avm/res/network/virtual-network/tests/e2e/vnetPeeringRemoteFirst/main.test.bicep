targetScope = 'subscription'

metadata name = 'Deploying the remote peering first'
metadata description = 'This instance deploys the remote virtual network peering before the local peering.'

@description('Optional. The name of the resource group to deploy for testing purposes.')
@maxLength(90)
param resourceGroupName string = 'dep-${namePrefix}-network.virtualnetworks-${serviceShort}-rg'

@description('Optional. The location to deploy resources to.')
param resourceLocation string = deployment().location

@description('Optional. A short identifier for the kind of deployment.')
param serviceShort string = 'nvnpeerfirst'

@description('Optional. A token to inject into the name of each resource.')
param namePrefix string = '#_namePrefix_#'

resource resourceGroup 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: resourceGroupName
  location: resourceLocation
}

module remoteVirtualNetwork 'dependencies.bicep' = {
  name: '${uniqueString(deployment().name, resourceLocation)}-remoteVirtualNetwork'
  scope: resourceGroup
  params: {
    name: 'dep-${namePrefix}-vnet-${serviceShort}'
  }
}

@batchSize(1)
module testDeployment '../../../main.bicep' = [
  for iteration in ['init', 'idem']: {
    name: '${uniqueString(deployment().name, resourceLocation)}-test-${serviceShort}-${iteration}'
    scope: resourceGroup
    params: {
      name: '${namePrefix}${serviceShort}001'
      addressPrefixes: [
        '10.1.0.0/24'
      ]
      peerings: [
        {
          name: 'to-remote'
          allowForwardedTraffic: true
          remotePeeringAllowForwardedTraffic: false
          remotePeeringEnabled: true
          remotePeeringFirst: true
          remotePeeringName: 'to-local'
          remoteVirtualNetworkResourceId: remoteVirtualNetwork.outputs.resourceId
        }
      ]
    }
  }
]

@description('The resource ID of the local peering.')
output localPeeringResourceId string = '${testDeployment[1].outputs.resourceId}/virtualNetworkPeerings/to-remote'

@description('The resource ID of the remote peering.')
output remotePeeringResourceId string = '${remoteVirtualNetwork.outputs.resourceId}/virtualNetworkPeerings/to-local'
