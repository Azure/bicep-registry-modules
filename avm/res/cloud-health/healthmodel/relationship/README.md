# Health Model - Relationship `[Microsoft.CloudHealth/healthmodels/relationships]`

Deploys a relationship in an Azure Monitor health model.

## Navigation

- [Resource Types](#Resource-Types)
- [Parameters](#Parameters)
- [Outputs](#Outputs)

## Resource Types

| Resource Type | API Version | References |
| :-- | :-- | :-- |
| `Microsoft.CloudHealth/healthmodels/relationships` | 2026-11-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.cloudhealth_healthmodels_relationships.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.CloudHealth/2026-11-01/healthmodels/relationships)</li></ul> |

## Parameters

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`childEntityName`](#parameter-childentityname) | string | Sets the child entity name that the root module resolves. |
| [`name`](#parameter-name) | string | Sets a unique relationship name. |
| [`parentEntityName`](#parameter-parententityname) | string | Sets the parent entity name. |

**Conditional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`healthModelName`](#parameter-healthmodelname) | string | Sets the parent health model name. Needed when the template runs alone. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`displayName`](#parameter-displayname) | string | Sets the display name. |
| [`tags`](#parameter-tags) | object | Sets the relationship tags. |

### Parameter: `childEntityName`

Sets the child entity name that the root module resolves.

- Required: Yes
- Type: string

### Parameter: `name`

Sets a unique relationship name.

- Required: Yes
- Type: string

### Parameter: `parentEntityName`

Sets the parent entity name.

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

### Parameter: `tags`

Sets the relationship tags.

- Required: No
- Type: object

## Outputs

| Output | Type | Description |
| :-- | :-- | :-- |
| `name` | string | The name of the relationship. |
| `resourceGroupName` | string | The resource group name of the relationship. |
| `resourceId` | string | The resource ID of the relationship. |
