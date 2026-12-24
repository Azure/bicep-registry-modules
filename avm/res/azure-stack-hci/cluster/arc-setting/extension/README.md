# Azure Stack HCI Cluster Arc Setting Extension `[Microsoft.AzureStackHCI/clusters/arcSettings/extensions]`

This module deploys an Arc extension on a deployed Azure Stack HCI cluster. The extension is installed on every node of the cluster.

You can reference the module as follows:
```bicep
module cluster 'br/public:avm/res/azure-stack-hci/cluster/arc-setting/extension:<version>' = {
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
| `Microsoft.AzureStackHCI/clusters/arcSettings/extensions` | 2026-10-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.azurestackhci_clusters_arcsettings_extensions.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.AzureStackHCI/2026-10-01/clusters/arcSettings/extensions)</li></ul> |

## Parameters

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`name`](#parameter-name) | string | The name of the extension, for example `AzureMonitorWindowsAgent`. |
| [`publisher`](#parameter-publisher) | string | The name of the extension handler publisher, for example `Microsoft.Azure.Monitor`. |
| [`type`](#parameter-type) | string | The type of the extension, for example `AzureMonitorWindowsAgent`. |

**Conditional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`clusterName`](#parameter-clustername) | string | The name of the parent Azure Stack HCI cluster. Required if the template is used in a standalone deployment. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`arcSettingName`](#parameter-arcsettingname) | string | The name of the parent Arc setting. Azure creates the Arc setting `default` for the cluster. |
| [`autoUpgradeMinorVersion`](#parameter-autoupgrademinorversion) | bool | Indicates whether the extension should use a newer minor version if one is available at deployment time. Once deployed, the extension will not upgrade minor versions unless redeployed, even with this property set to true. |
| [`enableAutomaticUpgrade`](#parameter-enableautomaticupgrade) | bool | Indicates whether the extension should be automatically upgraded by the platform if there is a newer version available. |
| [`enableTelemetry`](#parameter-enabletelemetry) | bool | Enable/Disable usage telemetry for module. |
| [`forceUpdateTag`](#parameter-forceupdatetag) | string | How the extension handler should be forced to update even if the extension configuration has not changed. |
| [`protectedSettings`](#parameter-protectedsettings) | secureObject | The JSON formatted protected settings for the extension. |
| [`settings`](#parameter-settings) |  | The JSON formatted public settings for the extension. |
| [`typeHandlerVersion`](#parameter-typehandlerversion) | string | The version of the extension handler. The latest version is used if not specified. |

### Parameter: `name`

The name of the extension, for example `AzureMonitorWindowsAgent`.

- Required: Yes
- Type: string

### Parameter: `publisher`

The name of the extension handler publisher, for example `Microsoft.Azure.Monitor`.

- Required: Yes
- Type: string

### Parameter: `type`

The type of the extension, for example `AzureMonitorWindowsAgent`.

- Required: Yes
- Type: string

### Parameter: `clusterName`

The name of the parent Azure Stack HCI cluster. Required if the template is used in a standalone deployment.

- Required: Yes
- Type: string

### Parameter: `arcSettingName`

The name of the parent Arc setting. Azure creates the Arc setting `default` for the cluster.

- Required: No
- Type: string
- Default: `'default'`

### Parameter: `autoUpgradeMinorVersion`

Indicates whether the extension should use a newer minor version if one is available at deployment time. Once deployed, the extension will not upgrade minor versions unless redeployed, even with this property set to true.

- Required: No
- Type: bool

### Parameter: `enableAutomaticUpgrade`

Indicates whether the extension should be automatically upgraded by the platform if there is a newer version available.

- Required: No
- Type: bool

### Parameter: `enableTelemetry`

Enable/Disable usage telemetry for module.

- Required: No
- Type: bool
- Default: `True`

### Parameter: `forceUpdateTag`

How the extension handler should be forced to update even if the extension configuration has not changed.

- Required: No
- Type: string

### Parameter: `protectedSettings`

The JSON formatted protected settings for the extension.

- Required: No
- Type: secureObject

### Parameter: `settings`

The JSON formatted public settings for the extension.

- Required: No
- Type: 

### Parameter: `typeHandlerVersion`

The version of the extension handler. The latest version is used if not specified.

- Required: No
- Type: string

## Outputs

| Output | Type | Description |
| :-- | :-- | :-- |
| `name` | string | The name of the extension. |
| `resourceGroupName` | string | The name of the resource group the extension was deployed into. |
| `resourceId` | string | The resource ID of the extension. |

## Data Collection

The software may collect information about you and your use of the software and send it to Microsoft. Microsoft may use this information to provide services and improve our products and services. You may turn off the telemetry as described in the [repository](https://aka.ms/avm/telemetry). There are also some features in the software that may enable you and Microsoft to collect data from users of your applications. If you use these features, you must comply with applicable law, including providing appropriate notices to users of your applications together with a copy of Microsoft's privacy statement. Our privacy statement is located at <https://go.microsoft.com/fwlink/?LinkID=824704>. You can learn more about data collection and use in the help documentation and our privacy statement. Your use of the software operates as your consent to these practices.
