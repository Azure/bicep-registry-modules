@description('Required. The name of the remote virtual network.')
param name string

@description('Optional. The location for the remote virtual network.')
param location string = resourceGroup().location

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2026-03-01' = {
  name: name
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        '10.0.0.0/16'
      ]
    }
  }
}

@description('The resource ID of the remote virtual network.')
output resourceId string = virtualNetwork.id
