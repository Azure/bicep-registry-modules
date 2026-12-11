@description('Required. The name of the IP group to create.')
param ipGroupName string

@description('Optional. The location to deploy resources to.')
param location string = resourceGroup().location

resource ipGroup 'Microsoft.Network/ipGroups@2025-07-01' = {
  name: ipGroupName
  location: location
  properties: {
    ipAddresses: [
      '10.10.0.0/16'
    ]
  }
}

@description('The resource ID of the created IP group.')
output ipGroupResourceId string = ipGroup.id
