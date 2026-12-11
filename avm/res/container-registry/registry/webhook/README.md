# Azure Container Registry (ACR) Webhooks `[Microsoft.ContainerRegistry/registries/webhooks]`

This module deploys an Azure Container Registry (ACR) Webhook.

You can reference the module as follows:
```bicep
module registry 'br/public:avm/res/container-registry/registry/webhook:<version>' = {
  params: { (...) }
}
```
For examples, please refer to the [Usage Examples](#usage-examples) section.

## Navigation

- [Resource Types](#Resource-Types)
- [Parameters](#Parameters)
- [Outputs](#Outputs)
- [Data Collection](#Data-Collection)

## Resource Types

| Resource Type | API Version | References |
| :-- | :-- | :-- |
| `Microsoft.ContainerRegistry/registries/webhooks` | 2025-11-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.containerregistry_registries_webhooks.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.ContainerRegistry/2025-11-01/registries/webhooks)</li></ul> |

## Parameters

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`serviceUri`](#parameter-serviceuri) | securestring | The service URI for the webhook to post notifications. |

**Conditional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`registryName`](#parameter-registryname) | string | The name of the parent registry. Required if the template is used in a standalone deployment. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`action`](#parameter-action) | array | The list of actions that trigger the webhook to post notifications. |
| [`customHeaders`](#parameter-customheaders) | secureObject | Custom headers that will be added to the webhook notifications. |
| [`enableTelemetry`](#parameter-enabletelemetry) | bool | Enable/Disable usage telemetry for module. |
| [`location`](#parameter-location) | string | Location for all resources. |
| [`name`](#parameter-name) | string | The name of the registry webhook. |
| [`scope`](#parameter-scope) | string | The scope of repositories where the event can be triggered. For example, 'foo:*' means events for all tags under repository 'foo'. 'foo:bar' means events for 'foo:bar' only. 'foo' is equivalent to 'foo:latest'. Empty means all events. |
| [`status`](#parameter-status) | string | The status of the webhook at the time the operation was called. |
| [`tags`](#parameter-tags) | object | Tags of the resource. |

### Parameter: `serviceUri`

The service URI for the webhook to post notifications.

- Required: Yes
- Type: securestring

### Parameter: `registryName`

The name of the parent registry. Required if the template is used in a standalone deployment.

- Required: Yes
- Type: string

### Parameter: `action`

The list of actions that trigger the webhook to post notifications.

- Required: No
- Type: array
- Default:
  ```Bicep
  [
    'chart_delete'
    'chart_push'
    'delete'
    'push'
    'quarantine'
  ]
  ```

### Parameter: `customHeaders`

Custom headers that will be added to the webhook notifications.

- Required: No
- Type: secureObject

### Parameter: `enableTelemetry`

Enable/Disable usage telemetry for module.

- Required: No
- Type: bool
- Default: `True`

### Parameter: `location`

Location for all resources.

- Required: No
- Type: string
- Default: `[resourceGroup().location]`

### Parameter: `name`

The name of the registry webhook.

- Required: No
- Type: string
- Default: `[format('{0}webhook', parameters('registryName'))]`

### Parameter: `scope`

The scope of repositories where the event can be triggered. For example, 'foo:*' means events for all tags under repository 'foo'. 'foo:bar' means events for 'foo:bar' only. 'foo' is equivalent to 'foo:latest'. Empty means all events.

- Required: No
- Type: string

### Parameter: `status`

The status of the webhook at the time the operation was called.

- Required: No
- Type: string
- Default: `'enabled'`
- Allowed:
  ```Bicep
  [
    'disabled'
    'enabled'
  ]
  ```

### Parameter: `tags`

Tags of the resource.

- Required: No
- Type: object

## Outputs

| Output | Type | Description |
| :-- | :-- | :-- |
| `actions` | array | The actions of the webhook. |
| `location` | string | The location the resource was deployed into. |
| `name` | string | The name of the webhook. |
| `provistioningState` | string | The provisioning state of the webhook. |
| `resourceGroupName` | string | The name of the Azure container registry. |
| `resourceId` | string | The resource ID of the webhook. |
| `status` | string | The status of the webhook. |

## Data Collection

The software may collect information about you and your use of the software and send it to Microsoft. Microsoft may use this information to provide services and improve our products and services. You may turn off the telemetry as described in the [repository](https://aka.ms/avm/telemetry). There are also some features in the software that may enable you and Microsoft to collect data from users of your applications. If you use these features, you must comply with applicable law, including providing appropriate notices to users of your applications together with a copy of Microsoft's privacy statement. Our privacy statement is located at <https://go.microsoft.com/fwlink/?LinkID=824704>. You can learn more about data collection and use in the help documentation and our privacy statement. Your use of the software operates as your consent to these practices.
