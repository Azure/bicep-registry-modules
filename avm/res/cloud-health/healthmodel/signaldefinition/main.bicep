metadata name = 'Health Model - Signal Definition'
metadata description = 'Deploys a signal definition in an Azure Monitor health model.'

@description('Conditional. Sets the parent health model name. Needed when the template runs alone.')
param healthModelName string

@description('Required. Sets a unique signal definition name.')
@minLength(3)
@maxLength(260)
param name string

@description('Required. Sets the signal definition. OpenAPI number thresholds have type int in Bicep. Decimal values are not available.')
param properties resourceInput<'Microsoft.CloudHealth/healthmodels/signaldefinitions@2026-11-01'>.properties

// ============== //
// Resources      //
// ============== //

resource healthModel 'Microsoft.CloudHealth/healthmodels@2026-11-01' existing = {
  name: healthModelName
}

resource signalDefinition 'Microsoft.CloudHealth/healthmodels/signaldefinitions@2026-11-01' = {
  parent: healthModel
  name: name
  properties: properties
}

// ============ //
// Outputs      //
// ============ //

@description('The resource ID of the signal definition.')
output resourceId string = signalDefinition.id

@description('The name of the signal definition.')
output name string = signalDefinition.name

@description('The resource group name of the signal definition.')
output resourceGroupName string = resourceGroup().name
