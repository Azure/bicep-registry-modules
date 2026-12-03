metadata name = 'Health Model - Entity'
metadata description = 'Deploys an entity in an Azure Monitor health model.'

@description('Conditional. Sets the parent health model name. Needed when the template runs alone.')
param healthModelName string

@description('Required. Sets a unique entity name.')
@minLength(3)
@maxLength(260)
param name string

@description('Optional. Sets the display name.')
param displayName string?

@description('Optional. Sets the health objective from 0 to 100 percent. The OpenAPI float32 field has type int in Bicep. Decimal values are not available.')
@minValue(0)
@maxValue(100)
param healthObjective int?

@description('Optional. Sets the entity impact.')
param impact ('Limited' | 'Standard' | 'Suppressed')?

@description('Optional. Sets the entity icon.')
param icon resourceInput<'Microsoft.CloudHealth/healthmodels/entities@2026-11-01'>.properties.icon?

@description('Optional. Sets the entity position. OpenAPI float coordinates have type int in Bicep. Decimal values are not available.')
param canvasPosition resourceInput<'Microsoft.CloudHealth/healthmodels/entities@2026-11-01'>.properties.canvasPosition?

@description('Optional. Sets the entity signal groups. The stable schema supports BestOf aggregation.')
param signalGroups resourceInput<'Microsoft.CloudHealth/healthmodels/entities@2026-11-01'>.properties.signalGroups?

@description('Optional. Sets the entity signal aggregation groups. OpenAPI number thresholds have type int in Bicep. Decimal values are not available.')
param signalAggregationGroups resourceInput<'Microsoft.CloudHealth/healthmodels/entities@2026-11-01'>.properties.signalAggregationGroups?

@description('Optional. Sets alerts for degraded and unhealthy states.')
param alerts resourceInput<'Microsoft.CloudHealth/healthmodels/entities@2026-11-01'>.properties.alerts?

@description('Optional. Sets the entity tags.')
param tags resourceInput<'Microsoft.CloudHealth/healthmodels/entities@2026-11-01'>.properties.tags?

// ============== //
// Resources      //
// ============== //

resource healthModel 'Microsoft.CloudHealth/healthmodels@2026-11-01' existing = {
  name: healthModelName
}

// discoveredBy/healthState/provisioningState are provider read-only fields and are intentionally never set here.
// Discovery-owned entities must not be predeclared; this module only authors caller-owned entities (e.g. domain/parent roots).
resource entity 'Microsoft.CloudHealth/healthmodels/entities@2026-11-01' = {
  parent: healthModel
  name: name
  properties: {
    displayName: displayName
    healthObjective: healthObjective
    impact: impact
    icon: icon
    canvasPosition: canvasPosition
    signalGroups: signalGroups
    signalAggregationGroups: signalAggregationGroups
    alerts: alerts
    tags: tags
  }
}

// ============ //
// Outputs      //
// ============ //

@description('The resource ID of the entity.')
output resourceId string = entity.id

@description('The name of the entity.')
output name string = entity.name

@description('The resource group name of the entity.')
output resourceGroupName string = resourceGroup().name
