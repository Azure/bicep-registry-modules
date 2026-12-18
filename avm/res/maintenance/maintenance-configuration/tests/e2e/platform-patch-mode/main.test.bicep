targetScope = 'subscription'

metadata name = 'Using Platform in-guest patch mode'
metadata description = 'This instance deploys the module with the in-guest patch mode set to \'Platform\' (e.g., for hotpatching), which does not support patch configuration.'

// ========== //
// Parameters //
// ========== //

@description('Optional. The name of the resource group to deploy for testing purposes.')
@maxLength(90)
param resourceGroupName string = 'dep-${namePrefix}-maintenance.maintenanceconfigurations-${serviceShort}-rg'

@description('Optional. The location to deploy resources to.')
param resourceLocation string = deployment().location

@description('Optional. A short identifier for the kind of deployment. Should be kept short to not run into resource-name length-constraints.')
param serviceShort string = 'mmcplt'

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
      location: resourceLocation
      maintenanceScope: 'InGuestPatch'
      extensionProperties: {
        InGuestPatchMode: 'Platform'
      }
      maintenanceWindow: {
        duration: '04:00'
        expirationDateTime: '9999-12-31 23:59:59'
        recurEvery: 'Day'
        startDateTime: '2022-12-31 21:00'
        timeZone: 'W. Europe Standard Time'
      }
    }
  }
]
