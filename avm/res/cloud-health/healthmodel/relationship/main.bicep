metadata name = 'Health Model - Relationship'
metadata description = 'Deploys a relationship in an Azure Monitor health model.'

@description('Conditional. Sets the parent health model name. Needed when the template runs alone.')
param healthModelName string

@description('Required. Sets a unique relationship name.')
@minLength(3)
@maxLength(260)
param name string

@description('Optional. Sets the display name.')
param displayName string?

@description('Required. Sets the parent entity name.')
@minLength(3)
@maxLength(260)
param parentEntityName string

@description('Required. Sets the child entity name that the root module resolves.')
@minLength(3)
@maxLength(260)
param childEntityName string

@description('Optional. Sets the relationship tags.')
param tags resourceInput<'Microsoft.CloudHealth/healthmodels/relationships@2026-11-01'>.properties.tags?

// ============== //
// Resources      //
// ============== //

resource healthModel 'Microsoft.CloudHealth/healthmodels@2026-11-01' existing = {
  name: healthModelName
}

resource relationship 'Microsoft.CloudHealth/healthmodels/relationships@2026-11-01' = {
  parent: healthModel
  name: name
  properties: {
    displayName: displayName
    parentEntityName: parentEntityName
    childEntityName: childEntityName
    tags: tags
  }
}

// ============ //
// Outputs      //
// ============ //

@description('The resource ID of the relationship.')
output resourceId string = relationship.id

@description('The name of the relationship.')
output name string = relationship.name

@description('The resource group name of the relationship.')
output resourceGroupName string = resourceGroup().name
