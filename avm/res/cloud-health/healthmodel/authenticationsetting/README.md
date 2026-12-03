# Health Model - Authentication Setting `[Microsoft.CloudHealth/healthmodels/authenticationsettings]`

Deploys an authentication setting for an Azure Monitor health model.

## Navigation

- [Resource Types](#Resource-Types)
- [Parameters](#Parameters)
- [Outputs](#Outputs)

## Resource Types

| Resource Type | API Version | References |
| :-- | :-- | :-- |
| `Microsoft.CloudHealth/healthmodels/authenticationsettings` | 2026-11-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.cloudhealth_healthmodels_authenticationsettings.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.CloudHealth/2026-11-01/healthmodels/authenticationsettings)</li></ul> |

## Parameters

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`managedIdentityName`](#parameter-managedidentityname) | string | Sets "SystemAssigned" or a user-assigned managed identity resource ID. |
| [`name`](#parameter-name) | string | Sets a unique authentication setting name. |

**Conditional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`healthModelName`](#parameter-healthmodelname) | string | Sets the parent health model name. Needed when the template runs alone. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`displayName`](#parameter-displayname) | string | Sets the display name. |

### Parameter: `managedIdentityName`

Sets "SystemAssigned" or a user-assigned managed identity resource ID.

- Required: Yes
- Type: string

### Parameter: `name`

Sets a unique authentication setting name.

- Required: Yes
- Type: string

### Parameter: `healthModelName`

Sets the parent health model name. Needed when the template runs alone.

- Required: Yes
- Type: string

### Parameter: `displayName`

Sets the display name.

- Required: No
- Type: string

## Outputs

| Output | Type | Description |
| :-- | :-- | :-- |
| `name` | string | The name of the authentication setting. |
| `resourceGroupName` | string | The resource group name of the authentication setting. |
| `resourceId` | string | The resource ID of the authentication setting. |
