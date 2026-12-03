metadata name = 'Health Model - Discovery Rule'
metadata description = 'Deploys a discovery rule for an Azure Monitor health model.'

@description('Conditional. Sets the parent health model name. Needed when the template runs alone.')
param healthModelName string

@description('Required. Sets a unique discovery rule name.')
@minLength(3)
@maxLength(260)
param name string

@description('Optional. Sets the display name.')
param displayName string?

@description('Required. Sets the authentication setting name used for discovery.')
@minLength(3)
@maxLength(260)
param authenticationSettingName string

@description('Required. Sets an Azure Resource Graph query or Application Insights topology specification.')
param specification resourceInput<'Microsoft.CloudHealth/healthmodels/discoveryrules@2026-11-01'>.properties.specification

@description('Optional. Controls recommended signal creation.')
param addRecommendedSignals ('Disabled' | 'Enabled')?

@description('Optional. Controls Azure Resource Health signal creation.')
param addResourceHealthSignal ('Disabled' | 'Enabled')?

@description('Optional. Controls relationship discovery.')
param discoverRelationships ('Disabled' | 'Enabled')?

// ============== //
// Resources      //
// ============== //

resource healthModel 'Microsoft.CloudHealth/healthmodels@2026-11-01' existing = {
  name: healthModelName
}

resource discoveryRule 'Microsoft.CloudHealth/healthmodels/discoveryrules@2026-11-01' = {
  parent: healthModel
  name: name
  properties: {
    displayName: displayName
    authenticationSetting: authenticationSettingName
    addRecommendedSignals: addRecommendedSignals ?? 'Enabled'
    addResourceHealthSignal: addResourceHealthSignal
    discoverRelationships: discoverRelationships ?? 'Disabled'
    specification: specification
  }
}

// ============ //
// Outputs      //
// ============ //

@description('The resource ID of the discovery rule.')
output resourceId string = discoveryRule.id

@description('The name of the discovery rule.')
output name string = discoveryRule.name

@description('The resource group name of the discovery rule.')
output resourceGroupName string = resourceGroup().name

@description('The provider-assigned entity name. The service can set it after deployment. The value is empty until then.')
output entityName string = discoveryRule.properties.?entityName ?? ''
