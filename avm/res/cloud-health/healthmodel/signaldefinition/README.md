# Health Model - Signal Definition `[Microsoft.CloudHealth/healthmodels/signaldefinitions]`

Deploys a signal definition in an Azure Monitor health model.

## Navigation

- [Resource Types](#Resource-Types)
- [Parameters](#Parameters)
- [Outputs](#Outputs)

## Resource Types

| Resource Type | API Version | References |
| :-- | :-- | :-- |
| `Microsoft.CloudHealth/healthmodels/signaldefinitions` | 2026-11-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.cloudhealth_healthmodels_signaldefinitions.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.CloudHealth/2026-11-01/healthmodels/signaldefinitions)</li></ul> |

## Parameters

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`name`](#parameter-name) | string | Sets a unique signal definition name. |
| [`properties`](#parameter-properties) | object | Sets the signal definition. OpenAPI number thresholds have type int in Bicep. Decimal values are not available. |

**Conditional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`healthModelName`](#parameter-healthmodelname) | string | Sets the parent health model name. Needed when the template runs alone. |

### Parameter: `name`

Sets a unique signal definition name.

- Required: Yes
- Type: string

### Parameter: `properties`

Sets the signal definition. OpenAPI number thresholds have type int in Bicep. Decimal values are not available.

- Required: Yes
- Type: object

### Parameter: `healthModelName`

Sets the parent health model name. Needed when the template runs alone.

- Required: Yes
- Type: string

## Outputs

| Output | Type | Description |
| :-- | :-- | :-- |
| `name` | string | The name of the signal definition. |
| `resourceGroupName` | string | The resource group name of the signal definition. |
| `resourceId` | string | The resource ID of the signal definition. |
