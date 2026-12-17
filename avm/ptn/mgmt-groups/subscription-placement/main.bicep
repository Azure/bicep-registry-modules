targetScope = 'tenant'

metadata name = 'subscription-placement'
metadata description = 'This module allows for placement of subscriptions to management groups.'

// ------------------
//    PARAMETERS
// ------------------

@description('Required. The management group IDs along with the subscriptions to be placed underneath them.')
param parSubscriptionPlacement subscriptionPlacementType[]

@description('Optional. Location for all resources.')
param location string = deployment().location

@description('Optional. Enable/Disable usage telemetry for module.')
param enableTelemetry bool = true

var telemetryIdPrefix = loadJsonContent('metadata.json', 'telemetryIdPrefix')

#disable-next-line no-deployments-resources
resource avmTelemetry 'Microsoft.Resources/deployments@2025-04-01' = if (enableTelemetry) {
  name: '${telemetryIdPrefix}.${replace('-..--..-', '.', '-')}.${substring(uniqueString(deployment().name, location), 0, 4)}'
  location: location
  properties: {
    mode: 'Incremental'
    template: {
      '$schema': 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#'
      contentVersion: '1.0.0.0'
      resources: []
      outputs: {
        telemetry: {
          type: 'String'
          value: 'For more information, see https://aka.ms/avm/TelemetryInfo'
        }
      }
    }
  }
}

module customSubscriptionPlacement './modules/helper.bicep' = [
  for (subscriptionPlacement, index) in parSubscriptionPlacement: if (!(subscriptionPlacement.?disableSubscriptionPlacement ?? false)) {
    name: 'subPlacment-${uniqueString(subscriptionPlacement.managementGroupId)}${index}'
    scope: managementGroup(subscriptionPlacement.managementGroupId)
    params: {
      managementGroupId: subscriptionPlacement.managementGroupId
      subscriptionIds: subscriptionPlacement.subscriptionIds
    }
  }
]

// =============== //
//   Outputs   //
// =============== //

@description('Output of number of management groups that have been configured with subscription placements.')
output subscriptionPlacementSummary string = 'Subscription placements have been configured for ${length(parSubscriptionPlacement)} management groups.'

// =============== //
//   Definitions   //
// =============== //

@export()
@description('The type for a subscription placement.')
type subscriptionPlacementType = {
  @description('Required. The ID of the management group.')
  managementGroupId: string

  @description('Required. The list of subscription IDs to be placed underneath the management group.')
  subscriptionIds: string[]

  @description('Optional. Provides ability to disable the subscription placement for a specific management group.')
  disableSubscriptionPlacement: bool?
}
