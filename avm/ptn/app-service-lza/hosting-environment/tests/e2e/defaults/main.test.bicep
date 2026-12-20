metadata name = 'Using only defaults'
metadata description = 'This instance deploys the default App Service plan, web app, and Front Door ingress with a test Log Analytics workspace.'

targetScope = 'subscription'

@description('Optional. The resource group to use for the test deployment.')
@maxLength(90)
param resourceGroupName string = 'dep-${namePrefix}-ptn.appsvclza-${serviceShort}-rg'

@description('Optional. A short identifier for the deployment scenario.')
param serviceShort string = 'apamin'

@description('Optional. Test name prefix.')
param namePrefix string = '#_namePrefix_#'

#disable-next-line no-hardcoded-location
var enforcedLocation = 'australiaeast'

resource resourceGroup 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: resourceGroupName
  location: enforcedLocation
}

module dependencies '../front-door/dependencies.bicep' = {
  scope: resourceGroup
  name: '${uniqueString(deployment().name, enforcedLocation)}-dependencies'
  params: {
    logAnalyticsWorkspaceName: 'dep-${namePrefix}-law-${serviceShort}'
    location: enforcedLocation
  }
}

module testDeployment '../../../main.bicep' = {
  name: '${uniqueString(deployment().name, enforcedLocation)}-test-${serviceShort}'
  params: {
    logAnalyticsWorkspaceResourceId: dependencies.outputs.logAnalyticsWorkspaceResourceId
    location: enforcedLocation
    spokeNetworkConfig: {
      resourceGroupName: resourceGroupName
    }
  }
}

output testDeploymentOutputs object = testDeployment.outputs
