# Health Model - Discovery Rule `[Microsoft.CloudHealth/healthmodels/discoveryrules]`

Deploys a discovery rule for an Azure Monitor health model.

## Navigation

- [Resource Types](#Resource-Types)
- [Parameters](#Parameters)
- [Outputs](#Outputs)

## Resource Types

| Resource Type | API Version | References |
| :-- | :-- | :-- |
| `Microsoft.CloudHealth/healthmodels/discoveryrules` | 2026-11-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.cloudhealth_healthmodels_discoveryrules.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.CloudHealth/2026-11-01/healthmodels/discoveryrules)</li></ul> |

## Parameters

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`authenticationSettingName`](#parameter-authenticationsettingname) | string | Sets the authentication setting name used for discovery. |
| [`name`](#parameter-name) | string | Sets a unique discovery rule name. |
| [`specification`](#parameter-specification) | object | Sets an Azure Resource Graph query or Application Insights topology specification. |

**Conditional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`healthModelName`](#parameter-healthmodelname) | string | Sets the parent health model name. Needed when the template runs alone. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`addRecommendedSignals`](#parameter-addrecommendedsignals) | string | Controls recommended signal creation. |
| [`addResourceHealthSignal`](#parameter-addresourcehealthsignal) | string | Controls Azure Resource Health signal creation. |
| [`discoverRelationships`](#parameter-discoverrelationships) | string | Controls relationship discovery. |
| [`displayName`](#parameter-displayname) | string | Sets the display name. |

### Parameter: `authenticationSettingName`

Sets the authentication setting name used for discovery.

- Required: Yes
- Type: string

### Parameter: `name`

Sets a unique discovery rule name.

- Required: Yes
- Type: string

### Parameter: `specification`

Sets an Azure Resource Graph query or Application Insights topology specification.

- Required: Yes
- Type: object

### Parameter: `healthModelName`

Sets the parent health model name. Needed when the template runs alone.

- Required: Yes
- Type: string

### Parameter: `addRecommendedSignals`

Controls recommended signal creation.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Disabled'
    'Enabled'
  ]
  ```

### Parameter: `addResourceHealthSignal`

Controls Azure Resource Health signal creation.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Disabled'
    'Enabled'
  ]
  ```

### Parameter: `discoverRelationships`

Controls relationship discovery.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Disabled'
    'Enabled'
  ]
  ```

### Parameter: `displayName`

Sets the display name.

- Required: No
- Type: string

## Outputs

| Output | Type | Description |
| :-- | :-- | :-- |
| `entityName` | string | The provider-assigned entity name. The service can set it after deployment. The value is empty until then. |
| `name` | string | The name of the discovery rule. |
| `resourceGroupName` | string | The resource group name of the discovery rule. |
| `resourceId` | string | The resource ID of the discovery rule. |
