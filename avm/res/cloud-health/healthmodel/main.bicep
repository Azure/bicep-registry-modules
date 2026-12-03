metadata name = 'Health Model'
metadata description = 'Deploys an Azure Monitor health model.'

@description('Required. Sets the health model name.')
@minLength(3)
@maxLength(44)
param name string

@description('Optional. Sets the location for all resources.')
param location string = resourceGroup().location

@description('Optional. Sets the resource tags for the health model.')
param tags resourceInput<'Microsoft.CloudHealth/healthmodels@2026-11-01'>.tags?

import { managedIdentityAllType } from 'br/public:avm/utl/types/avm-common-types:0.7.0'
@description('Optional. Sets the managed identity for the health model.')
param managedIdentities managedIdentityAllType?

import { lockType } from 'br/public:avm/utl/types/avm-common-types:0.7.0'
@description('Optional. Sets the resource lock.')
param lock lockType?

import { roleAssignmentType } from 'br/public:avm/utl/types/avm-common-types:0.7.0'
@description('Optional. Sets role assignments on the health model.')
param roleAssignments roleAssignmentType[]?

import { diagnosticSettingLogsOnlyType } from 'br/public:avm/utl/types/avm-common-types:0.7.0'
@description('Optional. Sets log-only diagnostic settings. The resource does not support metrics.')
param diagnosticSettings diagnosticSettingLogsOnlyType[]?

@description('Optional. Enable/Disable usage telemetry for module.')
param enableTelemetry bool = true

@description('Optional. Sets the authentication settings used by discovery rules.')
param authenticationSettings authenticationSettingType[]?

@description('Optional. Sets discovery rules that use queries or Application Insights topology.')
param discoveryRules discoveryRuleType[]?

@description('Optional. Sets caller-owned entities. Discovery rules own their generated entities.')
param entities entityType[]?

@description('Optional. Sets relationships between entities.')
param relationships relationshipType[]?

@description('Optional. Sets reusable signal definitions.')
param signalDefinitions signalDefinitionType[]?

var nameCharacters = 'abcdefghijklmnopqrstuvwxyz0123456789'
var invalidNameCharacters = filter(
  range(0, length(name)),
  index => !contains('${nameCharacters}-', toLower(substring(name, index, 1)))
)
var validatedName = contains('abcdefghijklmnopqrstuvwxyz', take(toLower(name), 1)) && contains(
    nameCharacters,
    toLower(last(name))
  ) && empty(invalidNameCharacters)
  ? name
  : fail('name must start with a letter, end with a letter or digit, and contain only letters, digits, or hyphens.')

var formattedUserAssignedIdentities = reduce(
  map((managedIdentities.?userAssignedResourceIds ?? []), (id) => { '${id}': {} }),
  {},
  (cur, next) => union(cur, next)
) // Converts the flat array to an object like { '${id1}': {}, '${id2}': {} }

var identity = !empty(managedIdentities)
  ? {
      type: (managedIdentities.?systemAssigned ?? false)
        ? (!empty(managedIdentities.?userAssignedResourceIds ?? {}) ? 'SystemAssigned,UserAssigned' : 'SystemAssigned')
        : (!empty(managedIdentities.?userAssignedResourceIds ?? {}) ? 'UserAssigned' : 'None')
      userAssignedIdentities: !empty(formattedUserAssignedIdentities) ? formattedUserAssignedIdentities : null
    }
  : null

var builtInRoleNames = {
  Owner: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '8e3af657-a8ff-443c-a75c-2fe8c4bcb635')
  Contributor: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'b24988ac-6180-42a0-ab88-20f7382dd24c')
  Reader: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'acdd72a7-3385-48ef-bd42-f606fba81ae7')
  'Monitoring Reader': subscriptionResourceId(
    'Microsoft.Authorization/roleDefinitions',
    '43d0d8ad-25c7-4714-9337-8ba259a9fe05'
  )
  'Monitoring Contributor': subscriptionResourceId(
    'Microsoft.Authorization/roleDefinitions',
    '749f88d5-cbae-40b8-bcfc-e573ddc772fa'
  )
  'Role Based Access Control Administrator': subscriptionResourceId(
    'Microsoft.Authorization/roleDefinitions',
    'f58310d9-a9f6-439a-9e8d-f62e7b41a168'
  )
  'User Access Administrator': subscriptionResourceId(
    'Microsoft.Authorization/roleDefinitions',
    '18d7d88d-d35e-4fb5-a5c3-7773c20a72d9'
  )
}

func isRoleDefinitionGuid(value string) bool =>
  length(value) == 36
    ? (substring(value, 8, 1) == '-' && substring(value, 13, 1) == '-' && substring(value, 18, 1) == '-' && substring(
        value,
        23,
        1
      ) == '-' && length(replace(value, '-', '')) == 32 && empty(filter(
        range(0, length(replace(value, '-', ''))),
        index => !contains('0123456789abcdef', toLower(substring(replace(value, '-', ''), index, 1)))
      )))
    : false

var formattedRoleAssignments = [
  for (roleAssignment, index) in (roleAssignments ?? []): union(roleAssignment, {
    roleDefinitionId: builtInRoleNames[?roleAssignment.roleDefinitionIdOrName] ?? (contains(
        roleAssignment.roleDefinitionIdOrName,
        '/providers/Microsoft.Authorization/roleDefinitions/'
      )
      ? roleAssignment.roleDefinitionIdOrName
      : (isRoleDefinitionGuid(roleAssignment.roleDefinitionIdOrName)
          ? subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roleAssignment.roleDefinitionIdOrName)
          : fail('roleAssignments[${index}]: "${roleAssignment.roleDefinitionIdOrName}" must be a built-in role name, a GUID, or a role definition resource ID.')))
  })
]

// Plain static array of discovery rule names (no resource/module references) - safe to build with map().
// NOTE: a rule-name -> entityName lookup map CANNOT be built as a `variables` for-loop or via map()/reduce()
// indexing the discoveryRule module-loop's runtime outputs: doing so fails BCP182 ("requires values that can
// be calculated at the start of the deployment") inside a `variables` for-comprehension, and BCP247 ("lambda
// variables inside resource or module array access ... not currently supported") inside map()/reduce(). The
// lookup is instead resolved per-relationship below, directly inside the relationship module loop, via
// indexOf() against this static name list subscripting the discoveryRule module array - verified to compile
// cleanly through real separate child module files.
var discoveryRuleNamesList = map((discoveryRules ?? []), (rule) => rule.name)
var telemetryIdPrefix = loadJsonContent('metadata.json', 'telemetryIdPrefix')

// ============== //
// Resources      //
// ============== //

#disable-next-line no-deployments-resources
resource avmTelemetry 'Microsoft.Resources/deployments@2025-04-01' = if (enableTelemetry) {
  name: '${telemetryIdPrefix}.${replace('-..--..-', '.', '-')}.${substring(uniqueString(deployment().name, location), 0, 4)}'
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

// HealthModelProperties has no writable fields (only the read-only provisioningState); "properties: {}" is
// therefore always correct and no properties param is exposed.
resource healthModel 'Microsoft.CloudHealth/healthmodels@2026-11-01' = {
  name: validatedName
  location: location
  tags: tags
  identity: identity
  properties: {}
}

var childDeploymentNamePrefix = uniqueString(healthModel.id, location)

resource healthModel_lock 'Microsoft.Authorization/locks@2020-05-01' = if (!empty(lock ?? {}) && lock.?kind != 'None') {
  name: lock.?name ?? 'lock-${name}'
  properties: {
    level: lock.?kind ?? ''
    notes: lock.?notes ?? (lock.?kind == 'CanNotDelete'
      ? 'Cannot delete resource or child resources.'
      : 'Cannot delete or modify the resource or child resources.')
  }
  scope: healthModel
  dependsOn: [
    healthModel_authenticationSetting
    healthModel_discoveryRule
    healthModel_entity
    healthModel_relationship
    healthModel_signalDefinition
  ]
}

resource healthModel_roleAssignments 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
  for (roleAssignment, index) in (formattedRoleAssignments ?? []): {
    name: roleAssignment.?name ?? guid(healthModel.id, roleAssignment.principalId, roleAssignment.roleDefinitionId)
    properties: {
      roleDefinitionId: roleAssignment.roleDefinitionId
      principalId: roleAssignment.principalId
      description: roleAssignment.?description
      principalType: roleAssignment.?principalType
      condition: roleAssignment.?condition
      conditionVersion: !empty(roleAssignment.?condition) ? (roleAssignment.?conditionVersion ?? '2.0') : null
      delegatedManagedIdentityResourceId: roleAssignment.?delegatedManagedIdentityResourceId
    }
    scope: healthModel
  }
]

resource healthModel_diagnosticSettings 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
  for (diagnosticSetting, index) in (diagnosticSettings ?? []): {
    name: diagnosticSetting.?name ?? (index == 0 ? '${name}-diagnosticSettings' : '${name}-diagnosticSettings-${index}')
    properties: {
      storageAccountId: diagnosticSetting.?storageAccountResourceId
      workspaceId: diagnosticSetting.?workspaceResourceId
      eventHubAuthorizationRuleId: diagnosticSetting.?eventHubAuthorizationRuleResourceId
      eventHubName: diagnosticSetting.?eventHubName
      logs: [
        for group in (diagnosticSetting.?logCategoriesAndGroups ?? [{ categoryGroup: 'allLogs' }]): {
          categoryGroup: group.?categoryGroup
          category: group.?category
          enabled: group.?enabled ?? true
        }
      ]
      marketplacePartnerId: diagnosticSetting.?marketplacePartnerResourceId
      logAnalyticsDestinationType: diagnosticSetting.?logAnalyticsDestinationType
    }
    scope: healthModel
  }
]

module healthModel_authenticationSetting 'authenticationsetting/main.bicep' = [
  for (authenticationSetting, index) in (authenticationSettings ?? []): {
    name: '${childDeploymentNamePrefix}-HealthModel-AuthSetting-${index}'
    params: {
      healthModelName: healthModel.name
      name: authenticationSetting.name
      displayName: authenticationSetting.?displayName
      managedIdentityName: authenticationSetting.managedIdentityName
    }
  }
]

module healthModel_discoveryRule 'discoveryrule/main.bicep' = [
  for (discoveryRule, index) in (discoveryRules ?? []): {
    name: '${childDeploymentNamePrefix}-HealthModel-DiscoveryRule-${index}'
    params: {
      healthModelName: healthModel.name
      name: discoveryRule.name
      displayName: discoveryRule.?displayName
      authenticationSettingName: discoveryRule.authenticationSettingName
      specification: discoveryRule.specification
      addRecommendedSignals: discoveryRule.?addRecommendedSignals
      addResourceHealthSignal: discoveryRule.?addResourceHealthSignal
      discoverRelationships: discoveryRule.?discoverRelationships
    }
    dependsOn: [
      healthModel_authenticationSetting
    ]
  }
]

module healthModel_entity 'entity/main.bicep' = [
  for (entity, index) in (entities ?? []): {
    name: '${childDeploymentNamePrefix}-HealthModel-Entity-${index}'
    params: {
      healthModelName: healthModel.name
      name: entity.name
      displayName: entity.?displayName
      healthObjective: entity.?healthObjective
      impact: entity.?impact
      icon: entity.?icon
      canvasPosition: entity.?canvasPosition
      signalGroups: entity.?signalGroups
      signalAggregationGroups: entity.?signalAggregationGroups
      alerts: entity.?alerts
      tags: entity.?tags
    }
    dependsOn: [
      healthModel_authenticationSetting
      healthModel_signalDefinition
    ]
  }
]

module healthModel_relationship 'relationship/main.bicep' = [
  for (relationship, index) in (relationships ?? []): {
    name: '${childDeploymentNamePrefix}-HealthModel-Relationship-${index}'
    params: {
      healthModelName: healthModel.name
      name: relationship.name
      displayName: relationship.?displayName
      parentEntityName: relationship.parentEntityName
      // The tagged union enforces the selector shape at compile time.
      // The runtime guard rejects unknown rules and empty provider entity names.
      childEntityName: relationship.childType == 'Entity'
        ? relationship.childEntityName
        : (contains(discoveryRuleNamesList, relationship.childDiscoveryRuleName)
            ? (!empty(healthModel_discoveryRule[indexOf(discoveryRuleNamesList, relationship.childDiscoveryRuleName)].outputs.entityName)
                ? healthModel_discoveryRule[indexOf(discoveryRuleNamesList, relationship.childDiscoveryRuleName)].outputs.entityName
                : fail('relationships[${index}] \'${relationship.name}\': discovery rule \'${relationship.childDiscoveryRuleName}\' returned an empty entityName.'))
            : fail('relationships[${index}] \'${relationship.name}\': childDiscoveryRuleName \'${relationship.childDiscoveryRuleName}\' does not match any discoveryRules[].name.'))
      tags: relationship.?tags
    }
    dependsOn: [
      healthModel_entity
      healthModel_discoveryRule
    ]
  }
]

module healthModel_signalDefinition 'signaldefinition/main.bicep' = [
  for (signalDefinition, index) in (signalDefinitions ?? []): {
    name: '${childDeploymentNamePrefix}-HealthModel-SignalDefinition-${index}'
    params: {
      healthModelName: healthModel.name
      name: signalDefinition.name
      properties: signalDefinition.properties
    }
  }
]

// ============ //
// Outputs      //
// ============ //

@description('The resource ID of the Health Model.')
output resourceId string = healthModel.id

@description('The name of the Health Model.')
output name string = healthModel.name

@description('The deployment location of the health model.')
output location string = healthModel.location

@description('The resource group name of the health model.')
output resourceGroupName string = resourceGroup().name

@description('The principal ID of the system assigned identity.')
output systemAssignedMIPrincipalId string? = healthModel.?identity.?principalId

// ================ //
// Definitions      //
// ================ //

@export()
@description('Defines an authentication setting for a health model.')
type authenticationSettingType = {
  @description('Required. Sets a unique authentication setting name.')
  name: string

  @description('Optional. Sets the display name.')
  displayName: string?

  @description('Required. Sets "SystemAssigned" or a user-assigned managed identity resource ID.')
  managedIdentityName: string
}

@export()
@description('Defines a discovery rule for a health model.')
type discoveryRuleType = {
  @description('Required. Sets a unique discovery rule name.')
  name: string

  @description('Optional. Sets the display name.')
  displayName: string?

  @description('Required. Sets the authentication setting name used for discovery.')
  authenticationSettingName: string

  @description('Required. Sets an Azure Resource Graph query or Application Insights topology specification.')
  specification: resourceInput<'Microsoft.CloudHealth/healthmodels/discoveryrules@2026-11-01'>.properties.specification

  @description('Optional. Controls recommended signal creation.')
  addRecommendedSignals: ('Disabled' | 'Enabled')?

  @description('Optional. Controls Azure Resource Health signal creation.')
  addResourceHealthSignal: ('Disabled' | 'Enabled')?

  @description('Optional. Controls relationship discovery.')
  discoverRelationships: ('Disabled' | 'Enabled')?
}

@export()
@description('Defines a caller-owned entity for a health model.')
type entityType = {
  @description('Required. Sets a unique entity name.')
  name: string

  @description('Optional. Sets the display name.')
  displayName: string?

  @description('Optional. Sets the health objective from 0 to 100 percent. The OpenAPI float32 field has type int in Bicep. Decimal values are not available.')
  healthObjective: int?

  @description('Optional. Sets the entity impact.')
  impact: ('Limited' | 'Standard' | 'Suppressed')?

  @description('Optional. Sets the entity icon.')
  icon: resourceInput<'Microsoft.CloudHealth/healthmodels/entities@2026-11-01'>.properties.icon?

  @description('Optional. Sets the entity position. OpenAPI float coordinates have type int in Bicep. Decimal values are not available.')
  canvasPosition: resourceInput<'Microsoft.CloudHealth/healthmodels/entities@2026-11-01'>.properties.canvasPosition?

  @description('Optional. Sets the entity signal groups. The stable schema supports BestOf aggregation.')
  signalGroups: resourceInput<'Microsoft.CloudHealth/healthmodels/entities@2026-11-01'>.properties.signalGroups?

  @description('Optional. Sets the entity signal aggregation groups. OpenAPI number thresholds have type int in Bicep. Decimal values are not available.')
  signalAggregationGroups: resourceInput<'Microsoft.CloudHealth/healthmodels/entities@2026-11-01'>.properties.signalAggregationGroups?

  @description('Optional. Sets alerts for degraded and unhealthy states.')
  alerts: resourceInput<'Microsoft.CloudHealth/healthmodels/entities@2026-11-01'>.properties.alerts?

  @description('Optional. Sets the entity tags.')
  tags: resourceInput<'Microsoft.CloudHealth/healthmodels/entities@2026-11-01'>.properties.tags?
}

@discriminator('childType')
@export()
@description('Defines a relationship with one selected child route.')
type relationshipType = directRelationshipType | discoveryRelationshipType

@sealed()
@export()
@description('Defines a relationship to a caller-owned entity.')
type directRelationshipType = {
  @description('Required. Sets a unique relationship name.')
  name: string

  @description('Optional. Sets the display name.')
  displayName: string?

  @description('Required. Sets the parent entity name.')
  parentEntityName: string

  @description('Optional. Sets the relationship tags.')
  tags: resourceInput<'Microsoft.CloudHealth/healthmodels/relationships@2026-11-01'>.properties.tags?

  @description('Required. Selects the caller-owned entity route.')
  childType: 'Entity'

  @description('Required. Sets the caller-owned child entity name.')
  childEntityName: string
}

@sealed()
@export()
@description('Defines a relationship to a discovery rule entity.')
type discoveryRelationshipType = {
  @description('Required. Sets a unique relationship name.')
  name: string

  @description('Optional. Sets the display name.')
  displayName: string?

  @description('Required. Sets the parent entity name.')
  parentEntityName: string

  @description('Optional. Sets the relationship tags.')
  tags: resourceInput<'Microsoft.CloudHealth/healthmodels/relationships@2026-11-01'>.properties.tags?

  @description('Required. Selects the discovery rule route.')
  childType: 'DiscoveryRule'

  @description('Required. Sets the discovery rule name.')
  childDiscoveryRuleName: string
}

@export()
@description('Defines a signal definition for a health model.')
type signalDefinitionType = {
  @description('Required. Sets a unique signal definition name.')
  name: string

  @description('Required. Sets the signal definition. OpenAPI number thresholds have type int in Bicep. Decimal values are not available.')
  properties: resourceInput<'Microsoft.CloudHealth/healthmodels/signaldefinitions@2026-11-01'>.properties
}
