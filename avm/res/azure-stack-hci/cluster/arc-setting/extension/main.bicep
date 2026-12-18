metadata name = 'Azure Stack HCI Cluster Arc Setting Extension'
metadata description = 'This module deploys an Arc extension on a deployed Azure Stack HCI cluster. The extension is installed on every node of the cluster.'

@description('Required. The name of the extension, for example `AzureMonitorWindowsAgent`.')
param name string

@description('Conditional. The name of the parent Azure Stack HCI cluster. Required if the template is used in a standalone deployment.')
param clusterName string

@description('Optional. The name of the parent Arc setting. Azure creates the Arc setting `default` for the cluster.')
param arcSettingName string = 'default'

@description('Required. The name of the extension handler publisher, for example `Microsoft.Azure.Monitor`.')
param publisher string

@description('Required. The type of the extension, for example `AzureMonitorWindowsAgent`.')
param type string

@description('Optional. The version of the extension handler. The latest version is used if not specified.')
param typeHandlerVersion string?

@description('Optional. Indicates whether the extension should use a newer minor version if one is available at deployment time. Once deployed, the extension will not upgrade minor versions unless redeployed, even with this property set to true.')
param autoUpgradeMinorVersion bool?

@description('Optional. Indicates whether the extension should be automatically upgraded by the platform if there is a newer version available.')
param enableAutomaticUpgrade bool?

@description('Optional. How the extension handler should be forced to update even if the extension configuration has not changed.')
param forceUpdateTag string?

@description('Optional. The JSON formatted public settings for the extension.')
param settings resourceInput<'Microsoft.AzureStackHCI/clusters/arcSettings/extensions@2026-10-01'>.properties.extensionParameters.settings?

@description('Optional. The JSON formatted protected settings for the extension.')
@secure()
param protectedSettings object?

@description('Optional. Enable/Disable usage telemetry for module.')
param enableTelemetry bool = true

var telemetryIdPrefix = loadJsonContent('metadata.json', 'telemetryIdPrefix')

#disable-next-line no-deployments-resources
resource avmTelemetry 'Microsoft.Resources/deployments@2025-04-01' = if (enableTelemetry) {
  name: '${telemetryIdPrefix}.${replace('-..--..-', '.', '-')}.${substring(uniqueString(deployment().name), 0, 4)}'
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

resource cluster 'Microsoft.AzureStackHCI/clusters@2026-10-01' existing = {
  name: clusterName

  resource arcSetting 'arcSettings@2026-10-01' existing = {
    name: arcSettingName
  }
}

resource extension 'Microsoft.AzureStackHCI/clusters/arcSettings/extensions@2026-10-01' = {
  name: name
  parent: cluster::arcSetting
  properties: {
    // The resource provider rejects explicit null values ('ResourceCreationValidateFailed'), so unset optional properties are omitted
    extensionParameters: union(
      {
        publisher: publisher
        type: type
      },
      typeHandlerVersion != null ? { typeHandlerVersion: typeHandlerVersion } : {},
      autoUpgradeMinorVersion != null ? { autoUpgradeMinorVersion: autoUpgradeMinorVersion } : {},
      enableAutomaticUpgrade != null ? { enableAutomaticUpgrade: enableAutomaticUpgrade } : {},
      forceUpdateTag != null ? { forceUpdateTag: forceUpdateTag } : {},
      settings != null ? { settings: settings } : {},
      protectedSettings != null ? { protectedSettings: protectedSettings } : {}
    )
  }
}

@description('The name of the extension.')
output name string = extension.name

@description('The resource ID of the extension.')
output resourceId string = extension.id

@description('The name of the resource group the extension was deployed into.')
output resourceGroupName string = resourceGroup().name
