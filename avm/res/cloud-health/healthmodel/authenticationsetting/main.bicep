metadata name = 'Health Model - Authentication Setting'
metadata description = 'Deploys an authentication setting for an Azure Monitor health model.'

@description('Conditional. Sets the parent health model name. Needed when the template runs alone.')
param healthModelName string

@description('Required. Sets a unique authentication setting name.')
@minLength(3)
@maxLength(260)
param name string

@description('Optional. Sets the display name.')
param displayName string?

@description('Required. Sets "SystemAssigned" or a user-assigned managed identity resource ID.')
@minLength(1)
@maxLength(500)
param managedIdentityName string

// ============== //
// Resources      //
// ============== //

resource healthModel 'Microsoft.CloudHealth/healthmodels@2026-11-01' existing = {
  name: healthModelName
}

// The provider only supports one authenticationKind ('ManagedIdentity') today. It is hardcoded here rather than
// exposed as a caller-facing discriminator, because Bicep requires the discriminator literal on every write
// (verified: omitting it triggers BCP035 "missing required properties: authenticationKind") even though only a
// single variant exists.
resource authenticationSetting 'Microsoft.CloudHealth/healthmodels/authenticationsettings@2026-11-01' = {
  parent: healthModel
  name: name
  properties: {
    authenticationKind: 'ManagedIdentity'
    managedIdentityName: managedIdentityName
    displayName: displayName
  }
}

// ============ //
// Outputs      //
// ============ //

@description('The resource ID of the authentication setting.')
output resourceId string = authenticationSetting.id

@description('The name of the authentication setting.')
output name string = authenticationSetting.name

@description('The resource group name of the authentication setting.')
output resourceGroupName string = resourceGroup().name
