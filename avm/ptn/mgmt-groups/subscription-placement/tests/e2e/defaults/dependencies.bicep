targetScope = 'managementGroup'

@description('Required. The scope of the subscription billing.')
@secure()
param subscriptionBillingScope string

resource managementGroup 'Microsoft.Management/managementGroups@2023-04-01' = {
  scope: tenant()
  name: 'subpl-${uniqueString(deployment().name)}-enabled'
  properties: {
    displayName: 'Test Management Group'
    details: {
      parent: {
        id: az.managementGroup().id
      }
    }
  }
}

resource managementGroup2 'Microsoft.Management/managementGroups@2023-04-01' = {
  scope: tenant()
  name: 'subpl-${uniqueString(deployment().name)}-disabled'
  properties: {
    displayName: 'Test Management Group'
    details: {
      parent: {
        id: az.managementGroup().id
      }
    }
  }
}

module subVending 'br/public:avm/ptn/lz/sub-vending:0.4.0' = {
  name: 'subVendingDeployment'
  params: {
    subscriptionAliasEnabled: true
    subscriptionAliasName: 'subpl-${uniqueString(deployment().name)}'
    subscriptionBillingScope: subscriptionBillingScope
    subscriptionDisplayName: 'subpl-${uniqueString(deployment().name)}'
    subscriptionManagementGroupAssociationEnabled: true
    subscriptionManagementGroupId: az.managementGroup().name

    subscriptionTags: {
      avmTest: 'true'
    }
    subscriptionWorkload: 'Production'
    resourceProviders: {}
  }
}

@description('Output of the management group resource ID.')
output managementGroupId string = managementGroup.id

@description('Output of the management group name.')
output managementGroupName string = managementGroup.name

@description('Output of the second management group resource ID.')
output managementGroupId2 string = managementGroup2.id

@description('Output of the second management group name.')
output managementGroupName2 string = managementGroup2.name

@description('Output of the subscription vending resource ID.')
output subVendingResourceId string = subVending.outputs.subscriptionResourceId

@description('Output of the subscription vending subscription ID.')
output subVendingSubscriptionId string = subVending.outputs.subscriptionId
