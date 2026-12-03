# Health Model - Entity `[Microsoft.CloudHealth/healthmodels/entities]`

Deploys an entity in an Azure Monitor health model.

## Navigation

- [Resource Types](#Resource-Types)
- [Parameters](#Parameters)
- [Outputs](#Outputs)

## Resource Types

| Resource Type | API Version | References |
| :-- | :-- | :-- |
| `Microsoft.CloudHealth/healthmodels/entities` | 2026-11-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.cloudhealth_healthmodels_entities.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.CloudHealth/2026-11-01/healthmodels/entities)</li></ul> |

## Parameters

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`name`](#parameter-name) | string | Sets a unique entity name. |

**Conditional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`healthModelName`](#parameter-healthmodelname) | string | Sets the parent health model name. Needed when the template runs alone. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`alerts`](#parameter-alerts) | object | Sets alerts for degraded and unhealthy states. |
| [`canvasPosition`](#parameter-canvasposition) | object | Sets the entity position. OpenAPI float coordinates have type int in Bicep. Decimal values are not available. |
| [`displayName`](#parameter-displayname) | string | Sets the display name. |
| [`healthObjective`](#parameter-healthobjective) | int | Sets the health objective from 0 to 100 percent. The OpenAPI float32 field has type int in Bicep. Decimal values are not available. |
| [`icon`](#parameter-icon) | object | Sets the entity icon. |
| [`impact`](#parameter-impact) | string | Sets the entity impact. |
| [`signalAggregationGroups`](#parameter-signalaggregationgroups) | array | Sets the entity signal aggregation groups. OpenAPI number thresholds have type int in Bicep. Decimal values are not available. |
| [`signalGroups`](#parameter-signalgroups) | object | Sets the entity signal groups. The stable schema supports BestOf aggregation. |
| [`tags`](#parameter-tags) | object | Sets the entity tags. |

### Parameter: `name`

Sets a unique entity name.

- Required: Yes
- Type: string

### Parameter: `healthModelName`

Sets the parent health model name. Needed when the template runs alone.

- Required: Yes
- Type: string

### Parameter: `alerts`

Sets alerts for degraded and unhealthy states.

- Required: No
- Type: object

### Parameter: `canvasPosition`

Sets the entity position. OpenAPI float coordinates have type int in Bicep. Decimal values are not available.

- Required: No
- Type: object

### Parameter: `displayName`

Sets the display name.

- Required: No
- Type: string

### Parameter: `healthObjective`

Sets the health objective from 0 to 100 percent. The OpenAPI float32 field has type int in Bicep. Decimal values are not available.

- Required: No
- Type: int
- MinValue: 0
- MaxValue: 100

### Parameter: `icon`

Sets the entity icon.

- Required: No
- Type: object

### Parameter: `impact`

Sets the entity impact.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Limited'
    'Standard'
    'Suppressed'
  ]
  ```

### Parameter: `signalAggregationGroups`

Sets the entity signal aggregation groups. OpenAPI number thresholds have type int in Bicep. Decimal values are not available.

- Required: No
- Type: array

### Parameter: `signalGroups`

Sets the entity signal groups. The stable schema supports BestOf aggregation.

- Required: No
- Type: object

### Parameter: `tags`

Sets the entity tags.

- Required: No
- Type: object

## Outputs

| Output | Type | Description |
| :-- | :-- | :-- |
| `name` | string | The name of the entity. |
| `resourceGroupName` | string | The resource group name of the entity. |
| `resourceId` | string | The resource ID of the entity. |
