# Custom Images using Azure Image Builder `[VirtualMachineImages/AzureImageBuilder]`

This module provides you with a packaged solution to create custom images using the Azure Image Builder service publishing to an Azure Compute Gallery.

You can reference the module as follows:
```bicep
module azureImageBuilder 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>' = {
  params: { (...) }
}
```
For examples, please refer to the [Usage Examples](#usage-examples) section.

## Navigation

- [Resource Types](#Resource-Types)
- [Usage examples](#Usage-examples)
- [Parameters](#Parameters)
- [Outputs](#Outputs)
- [Cross-referenced modules](#Cross-referenced-modules)
- [Notes](#Notes)
- [Data Collection](#Data-Collection)

## Resource Types

| Resource Type | API Version | References |
| :-- | :-- | :-- |
| `Microsoft.Authorization/locks` | 2020-05-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.authorization_locks.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Authorization/2020-05-01/locks)</li></ul> |
| `Microsoft.Authorization/roleAssignments` | 2022-04-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.authorization_roleassignments.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Authorization/2022-04-01/roleAssignments)</li></ul> |
| `Microsoft.Compute/galleries` | 2024-03-03 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.compute_galleries.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Compute/2024-03-03/galleries)</li></ul> |
| `Microsoft.Compute/galleries/applications` | 2024-03-03 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.compute_galleries_applications.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Compute/2024-03-03/galleries/applications)</li></ul> |
| `Microsoft.Compute/galleries/images` | 2024-03-03 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.compute_galleries_images.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Compute/2024-03-03/galleries/images)</li></ul> |
| `Microsoft.Insights/diagnosticSettings` | 2021-05-01-preview | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.insights_diagnosticsettings.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Insights/2021-05-01-preview/diagnosticSettings)</li></ul> |
| `Microsoft.KeyVault/vaults/secrets` | 2026-02-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.keyvault_vaults_secrets.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.KeyVault/2026-02-01/vaults/secrets)</li></ul> |
| `Microsoft.ManagedIdentity/userAssignedIdentities` | 2024-11-30 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.managedidentity_userassignedidentities.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.ManagedIdentity/2024-11-30/userAssignedIdentities)</li></ul> |
| `Microsoft.ManagedIdentity/userAssignedIdentities/federatedIdentityCredentials` | 2024-11-30 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.managedidentity_userassignedidentities_federatedidentitycredentials.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.ManagedIdentity/2024-11-30/userAssignedIdentities/federatedIdentityCredentials)</li></ul> |
| `Microsoft.Network/privateEndpoints` | 2024-10-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.network_privateendpoints.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Network/2024-10-01/privateEndpoints)</li></ul> |
| `Microsoft.Network/privateEndpoints/privateDnsZoneGroups` | 2024-10-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.network_privateendpoints_privatednszonegroups.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Network/2024-10-01/privateEndpoints/privateDnsZoneGroups)</li></ul> |
| `Microsoft.Network/virtualNetworks` | 2025-07-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.network_virtualnetworks.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Network/2025-07-01/virtualNetworks)</li></ul> |
| `Microsoft.Network/virtualNetworks/subnets` | 2025-05-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.network_virtualnetworks_subnets.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Network/2025-05-01/virtualNetworks/subnets)</li></ul> |
| `Microsoft.Network/virtualNetworks/virtualNetworkPeerings` | 2025-05-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.network_virtualnetworks_virtualnetworkpeerings.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Network/2025-05-01/virtualNetworks/virtualNetworkPeerings)</li></ul> |
| `Microsoft.Resources/deploymentScripts` | 2023-08-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.resources_deploymentscripts.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Resources/2023-08-01/deploymentScripts)</li></ul> |
| `Microsoft.Resources/resourceGroups` | 2025-04-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.resources_resourcegroups.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Resources/2025-04-01/resourceGroups)</li></ul> |
| `Microsoft.Storage/storageAccounts` | 2025-06-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.storage_storageaccounts.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/2025-06-01/storageAccounts)</li></ul> |
| `Microsoft.Storage/storageAccounts/blobServices` | 2025-01-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.storage_storageaccounts_blobservices.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/2025-01-01/storageAccounts/blobServices)</li></ul> |
| `Microsoft.Storage/storageAccounts/blobServices/containers` | 2025-01-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.storage_storageaccounts_blobservices_containers.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/2025-01-01/storageAccounts/blobServices/containers)</li></ul> |
| `Microsoft.Storage/storageAccounts/blobServices/containers/immutabilityPolicies` | 2025-01-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.storage_storageaccounts_blobservices_containers_immutabilitypolicies.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/2025-01-01/storageAccounts/blobServices/containers/immutabilityPolicies)</li></ul> |
| `Microsoft.Storage/storageAccounts/fileServices` | 2025-06-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.storage_storageaccounts_fileservices.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/2025-06-01/storageAccounts/fileServices)</li></ul> |
| `Microsoft.Storage/storageAccounts/fileServices/shares` | 2025-01-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.storage_storageaccounts_fileservices_shares.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/2025-01-01/storageAccounts/fileServices/shares)</li></ul> |
| `Microsoft.Storage/storageAccounts/localUsers` | 2025-06-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.storage_storageaccounts_localusers.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/2025-06-01/storageAccounts/localUsers)</li></ul> |
| `Microsoft.Storage/storageAccounts/managementPolicies` | 2025-06-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.storage_storageaccounts_managementpolicies.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/2025-06-01/storageAccounts/managementPolicies)</li></ul> |
| `Microsoft.Storage/storageAccounts/objectReplicationPolicies` | 2025-01-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.storage_storageaccounts_objectreplicationpolicies.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/2025-01-01/storageAccounts/objectReplicationPolicies)</li></ul> |
| `Microsoft.Storage/storageAccounts/queueServices` | 2025-06-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.storage_storageaccounts_queueservices.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/2025-06-01/storageAccounts/queueServices)</li></ul> |
| `Microsoft.Storage/storageAccounts/queueServices/queues` | 2025-06-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.storage_storageaccounts_queueservices_queues.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/2025-06-01/storageAccounts/queueServices/queues)</li></ul> |
| `Microsoft.Storage/storageAccounts/tableServices` | 2025-06-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.storage_storageaccounts_tableservices.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/2025-06-01/storageAccounts/tableServices)</li></ul> |
| `Microsoft.Storage/storageAccounts/tableServices/tables` | 2025-06-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.storage_storageaccounts_tableservices_tables.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Storage/2025-06-01/storageAccounts/tableServices/tables)</li></ul> |
| `Microsoft.VirtualMachineImages/imageTemplates` | 2024-02-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.virtualmachineimages_imagetemplates.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.VirtualMachineImages/2024-02-01/imageTemplates)</li></ul> |

## Usage examples

The following section provides usage examples for the module, which were used to validate and deploy the module successfully. For a full reference, please review the module's test folder in its repository.

>**Note**: Each example lists all the required parameters first, followed by the rest - each in alphabetical order.

>**Note**: To reference the module, please use the following syntax `br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>`.

- [Using small parameter set](#example-1-using-small-parameter-set)
- [Deploying with existing resources](#example-2-deploying-with-existing-resources)
- [Deploying full solution for Linux](#example-3-deploying-full-solution-for-linux)
- [Deploying full solution for Windows](#example-4-deploying-full-solution-for-windows)
- [Deploying only the assets & image](#example-5-deploying-only-the-assets-image)
- [Deploying only the base services](#example-6-deploying-only-the-base-services)
- [Deploying only the image](#example-7-deploying-only-the-image)

### Example 1: _Using small parameter set_

This instance deploys the module with min features enabled.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/defaults]


<details>

<summary>via Bicep module</summary>

```bicep
module azureImageBuilder 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>' = {
  params: {
    // Required parameters
    computeGalleryImageDefinitionName: '<computeGalleryImageDefinitionName>'
    imageTemplateImageSource: {
      offer: 'ubuntu-24_04-lts'
      publisher: 'canonical'
      sku: 'server'
      type: 'PlatformImage'
      version: 'latest'
    }
    // Non-required parameters
    assetsStorageAccountName: 'stapvmiaibmin'
    computeGalleryImageDefinitions: [
      {
        hyperVGeneration: 'V2'
        identifier: {
          offer: 'devops_linux'
          publisher: 'devops'
          sku: 'devops_linux_az'
        }
        name: 'sid-linux'
        osState: 'Generalized'
        osType: 'Linux'
      }
    ]
    computeGalleryName: 'galapvmiaibmin'
    deploymentsToPerform: '<deploymentsToPerform>'
    location: '<location>'
    resourceGroupName: '<resourceGroupName>'
  }
}
```

</details>
<p>

<details>

<summary>via JSON parameters file</summary>

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    // Required parameters
    "computeGalleryImageDefinitionName": {
      "value": "<computeGalleryImageDefinitionName>"
    },
    "imageTemplateImageSource": {
      "value": {
        "offer": "ubuntu-24_04-lts",
        "publisher": "canonical",
        "sku": "server",
        "type": "PlatformImage",
        "version": "latest"
      }
    },
    // Non-required parameters
    "assetsStorageAccountName": {
      "value": "stapvmiaibmin"
    },
    "computeGalleryImageDefinitions": {
      "value": [
        {
          "hyperVGeneration": "V2",
          "identifier": {
            "offer": "devops_linux",
            "publisher": "devops",
            "sku": "devops_linux_az"
          },
          "name": "sid-linux",
          "osState": "Generalized",
          "osType": "Linux"
        }
      ]
    },
    "computeGalleryName": {
      "value": "galapvmiaibmin"
    },
    "deploymentsToPerform": {
      "value": "<deploymentsToPerform>"
    },
    "location": {
      "value": "<location>"
    },
    "resourceGroupName": {
      "value": "<resourceGroupName>"
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>'

// Required parameters
param computeGalleryImageDefinitionName = '<computeGalleryImageDefinitionName>'
param imageTemplateImageSource = {
  offer: 'ubuntu-24_04-lts'
  publisher: 'canonical'
  sku: 'server'
  type: 'PlatformImage'
  version: 'latest'
}
// Non-required parameters
param assetsStorageAccountName = 'stapvmiaibmin'
param computeGalleryImageDefinitions = [
  {
    hyperVGeneration: 'V2'
    identifier: {
      offer: 'devops_linux'
      publisher: 'devops'
      sku: 'devops_linux_az'
    }
    name: 'sid-linux'
    osState: 'Generalized'
    osType: 'Linux'
  }
]
param computeGalleryName = 'galapvmiaibmin'
param deploymentsToPerform = '<deploymentsToPerform>'
param location = '<location>'
param resourceGroupName = '<resourceGroupName>'
```

</details>
<p>

### Example 2: _Deploying with existing resources_

This instance reuses all base resources by resource ID with the All deployment mode, updating only the assets and building the image with an image template role assignment override.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/deployAll.existing]


<details>

<summary>via Bicep module</summary>

```bicep
module azureImageBuilder 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>' = {
  params: {
    // Required parameters
    computeGalleryImageDefinitionName: '<computeGalleryImageDefinitionName>'
    imageTemplateImageSource: {
      offer: 'ubuntu-24_04-lts'
      publisher: 'canonical'
      sku: 'server'
      type: 'PlatformImage'
      version: 'latest'
    }
    // Non-required parameters
    assetsStorageAccountContainerName: '<assetsStorageAccountContainerName>'
    deploymentScriptSubnetName: '<deploymentScriptSubnetName>'
    deploymentsToPerform: 'All'
    existingAssetsStorageAccountResourceId: '<existingAssetsStorageAccountResourceId>'
    existingComputeGalleryResourceId: '<existingComputeGalleryResourceId>'
    existingDeploymentScriptManagedIdentityResourceId: '<existingDeploymentScriptManagedIdentityResourceId>'
    existingDeploymentScriptStorageAccountResourceId: '<existingDeploymentScriptStorageAccountResourceId>'
    existingImageManagedIdentityResourceId: '<existingImageManagedIdentityResourceId>'
    existingImageTemplateResourceGroupResourceId: '<existingImageTemplateResourceGroupResourceId>'
    existingResourceGroupResourceId: '<existingResourceGroupResourceId>'
    existingVirtualNetworkResourceId: '<existingVirtualNetworkResourceId>'
    imageContainerInstanceSubnetName: '<imageContainerInstanceSubnetName>'
    imageSubnetName: '<imageSubnetName>'
    imageTemplateCustomizationSteps: [
      {
        name: 'Example script'
        scriptUri: '<scriptUri>'
        type: 'Shell'
      }
    ]
    imageTemplateRoleAssignmentsOverride: [
      {
        description: 'Custom image template role assignment for the deployment script identity.'
        principalId: '<principalId>'
        principalType: 'ServicePrincipal'
        roleDefinitionIdOrName: 'Contributor'
      }
    ]
    location: '<location>'
    storageAccountFilesToUpload: [
      {
        name: '<name>'
        value: '<value>'
      }
    ]
  }
}
```

</details>
<p>

<details>

<summary>via JSON parameters file</summary>

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    // Required parameters
    "computeGalleryImageDefinitionName": {
      "value": "<computeGalleryImageDefinitionName>"
    },
    "imageTemplateImageSource": {
      "value": {
        "offer": "ubuntu-24_04-lts",
        "publisher": "canonical",
        "sku": "server",
        "type": "PlatformImage",
        "version": "latest"
      }
    },
    // Non-required parameters
    "assetsStorageAccountContainerName": {
      "value": "<assetsStorageAccountContainerName>"
    },
    "deploymentScriptSubnetName": {
      "value": "<deploymentScriptSubnetName>"
    },
    "deploymentsToPerform": {
      "value": "All"
    },
    "existingAssetsStorageAccountResourceId": {
      "value": "<existingAssetsStorageAccountResourceId>"
    },
    "existingComputeGalleryResourceId": {
      "value": "<existingComputeGalleryResourceId>"
    },
    "existingDeploymentScriptManagedIdentityResourceId": {
      "value": "<existingDeploymentScriptManagedIdentityResourceId>"
    },
    "existingDeploymentScriptStorageAccountResourceId": {
      "value": "<existingDeploymentScriptStorageAccountResourceId>"
    },
    "existingImageManagedIdentityResourceId": {
      "value": "<existingImageManagedIdentityResourceId>"
    },
    "existingImageTemplateResourceGroupResourceId": {
      "value": "<existingImageTemplateResourceGroupResourceId>"
    },
    "existingResourceGroupResourceId": {
      "value": "<existingResourceGroupResourceId>"
    },
    "existingVirtualNetworkResourceId": {
      "value": "<existingVirtualNetworkResourceId>"
    },
    "imageContainerInstanceSubnetName": {
      "value": "<imageContainerInstanceSubnetName>"
    },
    "imageSubnetName": {
      "value": "<imageSubnetName>"
    },
    "imageTemplateCustomizationSteps": {
      "value": [
        {
          "name": "Example script",
          "scriptUri": "<scriptUri>",
          "type": "Shell"
        }
      ]
    },
    "imageTemplateRoleAssignmentsOverride": {
      "value": [
        {
          "description": "Custom image template role assignment for the deployment script identity.",
          "principalId": "<principalId>",
          "principalType": "ServicePrincipal",
          "roleDefinitionIdOrName": "Contributor"
        }
      ]
    },
    "location": {
      "value": "<location>"
    },
    "storageAccountFilesToUpload": {
      "value": [
        {
          "name": "<name>",
          "value": "<value>"
        }
      ]
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>'

// Required parameters
param computeGalleryImageDefinitionName = '<computeGalleryImageDefinitionName>'
param imageTemplateImageSource = {
  offer: 'ubuntu-24_04-lts'
  publisher: 'canonical'
  sku: 'server'
  type: 'PlatformImage'
  version: 'latest'
}
// Non-required parameters
param assetsStorageAccountContainerName = '<assetsStorageAccountContainerName>'
param deploymentScriptSubnetName = '<deploymentScriptSubnetName>'
param deploymentsToPerform = 'All'
param existingAssetsStorageAccountResourceId = '<existingAssetsStorageAccountResourceId>'
param existingComputeGalleryResourceId = '<existingComputeGalleryResourceId>'
param existingDeploymentScriptManagedIdentityResourceId = '<existingDeploymentScriptManagedIdentityResourceId>'
param existingDeploymentScriptStorageAccountResourceId = '<existingDeploymentScriptStorageAccountResourceId>'
param existingImageManagedIdentityResourceId = '<existingImageManagedIdentityResourceId>'
param existingImageTemplateResourceGroupResourceId = '<existingImageTemplateResourceGroupResourceId>'
param existingResourceGroupResourceId = '<existingResourceGroupResourceId>'
param existingVirtualNetworkResourceId = '<existingVirtualNetworkResourceId>'
param imageContainerInstanceSubnetName = '<imageContainerInstanceSubnetName>'
param imageSubnetName = '<imageSubnetName>'
param imageTemplateCustomizationSteps = [
  {
    name: 'Example script'
    scriptUri: '<scriptUri>'
    type: 'Shell'
  }
]
param imageTemplateRoleAssignmentsOverride = [
  {
    description: 'Custom image template role assignment for the deployment script identity.'
    principalId: '<principalId>'
    principalType: 'ServicePrincipal'
    roleDefinitionIdOrName: 'Contributor'
  }
]
param location = '<location>'
param storageAccountFilesToUpload = [
  {
    name: '<name>'
    value: '<value>'
  }
]
```

</details>
<p>

### Example 3: _Deploying full solution for Linux_

This instance deploys the module with the conditions set up to deploy all resource and build a Linux image.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/deployAll.linux]


<details>

<summary>via Bicep module</summary>

```bicep
module azureImageBuilder 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>' = {
  params: {
    // Required parameters
    computeGalleryImageDefinitionName: '<computeGalleryImageDefinitionName>'
    imageTemplateImageSource: {
      offer: '0001-com-ubuntu-server-jammy'
      publisher: 'canonical'
      sku: '22_04-lts-gen2'
      type: 'PlatformImage'
      version: 'latest'
    }
    // Non-required parameters
    assetsStorageAccountContainerName: '<assetsStorageAccountContainerName>'
    assetsStorageAccountName: '<assetsStorageAccountName>'
    computeGalleryImageDefinitions: [
      {
        hyperVGeneration: 'V2'
        identifier: {
          offer: 'devops_linux'
          publisher: 'devops'
          sku: 'devops_linux_az'
        }
        name: '<name>'
        osState: 'Generalized'
        osType: 'Linux'
      }
    ]
    computeGalleryName: 'galapvmiaibal'
    deploymentsToPerform: '<deploymentsToPerform>'
    imageTemplateCustomizationSteps: [
      {
        name: 'PowerShell Core installation'
        scriptUri: '<scriptUri>'
        type: 'Shell'
      }
      {
        destination: '<destination>'
        name: '<name>'
        sourceUri: '<sourceUri>'
        type: 'File'
      }
      {
        inline: [
          'pwsh \'<value>\''
        ]
        name: 'Software installation'
        type: 'Shell'
      }
    ]
    location: '<location>'
    resourceGroupName: '<resourceGroupName>'
    storageAccountFilesToUpload: [
      {
        name: '<name>'
        value: '<value>'
      }
      {
        name: '<name>'
        value: '<value>'
      }
    ]
  }
}
```

</details>
<p>

<details>

<summary>via JSON parameters file</summary>

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    // Required parameters
    "computeGalleryImageDefinitionName": {
      "value": "<computeGalleryImageDefinitionName>"
    },
    "imageTemplateImageSource": {
      "value": {
        "offer": "0001-com-ubuntu-server-jammy",
        "publisher": "canonical",
        "sku": "22_04-lts-gen2",
        "type": "PlatformImage",
        "version": "latest"
      }
    },
    // Non-required parameters
    "assetsStorageAccountContainerName": {
      "value": "<assetsStorageAccountContainerName>"
    },
    "assetsStorageAccountName": {
      "value": "<assetsStorageAccountName>"
    },
    "computeGalleryImageDefinitions": {
      "value": [
        {
          "hyperVGeneration": "V2",
          "identifier": {
            "offer": "devops_linux",
            "publisher": "devops",
            "sku": "devops_linux_az"
          },
          "name": "<name>",
          "osState": "Generalized",
          "osType": "Linux"
        }
      ]
    },
    "computeGalleryName": {
      "value": "galapvmiaibal"
    },
    "deploymentsToPerform": {
      "value": "<deploymentsToPerform>"
    },
    "imageTemplateCustomizationSteps": {
      "value": [
        {
          "name": "PowerShell Core installation",
          "scriptUri": "<scriptUri>",
          "type": "Shell"
        },
        {
          "destination": "<destination>",
          "name": "<name>",
          "sourceUri": "<sourceUri>",
          "type": "File"
        },
        {
          "inline": [
            "pwsh \"<value>\""
          ],
          "name": "Software installation",
          "type": "Shell"
        }
      ]
    },
    "location": {
      "value": "<location>"
    },
    "resourceGroupName": {
      "value": "<resourceGroupName>"
    },
    "storageAccountFilesToUpload": {
      "value": [
        {
          "name": "<name>",
          "value": "<value>"
        },
        {
          "name": "<name>",
          "value": "<value>"
        }
      ]
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>'

// Required parameters
param computeGalleryImageDefinitionName = '<computeGalleryImageDefinitionName>'
param imageTemplateImageSource = {
  offer: '0001-com-ubuntu-server-jammy'
  publisher: 'canonical'
  sku: '22_04-lts-gen2'
  type: 'PlatformImage'
  version: 'latest'
}
// Non-required parameters
param assetsStorageAccountContainerName = '<assetsStorageAccountContainerName>'
param assetsStorageAccountName = '<assetsStorageAccountName>'
param computeGalleryImageDefinitions = [
  {
    hyperVGeneration: 'V2'
    identifier: {
      offer: 'devops_linux'
      publisher: 'devops'
      sku: 'devops_linux_az'
    }
    name: '<name>'
    osState: 'Generalized'
    osType: 'Linux'
  }
]
param computeGalleryName = 'galapvmiaibal'
param deploymentsToPerform = '<deploymentsToPerform>'
param imageTemplateCustomizationSteps = [
  {
    name: 'PowerShell Core installation'
    scriptUri: '<scriptUri>'
    type: 'Shell'
  }
  {
    destination: '<destination>'
    name: '<name>'
    sourceUri: '<sourceUri>'
    type: 'File'
  }
  {
    inline: [
      'pwsh \'<value>\''
    ]
    name: 'Software installation'
    type: 'Shell'
  }
]
param location = '<location>'
param resourceGroupName = '<resourceGroupName>'
param storageAccountFilesToUpload = [
  {
    name: '<name>'
    value: '<value>'
  }
  {
    name: '<name>'
    value: '<value>'
  }
]
```

</details>
<p>

### Example 4: _Deploying full solution for Windows_

This instance deploys the module with the conditions set up to deploy all resource and build a Windows image.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/deployAll.windows]


<details>

<summary>via Bicep module</summary>

```bicep
module azureImageBuilder 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>' = {
  params: {
    // Required parameters
    computeGalleryImageDefinitionName: '<computeGalleryImageDefinitionName>'
    imageTemplateImageSource: {
      offer: 'Windows-11'
      publisher: 'MicrosoftWindowsDesktop'
      sku: 'win11-24h2-avd'
      type: 'PlatformImage'
      version: 'latest'
    }
    // Non-required parameters
    assetsStorageAccountContainerName: '<assetsStorageAccountContainerName>'
    assetsStorageAccountName: '<assetsStorageAccountName>'
    computeGalleryImageDefinitions: [
      {
        hyperVGeneration: 'V2'
        identifier: {
          offer: 'devops_windows'
          publisher: 'devops'
          sku: 'devops_windows_az'
        }
        name: '<name>'
        osState: 'Generalized'
        osType: 'Windows'
      }
    ]
    computeGalleryName: 'galapvmiaibaw'
    deploymentsToPerform: '<deploymentsToPerform>'
    imageTemplateCustomizationSteps: [
      {
        name: 'PowerShell Core installation'
        scriptUri: '<scriptUri>'
        type: 'PowerShell'
      }
      {
        destination: '<destination>'
        name: '<name>'
        sourceUri: '<sourceUri>'
        type: 'File'
      }
      {
        inline: [
          'pwsh \'<value>\''
        ]
        name: 'Software installation'
        type: 'PowerShell'
      }
    ]
    imageTemplateResourceGroupName: ''
    location: '<location>'
    resourceGroupName: '<resourceGroupName>'
    storageAccountFilesToUpload: [
      {
        name: '<name>'
        value: '<value>'
      }
      {
        name: '<name>'
        value: '<value>'
      }
    ]
  }
}
```

</details>
<p>

<details>

<summary>via JSON parameters file</summary>

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    // Required parameters
    "computeGalleryImageDefinitionName": {
      "value": "<computeGalleryImageDefinitionName>"
    },
    "imageTemplateImageSource": {
      "value": {
        "offer": "Windows-11",
        "publisher": "MicrosoftWindowsDesktop",
        "sku": "win11-24h2-avd",
        "type": "PlatformImage",
        "version": "latest"
      }
    },
    // Non-required parameters
    "assetsStorageAccountContainerName": {
      "value": "<assetsStorageAccountContainerName>"
    },
    "assetsStorageAccountName": {
      "value": "<assetsStorageAccountName>"
    },
    "computeGalleryImageDefinitions": {
      "value": [
        {
          "hyperVGeneration": "V2",
          "identifier": {
            "offer": "devops_windows",
            "publisher": "devops",
            "sku": "devops_windows_az"
          },
          "name": "<name>",
          "osState": "Generalized",
          "osType": "Windows"
        }
      ]
    },
    "computeGalleryName": {
      "value": "galapvmiaibaw"
    },
    "deploymentsToPerform": {
      "value": "<deploymentsToPerform>"
    },
    "imageTemplateCustomizationSteps": {
      "value": [
        {
          "name": "PowerShell Core installation",
          "scriptUri": "<scriptUri>",
          "type": "PowerShell"
        },
        {
          "destination": "<destination>",
          "name": "<name>",
          "sourceUri": "<sourceUri>",
          "type": "File"
        },
        {
          "inline": [
            "pwsh \"<value>\""
          ],
          "name": "Software installation",
          "type": "PowerShell"
        }
      ]
    },
    "imageTemplateResourceGroupName": {
      "value": ""
    },
    "location": {
      "value": "<location>"
    },
    "resourceGroupName": {
      "value": "<resourceGroupName>"
    },
    "storageAccountFilesToUpload": {
      "value": [
        {
          "name": "<name>",
          "value": "<value>"
        },
        {
          "name": "<name>",
          "value": "<value>"
        }
      ]
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>'

// Required parameters
param computeGalleryImageDefinitionName = '<computeGalleryImageDefinitionName>'
param imageTemplateImageSource = {
  offer: 'Windows-11'
  publisher: 'MicrosoftWindowsDesktop'
  sku: 'win11-24h2-avd'
  type: 'PlatformImage'
  version: 'latest'
}
// Non-required parameters
param assetsStorageAccountContainerName = '<assetsStorageAccountContainerName>'
param assetsStorageAccountName = '<assetsStorageAccountName>'
param computeGalleryImageDefinitions = [
  {
    hyperVGeneration: 'V2'
    identifier: {
      offer: 'devops_windows'
      publisher: 'devops'
      sku: 'devops_windows_az'
    }
    name: '<name>'
    osState: 'Generalized'
    osType: 'Windows'
  }
]
param computeGalleryName = 'galapvmiaibaw'
param deploymentsToPerform = '<deploymentsToPerform>'
param imageTemplateCustomizationSteps = [
  {
    name: 'PowerShell Core installation'
    scriptUri: '<scriptUri>'
    type: 'PowerShell'
  }
  {
    destination: '<destination>'
    name: '<name>'
    sourceUri: '<sourceUri>'
    type: 'File'
  }
  {
    inline: [
      'pwsh \'<value>\''
    ]
    name: 'Software installation'
    type: 'PowerShell'
  }
]
param imageTemplateResourceGroupName = ''
param location = '<location>'
param resourceGroupName = '<resourceGroupName>'
param storageAccountFilesToUpload = [
  {
    name: '<name>'
    value: '<value>'
  }
  {
    name: '<name>'
    value: '<value>'
  }
]
```

</details>
<p>

### Example 5: _Deploying only the assets & image_

This instance deploys the module with the conditions set up to only update the assets on the assets storage account and build the image, assuming all dependencies are setup.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/deployOnlyAssetsAndImage]


<details>

<summary>via Bicep module</summary>

```bicep
module azureImageBuilder 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>' = {
  params: {
    // Required parameters
    computeGalleryImageDefinitionName: '<computeGalleryImageDefinitionName>'
    imageTemplateImageSource: {
      offer: 'ubuntu-24_04-lts'
      publisher: 'canonical'
      sku: 'server'
      type: 'PlatformImage'
      version: 'latest'
    }
    // Non-required parameters
    assetsStorageAccountContainerName: '<assetsStorageAccountContainerName>'
    assetsStorageAccountName: '<assetsStorageAccountName>'
    computeGalleryImageDefinitions: '<computeGalleryImageDefinitions>'
    computeGalleryName: '<computeGalleryName>'
    deploymentScriptManagedIdentityName: '<deploymentScriptManagedIdentityName>'
    deploymentScriptStorageAccountName: '<deploymentScriptStorageAccountName>'
    deploymentScriptSubnetName: '<deploymentScriptSubnetName>'
    deploymentsToPerform: 'Only assets & image'
    imageContainerInstanceSubnetName: '<imageContainerInstanceSubnetName>'
    imageManagedIdentityName: '<imageManagedIdentityName>'
    imageSubnetName: '<imageSubnetName>'
    imageTemplateCustomizationSteps: [
      {
        name: 'Example script'
        scriptUri: '<scriptUri>'
        type: 'Shell'
      }
    ]
    imageTemplateResourceGroupName: '<imageTemplateResourceGroupName>'
    location: '<location>'
    resourceGroupName: '<resourceGroupName>'
    storageAccountFilesToUpload: [
      {
        name: '<name>'
        value: '<value>'
      }
    ]
    virtualNetworkName: '<virtualNetworkName>'
  }
}
```

</details>
<p>

<details>

<summary>via JSON parameters file</summary>

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    // Required parameters
    "computeGalleryImageDefinitionName": {
      "value": "<computeGalleryImageDefinitionName>"
    },
    "imageTemplateImageSource": {
      "value": {
        "offer": "ubuntu-24_04-lts",
        "publisher": "canonical",
        "sku": "server",
        "type": "PlatformImage",
        "version": "latest"
      }
    },
    // Non-required parameters
    "assetsStorageAccountContainerName": {
      "value": "<assetsStorageAccountContainerName>"
    },
    "assetsStorageAccountName": {
      "value": "<assetsStorageAccountName>"
    },
    "computeGalleryImageDefinitions": {
      "value": "<computeGalleryImageDefinitions>"
    },
    "computeGalleryName": {
      "value": "<computeGalleryName>"
    },
    "deploymentScriptManagedIdentityName": {
      "value": "<deploymentScriptManagedIdentityName>"
    },
    "deploymentScriptStorageAccountName": {
      "value": "<deploymentScriptStorageAccountName>"
    },
    "deploymentScriptSubnetName": {
      "value": "<deploymentScriptSubnetName>"
    },
    "deploymentsToPerform": {
      "value": "Only assets & image"
    },
    "imageContainerInstanceSubnetName": {
      "value": "<imageContainerInstanceSubnetName>"
    },
    "imageManagedIdentityName": {
      "value": "<imageManagedIdentityName>"
    },
    "imageSubnetName": {
      "value": "<imageSubnetName>"
    },
    "imageTemplateCustomizationSteps": {
      "value": [
        {
          "name": "Example script",
          "scriptUri": "<scriptUri>",
          "type": "Shell"
        }
      ]
    },
    "imageTemplateResourceGroupName": {
      "value": "<imageTemplateResourceGroupName>"
    },
    "location": {
      "value": "<location>"
    },
    "resourceGroupName": {
      "value": "<resourceGroupName>"
    },
    "storageAccountFilesToUpload": {
      "value": [
        {
          "name": "<name>",
          "value": "<value>"
        }
      ]
    },
    "virtualNetworkName": {
      "value": "<virtualNetworkName>"
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>'

// Required parameters
param computeGalleryImageDefinitionName = '<computeGalleryImageDefinitionName>'
param imageTemplateImageSource = {
  offer: 'ubuntu-24_04-lts'
  publisher: 'canonical'
  sku: 'server'
  type: 'PlatformImage'
  version: 'latest'
}
// Non-required parameters
param assetsStorageAccountContainerName = '<assetsStorageAccountContainerName>'
param assetsStorageAccountName = '<assetsStorageAccountName>'
param computeGalleryImageDefinitions = '<computeGalleryImageDefinitions>'
param computeGalleryName = '<computeGalleryName>'
param deploymentScriptManagedIdentityName = '<deploymentScriptManagedIdentityName>'
param deploymentScriptStorageAccountName = '<deploymentScriptStorageAccountName>'
param deploymentScriptSubnetName = '<deploymentScriptSubnetName>'
param deploymentsToPerform = 'Only assets & image'
param imageContainerInstanceSubnetName = '<imageContainerInstanceSubnetName>'
param imageManagedIdentityName = '<imageManagedIdentityName>'
param imageSubnetName = '<imageSubnetName>'
param imageTemplateCustomizationSteps = [
  {
    name: 'Example script'
    scriptUri: '<scriptUri>'
    type: 'Shell'
  }
]
param imageTemplateResourceGroupName = '<imageTemplateResourceGroupName>'
param location = '<location>'
param resourceGroupName = '<resourceGroupName>'
param storageAccountFilesToUpload = [
  {
    name: '<name>'
    value: '<value>'
  }
]
param virtualNetworkName = '<virtualNetworkName>'
```

</details>
<p>

### Example 6: _Deploying only the base services_

This instance deploys the module with the conditions set up to only deploy the base resources, that is everything but the image.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/deployOnlyBase]


<details>

<summary>via Bicep module</summary>

```bicep
module azureImageBuilder 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>' = {
  params: {
    // Required parameters
    computeGalleryImageDefinitionName: '<computeGalleryImageDefinitionName>'
    imageTemplateImageSource: {
      offer: 'ubuntu-24_04-lts'
      publisher: 'canonical'
      sku: 'server'
      type: 'PlatformImage'
      version: 'latest'
    }
    // Non-required parameters
    assetsStorageAccountName: 'stapvmiaibob'
    computeGalleryImageDefinitions: [
      {
        hyperVGeneration: 'V2'
        identifier: {
          offer: 'devops_linux'
          publisher: 'devops'
          sku: 'devops_linux_az'
        }
        name: '<name>'
        osState: 'Generalized'
        osType: 'Linux'
      }
    ]
    computeGalleryName: 'galapvmiaibob'
    deploymentsToPerform: 'Only base'
    imageManagedIdentityName: 'msi-it-apvmiaibob'
    location: '<location>'
    resourceGroupName: '<resourceGroupName>'
  }
}
```

</details>
<p>

<details>

<summary>via JSON parameters file</summary>

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    // Required parameters
    "computeGalleryImageDefinitionName": {
      "value": "<computeGalleryImageDefinitionName>"
    },
    "imageTemplateImageSource": {
      "value": {
        "offer": "ubuntu-24_04-lts",
        "publisher": "canonical",
        "sku": "server",
        "type": "PlatformImage",
        "version": "latest"
      }
    },
    // Non-required parameters
    "assetsStorageAccountName": {
      "value": "stapvmiaibob"
    },
    "computeGalleryImageDefinitions": {
      "value": [
        {
          "hyperVGeneration": "V2",
          "identifier": {
            "offer": "devops_linux",
            "publisher": "devops",
            "sku": "devops_linux_az"
          },
          "name": "<name>",
          "osState": "Generalized",
          "osType": "Linux"
        }
      ]
    },
    "computeGalleryName": {
      "value": "galapvmiaibob"
    },
    "deploymentsToPerform": {
      "value": "Only base"
    },
    "imageManagedIdentityName": {
      "value": "msi-it-apvmiaibob"
    },
    "location": {
      "value": "<location>"
    },
    "resourceGroupName": {
      "value": "<resourceGroupName>"
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>'

// Required parameters
param computeGalleryImageDefinitionName = '<computeGalleryImageDefinitionName>'
param imageTemplateImageSource = {
  offer: 'ubuntu-24_04-lts'
  publisher: 'canonical'
  sku: 'server'
  type: 'PlatformImage'
  version: 'latest'
}
// Non-required parameters
param assetsStorageAccountName = 'stapvmiaibob'
param computeGalleryImageDefinitions = [
  {
    hyperVGeneration: 'V2'
    identifier: {
      offer: 'devops_linux'
      publisher: 'devops'
      sku: 'devops_linux_az'
    }
    name: '<name>'
    osState: 'Generalized'
    osType: 'Linux'
  }
]
param computeGalleryName = 'galapvmiaibob'
param deploymentsToPerform = 'Only base'
param imageManagedIdentityName = 'msi-it-apvmiaibob'
param location = '<location>'
param resourceGroupName = '<resourceGroupName>'
```

</details>
<p>

### Example 7: _Deploying only the image_

This instance deploys the module with the conditions set up to only deploy and bake the image, assuming all dependencies are setup.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/deployOnlyImage]


<details>

<summary>via Bicep module</summary>

```bicep
module azureImageBuilder 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>' = {
  params: {
    // Required parameters
    computeGalleryImageDefinitionName: '<computeGalleryImageDefinitionName>'
    imageTemplateImageSource: {
      offer: 'ubuntu-24_04-lts'
      publisher: 'canonical'
      sku: 'server'
      type: 'PlatformImage'
      version: 'latest'
    }
    // Non-required parameters
    computeGalleryImageDefinitions: '<computeGalleryImageDefinitions>'
    computeGalleryName: '<computeGalleryName>'
    deploymentScriptManagedIdentityName: '<deploymentScriptManagedIdentityName>'
    deploymentScriptStorageAccountName: '<deploymentScriptStorageAccountName>'
    deploymentScriptSubnetName: '<deploymentScriptSubnetName>'
    deploymentsToPerform: 'Only image'
    imageContainerInstanceSubnetName: ''
    imageManagedIdentityName: '<imageManagedIdentityName>'
    imageSubnetName: '<imageSubnetName>'
    imageTemplateCustomizationSteps: [
      {
        name: 'Example script'
        scriptUri: '<scriptUri>'
        type: 'Shell'
      }
    ]
    imageTemplateResourceGroupName: '<imageTemplateResourceGroupName>'
    location: '<location>'
    resourceGroupName: '<resourceGroupName>'
    virtualNetworkName: '<virtualNetworkName>'
  }
}
```

</details>
<p>

<details>

<summary>via JSON parameters file</summary>

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    // Required parameters
    "computeGalleryImageDefinitionName": {
      "value": "<computeGalleryImageDefinitionName>"
    },
    "imageTemplateImageSource": {
      "value": {
        "offer": "ubuntu-24_04-lts",
        "publisher": "canonical",
        "sku": "server",
        "type": "PlatformImage",
        "version": "latest"
      }
    },
    // Non-required parameters
    "computeGalleryImageDefinitions": {
      "value": "<computeGalleryImageDefinitions>"
    },
    "computeGalleryName": {
      "value": "<computeGalleryName>"
    },
    "deploymentScriptManagedIdentityName": {
      "value": "<deploymentScriptManagedIdentityName>"
    },
    "deploymentScriptStorageAccountName": {
      "value": "<deploymentScriptStorageAccountName>"
    },
    "deploymentScriptSubnetName": {
      "value": "<deploymentScriptSubnetName>"
    },
    "deploymentsToPerform": {
      "value": "Only image"
    },
    "imageContainerInstanceSubnetName": {
      "value": ""
    },
    "imageManagedIdentityName": {
      "value": "<imageManagedIdentityName>"
    },
    "imageSubnetName": {
      "value": "<imageSubnetName>"
    },
    "imageTemplateCustomizationSteps": {
      "value": [
        {
          "name": "Example script",
          "scriptUri": "<scriptUri>",
          "type": "Shell"
        }
      ]
    },
    "imageTemplateResourceGroupName": {
      "value": "<imageTemplateResourceGroupName>"
    },
    "location": {
      "value": "<location>"
    },
    "resourceGroupName": {
      "value": "<resourceGroupName>"
    },
    "virtualNetworkName": {
      "value": "<virtualNetworkName>"
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/ptn/virtual-machine-images/azure-image-builder:<version>'

// Required parameters
param computeGalleryImageDefinitionName = '<computeGalleryImageDefinitionName>'
param imageTemplateImageSource = {
  offer: 'ubuntu-24_04-lts'
  publisher: 'canonical'
  sku: 'server'
  type: 'PlatformImage'
  version: 'latest'
}
// Non-required parameters
param computeGalleryImageDefinitions = '<computeGalleryImageDefinitions>'
param computeGalleryName = '<computeGalleryName>'
param deploymentScriptManagedIdentityName = '<deploymentScriptManagedIdentityName>'
param deploymentScriptStorageAccountName = '<deploymentScriptStorageAccountName>'
param deploymentScriptSubnetName = '<deploymentScriptSubnetName>'
param deploymentsToPerform = 'Only image'
param imageContainerInstanceSubnetName = ''
param imageManagedIdentityName = '<imageManagedIdentityName>'
param imageSubnetName = '<imageSubnetName>'
param imageTemplateCustomizationSteps = [
  {
    name: 'Example script'
    scriptUri: '<scriptUri>'
    type: 'Shell'
  }
]
param imageTemplateResourceGroupName = '<imageTemplateResourceGroupName>'
param location = '<location>'
param resourceGroupName = '<resourceGroupName>'
param virtualNetworkName = '<virtualNetworkName>'
```

</details>
<p>

## Parameters

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`computeGalleryImageDefinitionName`](#parameter-computegalleryimagedefinitionname) | string | The name of Image Definition of the Azure Compute Gallery to host the new image version. |
| [`imageTemplateImageSource`](#parameter-imagetemplateimagesource) | object | The image source to use for the Image Template. |

**Conditional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`computeGalleryImageDefinitions`](#parameter-computegalleryimagedefinitions) | array | The Image Definitions to create in the Azure Compute Gallery. Required when creating a gallery. Required if existingComputeGalleryResourceId is not provided. |
| [`computeGalleryName`](#parameter-computegalleryname) | string | The name of the Azure Compute Gallery. Required if existingComputeGalleryResourceId is not provided. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`assetsStorageAccountContainerName`](#parameter-assetsstorageaccountcontainername) | string | The name of container in the Storage Account. |
| [`assetsStorageAccountContainerRoleAssignmentsOverride`](#parameter-assetsstorageaccountcontainerroleassignmentsoverride) | array | An override for the role assignments applied to the assets storage account container. By default, the module assigns "Storage Blob Data Contributor" to the deployment script managed identity and "Storage Blob Data Reader" to the image managed identity. Provide an empty array to skip role assignments entirely. |
| [`assetsStorageAccountName`](#parameter-assetsstorageaccountname) | string | The name of the storage account. Only needed if you want to upload scripts to be used during image baking. |
| [`assetsStorageAccountSkuName`](#parameter-assetsstorageaccountskuname) | string | The SKU of the assets storage account. Ignored when an existing assets storage account is provided. |
| [`computeGalleryRoleAssignmentsOverride`](#parameter-computegalleryroleassignmentsoverride) | array | An override for the role assignments applied to the Azure Compute Gallery. By default, the module assigns the "Contributor" role to the image managed identity. Provide an empty array to skip role assignments entirely. |
| [`deploymentScriptManagedIdentityName`](#parameter-deploymentscriptmanagedidentityname) | string | The name of the Managed Identity used by deployment scripts. |
| [`deploymentScriptStorageAccountName`](#parameter-deploymentscriptstorageaccountname) | string | The name of the storage account to be used by deployment scripts. Required to use them with private networking. |
| [`deploymentScriptStorageAccountRoleAssignmentsOverride`](#parameter-deploymentscriptstorageaccountroleassignmentsoverride) | array | An override for the role assignments applied to the deployment script storage account. By default, the module assigns "Storage File Data Privileged Contributor" to the deployment script managed identity. Provide an empty array to skip role assignments entirely. |
| [`deploymentScriptStorageAccountSkuName`](#parameter-deploymentscriptstorageaccountskuname) | string | The SKU of the deployment script storage account. Ignored when an existing deployment script storage account is provided. |
| [`deploymentScriptSubnetName`](#parameter-deploymentscriptsubnetname) | string | The name of the Image Template Virtual Network Subnet to create. |
| [`deploymentsToPerform`](#parameter-deploymentstoperform) | string | A parameter to control which deployments should be executed. |
| [`enableTelemetry`](#parameter-enabletelemetry) | bool | Enable/Disable usage telemetry for module. |
| [`existingAssetsStorageAccountResourceId`](#parameter-existingassetsstorageaccountresourceid) | string | The resource ID of an existing assets storage account. Takes precedence over assetsStorageAccountName. The container, networking, and role assignments must already be configured. |
| [`existingComputeGalleryResourceId`](#parameter-existingcomputegalleryresourceid) | string | The resource ID of an existing Azure Compute Gallery. Takes precedence over computeGalleryName. Image definitions and role assignments must already be configured. |
| [`existingDeploymentScriptManagedIdentityResourceId`](#parameter-existingdeploymentscriptmanagedidentityresourceid) | string | The resource ID of an existing managed identity for deployment scripts. Takes precedence over deploymentScriptManagedIdentityName. |
| [`existingDeploymentScriptStorageAccountResourceId`](#parameter-existingdeploymentscriptstorageaccountresourceid) | string | The resource ID of an existing deployment script storage account. Takes precedence over deploymentScriptStorageAccountName. Networking, shared key access, and role assignments must already be configured. |
| [`existingImageManagedIdentityResourceId`](#parameter-existingimagemanagedidentityresourceid) | string | The resource ID of an existing managed identity for Azure Image Builder. Takes precedence over imageManagedIdentityName. |
| [`existingImageTemplateResourceGroupResourceId`](#parameter-existingimagetemplateresourcegroupresourceid) | string | The resource ID of an existing image build resource group. Takes precedence over imageTemplateResourceGroupName. The resource group and its role assignments are not modified. |
| [`existingResourceGroupResourceId`](#parameter-existingresourcegroupresourceid) | string | The resource ID of an existing resource group to host the module resources. Takes precedence over resourceGroupName. The resource group is not modified. |
| [`existingVirtualNetworkResourceId`](#parameter-existingvirtualnetworkresourceid) | string | The resource ID of an existing virtual network. Takes precedence over virtualNetworkName. Subnets, delegations, service endpoints, and role assignments must already be configured. |
| [`imagecontainerInstanceSubnetAddressPrefix`](#parameter-imagecontainerinstancesubnetaddressprefix) | string | The address space of the Virtual Network Subnet used by the Azure Container Instances for isolated builds. Only relevant if `imageContainerInstanceSubnetName` is not empty. |
| [`imageContainerInstanceSubnetName`](#parameter-imagecontainerinstancesubnetname) | string | The name of the Virtual Network Subnet to create and use for Azure Container Instances for isolated builds. For more information please refer to [docs](https://learn.microsoft.com/en-us/azure/virtual-machines/security-isolated-image-builds-image-builder#bring-your-own-build-vm-subnet-and-bring-your-own-aci-subnet). |
| [`imageManagedIdentityName`](#parameter-imagemanagedidentityname) | string | The name of the Managed Identity used by the Azure Image Builder. |
| [`imageSubnetName`](#parameter-imagesubnetname) | string | The name of the Image Template Virtual Network Subnet to create. |
| [`imageTemplateCustomizationSteps`](#parameter-imagetemplatecustomizationsteps) | array | The customization steps to use for the Image Template. |
| [`imageTemplateDeploymentScriptName`](#parameter-imagetemplatedeploymentscriptname) | string | The name of the Deployment Script to trigger the image template baking. |
| [`imageTemplateName`](#parameter-imagetemplatename) | string | The name of the Image Template. |
| [`imageTemplateResourceGroupName`](#parameter-imagetemplateresourcegroupname) | string | The name of the Resource Group to deploy the Image Template resources into. |
| [`imageTemplateResourceGroupRoleAssignmentsOverride`](#parameter-imagetemplateresourcegrouproleassignmentsoverride) | array | An override for the role assignments applied to the image template build resource group. By default, the module assigns the "Contributor" role to the image managed identity. Provide an empty array to skip role assignments entirely. |
| [`imageTemplateRoleAssignmentsOverride`](#parameter-imagetemplateroleassignmentsoverride) | array | An override for the role assignments applied to the image template resource. By default, the module assigns the "Contributor" role to the deployment script managed identity. Use this parameter if you need to apply custom role assignments. Provide an empty array to skip role assignments entirely. |
| [`imageTemplateVmSize`](#parameter-imagetemplatevmsize) | string | The VM size to use for the Image Template during its build process. |
| [`location`](#parameter-location) | string | The location to deploy into. |
| [`resourceGroupName`](#parameter-resourcegroupname) | string | The name of the Resource Group. |
| [`storageAccountFilesToUpload`](#parameter-storageaccountfilestoupload) | array | The files to upload to the Assets Storage Account. Note, the file you're uploading should not contain emojis as they may cause problems when loaded into the environment of the uploading deployment script. |
| [`storageDeploymentScriptName`](#parameter-storagedeploymentscriptname) | string | The name of the Deployment Script to upload files to the assets storage account. |
| [`virtualNetworkAddressPrefix`](#parameter-virtualnetworkaddressprefix) | string | The address space of the Virtual Network. |
| [`virtualNetworkDeploymentScriptSubnetAddressPrefix`](#parameter-virtualnetworkdeploymentscriptsubnetaddressprefix) | string | The address space of the Virtual Network Subnet used by the deployment script. |
| [`virtualNetworkName`](#parameter-virtualnetworkname) | string | The name of the Virtual Network. |
| [`virtualNetworkRoleAssignmentsOverride`](#parameter-virtualnetworkroleassignmentsoverride) | array | An override for the role assignments applied to the Virtual Network. By default, the module assigns the "Network Contributor" role to the image managed identity. Provide an empty array to skip role assignments entirely. |
| [`virtualNetworkSubnetAddressPrefix`](#parameter-virtualnetworksubnetaddressprefix) | string | The address space of the Virtual Network Subnet. |
| [`waitDeploymentScriptName`](#parameter-waitdeploymentscriptname) | string | The name of the Deployment Script to wait for for the image baking to conclude. |
| [`waitForImageBuild`](#parameter-waitforimagebuild) | bool | A parameter to control if the deployment should wait for the image build to complete. |
| [`waitForImageBuildTimeout`](#parameter-waitforimagebuildtimeout) | string | A parameter to control the timeout of the deployment script waiting for the image build. |

**Generated parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`baseTime`](#parameter-basetime) | string | Do not provide a value! This date value is used to generate a SAS token to access the modules. |

### Parameter: `computeGalleryImageDefinitionName`

The name of Image Definition of the Azure Compute Gallery to host the new image version.

- Required: Yes
- Type: string

### Parameter: `imageTemplateImageSource`

The image source to use for the Image Template.

- Required: Yes
- Type: object

### Parameter: `computeGalleryImageDefinitions`

The Image Definitions to create in the Azure Compute Gallery. Required when creating a gallery. Required if existingComputeGalleryResourceId is not provided.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`identifier`](#parameter-computegalleryimagedefinitionsidentifier) | object | This is the gallery image definition identifier. |
| [`name`](#parameter-computegalleryimagedefinitionsname) | string | Name of the image definition. |
| [`osState`](#parameter-computegalleryimagedefinitionsosstate) | string | This property allows the user to specify the state of the OS of the image. |
| [`osType`](#parameter-computegalleryimagedefinitionsostype) | string | This property allows you to specify the type of the OS that is included in the disk when creating a VM from a managed image. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`allowUpdateImage`](#parameter-computegalleryimagedefinitionsallowupdateimage) | bool | Must be set to true if the gallery image features are being updated. |
| [`architecture`](#parameter-computegalleryimagedefinitionsarchitecture) | string | The architecture of the image. Applicable to OS disks only. |
| [`description`](#parameter-computegalleryimagedefinitionsdescription) | string | The description of this gallery image definition resource. This property is updatable. |
| [`diskControllerType`](#parameter-computegalleryimagedefinitionsdiskcontrollertype) | string | The disk controllers that an OS disk supports. |
| [`endOfLife`](#parameter-computegalleryimagedefinitionsendoflife) | string | The end of life date of the gallery image definition. This property can be used for decommissioning purposes. This property is updatable. |
| [`eula`](#parameter-computegalleryimagedefinitionseula) | string | The Eula agreement for the gallery image definition. |
| [`excludedDiskTypes`](#parameter-computegalleryimagedefinitionsexcludeddisktypes) | array | Describes the disallowed disk types. |
| [`hyperVGeneration`](#parameter-computegalleryimagedefinitionshypervgeneration) | string | The hypervisor generation of the Virtual Machine. If this value is not specified, then it is determined by the securityType parameter. If the securityType parameter is specified, then the value of hyperVGeneration will be V2, else V1. |
| [`isAcceleratedNetworkSupported`](#parameter-computegalleryimagedefinitionsisacceleratednetworksupported) | bool | Specify if the image supports accelerated networking. Defaults to true. |
| [`isHibernateSupported`](#parameter-computegalleryimagedefinitionsishibernatesupported) | bool | Specify if the image supports hibernation. |
| [`memory`](#parameter-computegalleryimagedefinitionsmemory) | object | Describes the resource range (1-4000 GB RAM). Defaults to min=4, max=16. |
| [`privacyStatementUri`](#parameter-computegalleryimagedefinitionsprivacystatementuri) | string | The privacy statement uri. |
| [`purchasePlan`](#parameter-computegalleryimagedefinitionspurchaseplan) | object | Describes the gallery image definition purchase plan. This is used by marketplace images. |
| [`releaseNoteUri`](#parameter-computegalleryimagedefinitionsreleasenoteuri) | string | The release note uri. Has to be a valid URL. |
| [`securityType`](#parameter-computegalleryimagedefinitionssecuritytype) | string | The security type of the image. Requires a hyperVGeneration V2. Note, if storing images for e.g., DevBoxes, 'TrustedLaunch' is required. |
| [`tags`](#parameter-computegalleryimagedefinitionstags) | object | Tags for all the image. |
| [`vCPUs`](#parameter-computegalleryimagedefinitionsvcpus) | object | Describes the resource range (1-128 CPU cores). Defaults to min=1, max=4. |

### Parameter: `computeGalleryImageDefinitions.identifier`

This is the gallery image definition identifier.

- Required: Yes
- Type: object

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`offer`](#parameter-computegalleryimagedefinitionsidentifieroffer) | string | The name of the gallery image definition offer. |
| [`publisher`](#parameter-computegalleryimagedefinitionsidentifierpublisher) | string | The name of the gallery image definition publisher. |
| [`sku`](#parameter-computegalleryimagedefinitionsidentifiersku) | string | The name of the gallery image definition SKU. |

### Parameter: `computeGalleryImageDefinitions.identifier.offer`

The name of the gallery image definition offer.

- Required: Yes
- Type: string

### Parameter: `computeGalleryImageDefinitions.identifier.publisher`

The name of the gallery image definition publisher.

- Required: Yes
- Type: string

### Parameter: `computeGalleryImageDefinitions.identifier.sku`

The name of the gallery image definition SKU.

- Required: Yes
- Type: string

### Parameter: `computeGalleryImageDefinitions.name`

Name of the image definition.

- Required: Yes
- Type: string

### Parameter: `computeGalleryImageDefinitions.osState`

This property allows the user to specify the state of the OS of the image.

- Required: Yes
- Type: string
- Allowed:
  ```Bicep
  [
    'Generalized'
    'Specialized'
  ]
  ```

### Parameter: `computeGalleryImageDefinitions.osType`

This property allows you to specify the type of the OS that is included in the disk when creating a VM from a managed image.

- Required: Yes
- Type: string
- Allowed:
  ```Bicep
  [
    'Linux'
    'Windows'
  ]
  ```

### Parameter: `computeGalleryImageDefinitions.allowUpdateImage`

Must be set to true if the gallery image features are being updated.

- Required: No
- Type: bool

### Parameter: `computeGalleryImageDefinitions.architecture`

The architecture of the image. Applicable to OS disks only.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Arm64'
    'x64'
  ]
  ```

### Parameter: `computeGalleryImageDefinitions.description`

The description of this gallery image definition resource. This property is updatable.

- Required: No
- Type: string

### Parameter: `computeGalleryImageDefinitions.diskControllerType`

The disk controllers that an OS disk supports.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'NVMe, SCSI'
    'SCSI'
    'SCSI, NVMe'
  ]
  ```

### Parameter: `computeGalleryImageDefinitions.endOfLife`

The end of life date of the gallery image definition. This property can be used for decommissioning purposes. This property is updatable.

- Required: No
- Type: string

### Parameter: `computeGalleryImageDefinitions.eula`

The Eula agreement for the gallery image definition.

- Required: No
- Type: string

### Parameter: `computeGalleryImageDefinitions.excludedDiskTypes`

Describes the disallowed disk types.

- Required: No
- Type: array

### Parameter: `computeGalleryImageDefinitions.hyperVGeneration`

The hypervisor generation of the Virtual Machine. If this value is not specified, then it is determined by the securityType parameter. If the securityType parameter is specified, then the value of hyperVGeneration will be V2, else V1.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'V1'
    'V2'
  ]
  ```

### Parameter: `computeGalleryImageDefinitions.isAcceleratedNetworkSupported`

Specify if the image supports accelerated networking. Defaults to true.

- Required: No
- Type: bool

### Parameter: `computeGalleryImageDefinitions.isHibernateSupported`

Specify if the image supports hibernation.

- Required: No
- Type: bool

### Parameter: `computeGalleryImageDefinitions.memory`

Describes the resource range (1-4000 GB RAM). Defaults to min=4, max=16.

- Required: No
- Type: object

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`max`](#parameter-computegalleryimagedefinitionsmemorymax) | int | The minimum number of the resource. |
| [`min`](#parameter-computegalleryimagedefinitionsmemorymin) | int | The minimum number of the resource. |

### Parameter: `computeGalleryImageDefinitions.memory.max`

The minimum number of the resource.

- Required: No
- Type: int

### Parameter: `computeGalleryImageDefinitions.memory.min`

The minimum number of the resource.

- Required: No
- Type: int
- MinValue: 1

### Parameter: `computeGalleryImageDefinitions.privacyStatementUri`

The privacy statement uri.

- Required: No
- Type: string

### Parameter: `computeGalleryImageDefinitions.purchasePlan`

Describes the gallery image definition purchase plan. This is used by marketplace images.

- Required: No
- Type: object

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`name`](#parameter-computegalleryimagedefinitionspurchaseplanname) | string | The plan ID. |
| [`product`](#parameter-computegalleryimagedefinitionspurchaseplanproduct) | string | The product ID. |
| [`publisher`](#parameter-computegalleryimagedefinitionspurchaseplanpublisher) | string | The publisher ID. |

### Parameter: `computeGalleryImageDefinitions.purchasePlan.name`

The plan ID.

- Required: Yes
- Type: string

### Parameter: `computeGalleryImageDefinitions.purchasePlan.product`

The product ID.

- Required: Yes
- Type: string

### Parameter: `computeGalleryImageDefinitions.purchasePlan.publisher`

The publisher ID.

- Required: Yes
- Type: string

### Parameter: `computeGalleryImageDefinitions.releaseNoteUri`

The release note uri. Has to be a valid URL.

- Required: No
- Type: string

### Parameter: `computeGalleryImageDefinitions.securityType`

The security type of the image. Requires a hyperVGeneration V2. Note, if storing images for e.g., DevBoxes, 'TrustedLaunch' is required.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'ConfidentialVM'
    'ConfidentialVMSupported'
    'Standard'
    'TrustedLaunch'
    'TrustedLaunchAndConfidentialVmSupported'
    'TrustedLaunchSupported'
  ]
  ```

### Parameter: `computeGalleryImageDefinitions.tags`

Tags for all the image.

- Required: No
- Type: object

### Parameter: `computeGalleryImageDefinitions.vCPUs`

Describes the resource range (1-128 CPU cores). Defaults to min=1, max=4.

- Required: No
- Type: object

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`max`](#parameter-computegalleryimagedefinitionsvcpusmax) | int | The minimum number of the resource. |
| [`min`](#parameter-computegalleryimagedefinitionsvcpusmin) | int | The minimum number of the resource. |

### Parameter: `computeGalleryImageDefinitions.vCPUs.max`

The minimum number of the resource.

- Required: No
- Type: int

### Parameter: `computeGalleryImageDefinitions.vCPUs.min`

The minimum number of the resource.

- Required: No
- Type: int
- MinValue: 1

### Parameter: `computeGalleryName`

The name of the Azure Compute Gallery. Required if existingComputeGalleryResourceId is not provided.

- Required: No
- Type: string

### Parameter: `assetsStorageAccountContainerName`

The name of container in the Storage Account.

- Required: No
- Type: string
- Default: `'aibscripts'`

### Parameter: `assetsStorageAccountContainerRoleAssignmentsOverride`

An override for the role assignments applied to the assets storage account container. By default, the module assigns "Storage Blob Data Contributor" to the deployment script managed identity and "Storage Blob Data Reader" to the image managed identity. Provide an empty array to skip role assignments entirely.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`principalId`](#parameter-assetsstorageaccountcontainerroleassignmentsoverrideprincipalid) | string | The principal ID of the principal (user/group/identity) to assign the role to. |
| [`roleDefinitionIdOrName`](#parameter-assetsstorageaccountcontainerroleassignmentsoverrideroledefinitionidorname) | string | The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`condition`](#parameter-assetsstorageaccountcontainerroleassignmentsoverridecondition) | string | The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container". |
| [`conditionVersion`](#parameter-assetsstorageaccountcontainerroleassignmentsoverrideconditionversion) | string | Version of the condition. |
| [`delegatedManagedIdentityResourceId`](#parameter-assetsstorageaccountcontainerroleassignmentsoverridedelegatedmanagedidentityresourceid) | string | The Resource Id of the delegated managed identity resource. |
| [`description`](#parameter-assetsstorageaccountcontainerroleassignmentsoverridedescription) | string | The description of the role assignment. |
| [`name`](#parameter-assetsstorageaccountcontainerroleassignmentsoverridename) | string | The name (as GUID) of the role assignment. If not provided, a GUID will be generated. |
| [`principalType`](#parameter-assetsstorageaccountcontainerroleassignmentsoverrideprincipaltype) | string | The principal type of the assigned principal ID. |

### Parameter: `assetsStorageAccountContainerRoleAssignmentsOverride.principalId`

The principal ID of the principal (user/group/identity) to assign the role to.

- Required: Yes
- Type: string

### Parameter: `assetsStorageAccountContainerRoleAssignmentsOverride.roleDefinitionIdOrName`

The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'.

- Required: Yes
- Type: string

### Parameter: `assetsStorageAccountContainerRoleAssignmentsOverride.condition`

The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container".

- Required: No
- Type: string

### Parameter: `assetsStorageAccountContainerRoleAssignmentsOverride.conditionVersion`

Version of the condition.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    '2.0'
  ]
  ```

### Parameter: `assetsStorageAccountContainerRoleAssignmentsOverride.delegatedManagedIdentityResourceId`

The Resource Id of the delegated managed identity resource.

- Required: No
- Type: string

### Parameter: `assetsStorageAccountContainerRoleAssignmentsOverride.description`

The description of the role assignment.

- Required: No
- Type: string

### Parameter: `assetsStorageAccountContainerRoleAssignmentsOverride.name`

The name (as GUID) of the role assignment. If not provided, a GUID will be generated.

- Required: No
- Type: string

### Parameter: `assetsStorageAccountContainerRoleAssignmentsOverride.principalType`

The principal type of the assigned principal ID.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Device'
    'ForeignGroup'
    'Group'
    'ServicePrincipal'
    'User'
  ]
  ```

### Parameter: `assetsStorageAccountName`

The name of the storage account. Only needed if you want to upload scripts to be used during image baking.

- Required: Yes
- Type: string

### Parameter: `assetsStorageAccountSkuName`

The SKU of the assets storage account. Ignored when an existing assets storage account is provided.

- Required: No
- Type: string
- Default: `'Standard_LRS'`

### Parameter: `computeGalleryRoleAssignmentsOverride`

An override for the role assignments applied to the Azure Compute Gallery. By default, the module assigns the "Contributor" role to the image managed identity. Provide an empty array to skip role assignments entirely.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`principalId`](#parameter-computegalleryroleassignmentsoverrideprincipalid) | string | The principal ID of the principal (user/group/identity) to assign the role to. |
| [`roleDefinitionIdOrName`](#parameter-computegalleryroleassignmentsoverrideroledefinitionidorname) | string | The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`condition`](#parameter-computegalleryroleassignmentsoverridecondition) | string | The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container". |
| [`conditionVersion`](#parameter-computegalleryroleassignmentsoverrideconditionversion) | string | Version of the condition. |
| [`delegatedManagedIdentityResourceId`](#parameter-computegalleryroleassignmentsoverridedelegatedmanagedidentityresourceid) | string | The Resource Id of the delegated managed identity resource. |
| [`description`](#parameter-computegalleryroleassignmentsoverridedescription) | string | The description of the role assignment. |
| [`name`](#parameter-computegalleryroleassignmentsoverridename) | string | The name (as GUID) of the role assignment. If not provided, a GUID will be generated. |
| [`principalType`](#parameter-computegalleryroleassignmentsoverrideprincipaltype) | string | The principal type of the assigned principal ID. |

### Parameter: `computeGalleryRoleAssignmentsOverride.principalId`

The principal ID of the principal (user/group/identity) to assign the role to.

- Required: Yes
- Type: string

### Parameter: `computeGalleryRoleAssignmentsOverride.roleDefinitionIdOrName`

The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'.

- Required: Yes
- Type: string

### Parameter: `computeGalleryRoleAssignmentsOverride.condition`

The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container".

- Required: No
- Type: string

### Parameter: `computeGalleryRoleAssignmentsOverride.conditionVersion`

Version of the condition.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    '2.0'
  ]
  ```

### Parameter: `computeGalleryRoleAssignmentsOverride.delegatedManagedIdentityResourceId`

The Resource Id of the delegated managed identity resource.

- Required: No
- Type: string

### Parameter: `computeGalleryRoleAssignmentsOverride.description`

The description of the role assignment.

- Required: No
- Type: string

### Parameter: `computeGalleryRoleAssignmentsOverride.name`

The name (as GUID) of the role assignment. If not provided, a GUID will be generated.

- Required: No
- Type: string

### Parameter: `computeGalleryRoleAssignmentsOverride.principalType`

The principal type of the assigned principal ID.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Device'
    'ForeignGroup'
    'Group'
    'ServicePrincipal'
    'User'
  ]
  ```

### Parameter: `deploymentScriptManagedIdentityName`

The name of the Managed Identity used by deployment scripts.

- Required: No
- Type: string
- Default: `[if(not(empty(parameters('existingDeploymentScriptManagedIdentityResourceId'))), last(split(parameters('existingDeploymentScriptManagedIdentityResourceId'), '/')), 'msi-ds')]`

### Parameter: `deploymentScriptStorageAccountName`

The name of the storage account to be used by deployment scripts. Required to use them with private networking.

- Required: No
- Type: string

### Parameter: `deploymentScriptStorageAccountRoleAssignmentsOverride`

An override for the role assignments applied to the deployment script storage account. By default, the module assigns "Storage File Data Privileged Contributor" to the deployment script managed identity. Provide an empty array to skip role assignments entirely.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`principalId`](#parameter-deploymentscriptstorageaccountroleassignmentsoverrideprincipalid) | string | The principal ID of the principal (user/group/identity) to assign the role to. |
| [`roleDefinitionIdOrName`](#parameter-deploymentscriptstorageaccountroleassignmentsoverrideroledefinitionidorname) | string | The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`condition`](#parameter-deploymentscriptstorageaccountroleassignmentsoverridecondition) | string | The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container". |
| [`conditionVersion`](#parameter-deploymentscriptstorageaccountroleassignmentsoverrideconditionversion) | string | Version of the condition. |
| [`delegatedManagedIdentityResourceId`](#parameter-deploymentscriptstorageaccountroleassignmentsoverridedelegatedmanagedidentityresourceid) | string | The Resource Id of the delegated managed identity resource. |
| [`description`](#parameter-deploymentscriptstorageaccountroleassignmentsoverridedescription) | string | The description of the role assignment. |
| [`name`](#parameter-deploymentscriptstorageaccountroleassignmentsoverridename) | string | The name (as GUID) of the role assignment. If not provided, a GUID will be generated. |
| [`principalType`](#parameter-deploymentscriptstorageaccountroleassignmentsoverrideprincipaltype) | string | The principal type of the assigned principal ID. |

### Parameter: `deploymentScriptStorageAccountRoleAssignmentsOverride.principalId`

The principal ID of the principal (user/group/identity) to assign the role to.

- Required: Yes
- Type: string

### Parameter: `deploymentScriptStorageAccountRoleAssignmentsOverride.roleDefinitionIdOrName`

The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'.

- Required: Yes
- Type: string

### Parameter: `deploymentScriptStorageAccountRoleAssignmentsOverride.condition`

The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container".

- Required: No
- Type: string

### Parameter: `deploymentScriptStorageAccountRoleAssignmentsOverride.conditionVersion`

Version of the condition.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    '2.0'
  ]
  ```

### Parameter: `deploymentScriptStorageAccountRoleAssignmentsOverride.delegatedManagedIdentityResourceId`

The Resource Id of the delegated managed identity resource.

- Required: No
- Type: string

### Parameter: `deploymentScriptStorageAccountRoleAssignmentsOverride.description`

The description of the role assignment.

- Required: No
- Type: string

### Parameter: `deploymentScriptStorageAccountRoleAssignmentsOverride.name`

The name (as GUID) of the role assignment. If not provided, a GUID will be generated.

- Required: No
- Type: string

### Parameter: `deploymentScriptStorageAccountRoleAssignmentsOverride.principalType`

The principal type of the assigned principal ID.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Device'
    'ForeignGroup'
    'Group'
    'ServicePrincipal'
    'User'
  ]
  ```

### Parameter: `deploymentScriptStorageAccountSkuName`

The SKU of the deployment script storage account. Ignored when an existing deployment script storage account is provided.

- Required: No
- Type: string
- Default: `'Standard_LRS'`

### Parameter: `deploymentScriptSubnetName`

The name of the Image Template Virtual Network Subnet to create.

- Required: No
- Type: string
- Default: `'subnet-ds'`

### Parameter: `deploymentsToPerform`

A parameter to control which deployments should be executed.

- Required: No
- Type: string
- Default: `'Only assets & image'`
- Allowed:
  ```Bicep
  [
    'All'
    'Only assets & image'
    'Only base'
    'Only image'
  ]
  ```

### Parameter: `enableTelemetry`

Enable/Disable usage telemetry for module.

- Required: No
- Type: bool
- Default: `True`

### Parameter: `existingAssetsStorageAccountResourceId`

The resource ID of an existing assets storage account. Takes precedence over assetsStorageAccountName. The container, networking, and role assignments must already be configured.

- Required: No
- Type: string

### Parameter: `existingComputeGalleryResourceId`

The resource ID of an existing Azure Compute Gallery. Takes precedence over computeGalleryName. Image definitions and role assignments must already be configured.

- Required: No
- Type: string

### Parameter: `existingDeploymentScriptManagedIdentityResourceId`

The resource ID of an existing managed identity for deployment scripts. Takes precedence over deploymentScriptManagedIdentityName.

- Required: No
- Type: string

### Parameter: `existingDeploymentScriptStorageAccountResourceId`

The resource ID of an existing deployment script storage account. Takes precedence over deploymentScriptStorageAccountName. Networking, shared key access, and role assignments must already be configured.

- Required: No
- Type: string

### Parameter: `existingImageManagedIdentityResourceId`

The resource ID of an existing managed identity for Azure Image Builder. Takes precedence over imageManagedIdentityName.

- Required: No
- Type: string

### Parameter: `existingImageTemplateResourceGroupResourceId`

The resource ID of an existing image build resource group. Takes precedence over imageTemplateResourceGroupName. The resource group and its role assignments are not modified.

- Required: No
- Type: string

### Parameter: `existingResourceGroupResourceId`

The resource ID of an existing resource group to host the module resources. Takes precedence over resourceGroupName. The resource group is not modified.

- Required: No
- Type: string

### Parameter: `existingVirtualNetworkResourceId`

The resource ID of an existing virtual network. Takes precedence over virtualNetworkName. Subnets, delegations, service endpoints, and role assignments must already be configured.

- Required: No
- Type: string

### Parameter: `imagecontainerInstanceSubnetAddressPrefix`

The address space of the Virtual Network Subnet used by the Azure Container Instances for isolated builds. Only relevant if `imageContainerInstanceSubnetName` is not empty.

- Required: No
- Type: string
- Default: `[cidrSubnet(parameters('virtualNetworkAddressPrefix'), 24, 2)]`

### Parameter: `imageContainerInstanceSubnetName`

The name of the Virtual Network Subnet to create and use for Azure Container Instances for isolated builds. For more information please refer to [docs](https://learn.microsoft.com/en-us/azure/virtual-machines/security-isolated-image-builds-image-builder#bring-your-own-build-vm-subnet-and-bring-your-own-aci-subnet).

- Required: No
- Type: string
- Default: `'subnet-it-container'`

### Parameter: `imageManagedIdentityName`

The name of the Managed Identity used by the Azure Image Builder.

- Required: No
- Type: string
- Default: `'msi-aib'`

### Parameter: `imageSubnetName`

The name of the Image Template Virtual Network Subnet to create.

- Required: No
- Type: string
- Default: `'subnet-it'`

### Parameter: `imageTemplateCustomizationSteps`

The customization steps to use for the Image Template.

- Required: No
- Type: array

### Parameter: `imageTemplateDeploymentScriptName`

The name of the Deployment Script to trigger the image template baking.

- Required: No
- Type: string
- Default: `'ds-triggerBuild-imageTemplate'`

### Parameter: `imageTemplateName`

The name of the Image Template.

- Required: No
- Type: string
- Default: `'it-aib'`

### Parameter: `imageTemplateResourceGroupName`

The name of the Resource Group to deploy the Image Template resources into.

- Required: No
- Type: string
- Default: `[format('{0}-image-build', last(split(coalesce(parameters('existingResourceGroupResourceId'), parameters('resourceGroupName')), '/')))]`

### Parameter: `imageTemplateResourceGroupRoleAssignmentsOverride`

An override for the role assignments applied to the image template build resource group. By default, the module assigns the "Contributor" role to the image managed identity. Provide an empty array to skip role assignments entirely.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`principalId`](#parameter-imagetemplateresourcegrouproleassignmentsoverrideprincipalid) | string | The principal ID of the principal (user/group/identity) to assign the role to. |
| [`roleDefinitionIdOrName`](#parameter-imagetemplateresourcegrouproleassignmentsoverrideroledefinitionidorname) | string | The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`condition`](#parameter-imagetemplateresourcegrouproleassignmentsoverridecondition) | string | The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container". |
| [`conditionVersion`](#parameter-imagetemplateresourcegrouproleassignmentsoverrideconditionversion) | string | Version of the condition. |
| [`delegatedManagedIdentityResourceId`](#parameter-imagetemplateresourcegrouproleassignmentsoverridedelegatedmanagedidentityresourceid) | string | The Resource Id of the delegated managed identity resource. |
| [`description`](#parameter-imagetemplateresourcegrouproleassignmentsoverridedescription) | string | The description of the role assignment. |
| [`name`](#parameter-imagetemplateresourcegrouproleassignmentsoverridename) | string | The name (as GUID) of the role assignment. If not provided, a GUID will be generated. |
| [`principalType`](#parameter-imagetemplateresourcegrouproleassignmentsoverrideprincipaltype) | string | The principal type of the assigned principal ID. |

### Parameter: `imageTemplateResourceGroupRoleAssignmentsOverride.principalId`

The principal ID of the principal (user/group/identity) to assign the role to.

- Required: Yes
- Type: string

### Parameter: `imageTemplateResourceGroupRoleAssignmentsOverride.roleDefinitionIdOrName`

The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'.

- Required: Yes
- Type: string

### Parameter: `imageTemplateResourceGroupRoleAssignmentsOverride.condition`

The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container".

- Required: No
- Type: string

### Parameter: `imageTemplateResourceGroupRoleAssignmentsOverride.conditionVersion`

Version of the condition.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    '2.0'
  ]
  ```

### Parameter: `imageTemplateResourceGroupRoleAssignmentsOverride.delegatedManagedIdentityResourceId`

The Resource Id of the delegated managed identity resource.

- Required: No
- Type: string

### Parameter: `imageTemplateResourceGroupRoleAssignmentsOverride.description`

The description of the role assignment.

- Required: No
- Type: string

### Parameter: `imageTemplateResourceGroupRoleAssignmentsOverride.name`

The name (as GUID) of the role assignment. If not provided, a GUID will be generated.

- Required: No
- Type: string

### Parameter: `imageTemplateResourceGroupRoleAssignmentsOverride.principalType`

The principal type of the assigned principal ID.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Device'
    'ForeignGroup'
    'Group'
    'ServicePrincipal'
    'User'
  ]
  ```

### Parameter: `imageTemplateRoleAssignmentsOverride`

An override for the role assignments applied to the image template resource. By default, the module assigns the "Contributor" role to the deployment script managed identity. Use this parameter if you need to apply custom role assignments. Provide an empty array to skip role assignments entirely.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`principalId`](#parameter-imagetemplateroleassignmentsoverrideprincipalid) | string | The principal ID of the principal (user/group/identity) to assign the role to. |
| [`roleDefinitionIdOrName`](#parameter-imagetemplateroleassignmentsoverrideroledefinitionidorname) | string | The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`condition`](#parameter-imagetemplateroleassignmentsoverridecondition) | string | The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container". |
| [`conditionVersion`](#parameter-imagetemplateroleassignmentsoverrideconditionversion) | string | Version of the condition. |
| [`delegatedManagedIdentityResourceId`](#parameter-imagetemplateroleassignmentsoverridedelegatedmanagedidentityresourceid) | string | The Resource Id of the delegated managed identity resource. |
| [`description`](#parameter-imagetemplateroleassignmentsoverridedescription) | string | The description of the role assignment. |
| [`name`](#parameter-imagetemplateroleassignmentsoverridename) | string | The name (as GUID) of the role assignment. If not provided, a GUID will be generated. |
| [`principalType`](#parameter-imagetemplateroleassignmentsoverrideprincipaltype) | string | The principal type of the assigned principal ID. |

### Parameter: `imageTemplateRoleAssignmentsOverride.principalId`

The principal ID of the principal (user/group/identity) to assign the role to.

- Required: Yes
- Type: string

### Parameter: `imageTemplateRoleAssignmentsOverride.roleDefinitionIdOrName`

The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'.

- Required: Yes
- Type: string

### Parameter: `imageTemplateRoleAssignmentsOverride.condition`

The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container".

- Required: No
- Type: string

### Parameter: `imageTemplateRoleAssignmentsOverride.conditionVersion`

Version of the condition.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    '2.0'
  ]
  ```

### Parameter: `imageTemplateRoleAssignmentsOverride.delegatedManagedIdentityResourceId`

The Resource Id of the delegated managed identity resource.

- Required: No
- Type: string

### Parameter: `imageTemplateRoleAssignmentsOverride.description`

The description of the role assignment.

- Required: No
- Type: string

### Parameter: `imageTemplateRoleAssignmentsOverride.name`

The name (as GUID) of the role assignment. If not provided, a GUID will be generated.

- Required: No
- Type: string

### Parameter: `imageTemplateRoleAssignmentsOverride.principalType`

The principal type of the assigned principal ID.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Device'
    'ForeignGroup'
    'Group'
    'ServicePrincipal'
    'User'
  ]
  ```

### Parameter: `imageTemplateVmSize`

The VM size to use for the Image Template during its build process.

- Required: No
- Type: string
- Default: `'Standard_D2s_v5'`

### Parameter: `location`

The location to deploy into.

- Required: No
- Type: string
- Default: `[deployment().location]`

### Parameter: `resourceGroupName`

The name of the Resource Group.

- Required: No
- Type: string
- Default: `[if(not(empty(parameters('existingResourceGroupResourceId'))), last(split(parameters('existingResourceGroupResourceId'), '/')), 'rg-ado-agents')]`

### Parameter: `storageAccountFilesToUpload`

The files to upload to the Assets Storage Account. Note, the file you're uploading should not contain emojis as they may cause problems when loaded into the environment of the uploading deployment script.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`name`](#parameter-storageaccountfilestouploadname) | string | The name of the environment variable. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`secureValue`](#parameter-storageaccountfilestouploadsecurevalue) | securestring | The value of the secure environment variable. |
| [`value`](#parameter-storageaccountfilestouploadvalue) | string | The value of the environment variable. |

### Parameter: `storageAccountFilesToUpload.name`

The name of the environment variable.

- Required: Yes
- Type: string

### Parameter: `storageAccountFilesToUpload.secureValue`

The value of the secure environment variable.

- Required: No
- Type: securestring

### Parameter: `storageAccountFilesToUpload.value`

The value of the environment variable.

- Required: No
- Type: string

### Parameter: `storageDeploymentScriptName`

The name of the Deployment Script to upload files to the assets storage account.

- Required: No
- Type: string
- Default: `'ds-triggerUpload-storage'`

### Parameter: `virtualNetworkAddressPrefix`

The address space of the Virtual Network.

- Required: No
- Type: string
- Default: `'10.0.0.0/16'`

### Parameter: `virtualNetworkDeploymentScriptSubnetAddressPrefix`

The address space of the Virtual Network Subnet used by the deployment script.

- Required: No
- Type: string
- Default: `[cidrSubnet(parameters('virtualNetworkAddressPrefix'), 24, 1)]`

### Parameter: `virtualNetworkName`

The name of the Virtual Network.

- Required: No
- Type: string
- Default: `[if(not(empty(parameters('existingVirtualNetworkResourceId'))), last(split(parameters('existingVirtualNetworkResourceId'), '/')), 'vnet-it')]`

### Parameter: `virtualNetworkRoleAssignmentsOverride`

An override for the role assignments applied to the Virtual Network. By default, the module assigns the "Network Contributor" role to the image managed identity. Provide an empty array to skip role assignments entirely.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`principalId`](#parameter-virtualnetworkroleassignmentsoverrideprincipalid) | string | The principal ID of the principal (user/group/identity) to assign the role to. |
| [`roleDefinitionIdOrName`](#parameter-virtualnetworkroleassignmentsoverrideroledefinitionidorname) | string | The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`condition`](#parameter-virtualnetworkroleassignmentsoverridecondition) | string | The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container". |
| [`conditionVersion`](#parameter-virtualnetworkroleassignmentsoverrideconditionversion) | string | Version of the condition. |
| [`delegatedManagedIdentityResourceId`](#parameter-virtualnetworkroleassignmentsoverridedelegatedmanagedidentityresourceid) | string | The Resource Id of the delegated managed identity resource. |
| [`description`](#parameter-virtualnetworkroleassignmentsoverridedescription) | string | The description of the role assignment. |
| [`name`](#parameter-virtualnetworkroleassignmentsoverridename) | string | The name (as GUID) of the role assignment. If not provided, a GUID will be generated. |
| [`principalType`](#parameter-virtualnetworkroleassignmentsoverrideprincipaltype) | string | The principal type of the assigned principal ID. |

### Parameter: `virtualNetworkRoleAssignmentsOverride.principalId`

The principal ID of the principal (user/group/identity) to assign the role to.

- Required: Yes
- Type: string

### Parameter: `virtualNetworkRoleAssignmentsOverride.roleDefinitionIdOrName`

The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'.

- Required: Yes
- Type: string

### Parameter: `virtualNetworkRoleAssignmentsOverride.condition`

The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container".

- Required: No
- Type: string

### Parameter: `virtualNetworkRoleAssignmentsOverride.conditionVersion`

Version of the condition.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    '2.0'
  ]
  ```

### Parameter: `virtualNetworkRoleAssignmentsOverride.delegatedManagedIdentityResourceId`

The Resource Id of the delegated managed identity resource.

- Required: No
- Type: string

### Parameter: `virtualNetworkRoleAssignmentsOverride.description`

The description of the role assignment.

- Required: No
- Type: string

### Parameter: `virtualNetworkRoleAssignmentsOverride.name`

The name (as GUID) of the role assignment. If not provided, a GUID will be generated.

- Required: No
- Type: string

### Parameter: `virtualNetworkRoleAssignmentsOverride.principalType`

The principal type of the assigned principal ID.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Device'
    'ForeignGroup'
    'Group'
    'ServicePrincipal'
    'User'
  ]
  ```

### Parameter: `virtualNetworkSubnetAddressPrefix`

The address space of the Virtual Network Subnet.

- Required: No
- Type: string
- Default: `[cidrSubnet(parameters('virtualNetworkAddressPrefix'), 24, 0)]`

### Parameter: `waitDeploymentScriptName`

The name of the Deployment Script to wait for for the image baking to conclude.

- Required: No
- Type: string
- Default: `'ds-wait-imageTemplate-build'`

### Parameter: `waitForImageBuild`

A parameter to control if the deployment should wait for the image build to complete.

- Required: No
- Type: bool
- Default: `True`

### Parameter: `waitForImageBuildTimeout`

A parameter to control the timeout of the deployment script waiting for the image build.

- Required: No
- Type: string
- Default: `'PT3H'`

### Parameter: `baseTime`

Do not provide a value! This date value is used to generate a SAS token to access the modules.

- Required: No
- Type: string
- Default: `[utcNow()]`

## Outputs

| Output | Type | Description |
| :-- | :-- | :-- |
| `assetsStorageAccountResourceId` | string | The resource ID of the assets storage account. |
| `assetsUploadDeploymentScriptLogs` | array | The deployment script logs of the assets uploading deployment script. |
| `assetsUploadDeploymentScriptResourceId` | string | The resource ID of the assets uploading deployment script. |
| `computeGalleryResourceId` | string | The resource ID of the compute gallery. |
| `deploymentScriptManagedIdentityResourceId` | string | The resource ID of the deployment script managed identity. |
| `deploymentScriptStrorageAccountResourceId` | string | The resource ID of the deployment script storage account. |
| `imageManagedIdentityResourceId` | string | The resource ID of the image managed identity. |
| `imageTemplateResourceGroupResourceId` | string | The resource ID of the image template resource group. |
| `imageTemplateResourceId` | string | The resource ID of the created image template. |
| `imageTemplateTriggerDeploymentScriptLogs` | array | The deployment script logs of the image template triggering deployment script. |
| `imageTemplateTriggerDeploymentScriptResourceId` | string | The resource ID of the image template triggering deployment script. |
| `imageTemplateWaitDeploymentScriptLogs` | array | The deployment script logs of the image template build waiting deployment script. |
| `imageTemplateWaitDeploymentScriptResourceId` | string | The resource ID of the image template build waiting deployment script. |
| `resourceGroupResourceId` | string | The resource ID of the primary resource group. |
| `vnetResourceId` | string | The resource ID of the virtual network. |

## Cross-referenced modules

This section gives you an overview of all local-referenced module files (i.e., other modules that are referenced in this module) and all remote-referenced files (i.e., Bicep modules that are referenced from a Bicep Registry or Template Specs).

| Reference | Type |
| :-- | :-- |
| `br/public:avm/res/authorization/role-assignment/rg-scope:0.1.1` | Remote reference |
| `br/public:avm/res/compute/gallery:0.9.3` | Remote reference |
| `br/public:avm/res/compute/gallery:0.9.5` | Remote reference |
| `br/public:avm/res/managed-identity/user-assigned-identity:0.6.0` | Remote reference |
| `br/public:avm/res/network/virtual-network:0.11.0` | Remote reference |
| `br/public:avm/res/resources/deployment-script:0.5.2` | Remote reference |
| `br/public:avm/res/storage/storage-account:0.33.4` | Remote reference |
| `br/public:avm/res/virtual-machine-images/image-template:0.6.1` | Remote reference |
| `br/public:avm/utl/types/avm-common-types:0.7.0` | Remote reference |

## Notes


### Prerequisites

The deployments described in the following sections assume certain prerequisites to be in place prior to deployment.

- The deployment principal (e.g., the Service Principal tied to the deploying Service Connection) must have at least `Contributor` & `User Access Adminitrator` permissions on the target subscription to be able to deploy both resources and assign permissions to created user-assigned identities
- If you have a policy in place that prevents Storage Accounts from being deployed without a Firewall, you have to create an exemption for the Image Template / Staging Resource Group you can configure for the Image Template Resource (parameter `imageTemplateResourceGroupName`). The rationale is that the Azure-Image-Builder service uses this resource group to deploy both temporal resources used during the image build (e.g., a Virtual Machine), as well as a Storage Account to store temporal files & a 'packerlogs/customization.log' file in (which contains the logs of the image build). This Storage Account has no firewall configured, has a random name, and cannot be configured at deploy time.

### Elements
The image creation uses several components:

| &nbsp;&nbsp;&nbsp; | Resource | Description |
|--|--|--|
| <img src="./src/icons/Resource-Groups.svg" alt="ResourceGroup" height="12"> | Resource Group | The resource group hosting the image resources |
| <img src="./src/icons/Resource-Groups.svg" alt="ResourceGroup" height="12"> | (Image) Resource Group | The resource group hosting the resources created during the image build |
| <img src="./src/icons/Storage-Accounts.svg" alt="Storage Account" height="12"> | (Assets) Storage Account | The storage account that hosts the image customization scripts used by the _Azure Image Building_ when executing the image template. |
| <img src="./src/icons/Storage-Accounts.svg" alt="Storage Account" height="12"> | (DS) Storage Account | The storage account that hosts the files of the Deployment Scripts. Required for private networking. |
| <img src="./src/icons/Managed-identities.svg" alt="Managed Identity" height="12"> | (Image) User-Assigned Managed Identity | Azure Active Directory feature that eliminates the need for credentials in code, rotates credentials automatically, and reduces identity maintenance. In the context of the imaging construct, the managed identity (MSI) is used by the Image Builder Service. It is assigned contributor permissions on the subscription to be able to bake the image. Further, it is assigned read permissions on the Assets Storage Account Container in order to consume the customization scripts. |
| <img src="./src/icons/Managed-identities.svg" alt="Managed Identity" height="12"> | (DS) User-Assigned Managed Identity | Azure Active Directory feature that eliminates the need for credentials in code, rotates credentials automatically, and reduces identity maintenance. In the context of the imaging construct, the managed identity (MSI) is used by the Image Builder Service. It's assigned permissions on the Image Template to trigger it, the Deployment Script Storage Account for Private Networking, and the Assets Storage Account to upload files.  |
| <img src="./src/icons/Deployment-Script.png" alt="Managed Identity" height="12"> | (Storage) Deployment Script | The Deployment Script that uploads the customization scripts to the Assets Storage Account. |
| <img src="./src/icons/Deployment-Script.png" alt="Managed Identity" height="12"> | (Trigger) Deployment Script | The Deployment Script that triggers the Image Template build. |
| <img src="./src/icons/AzureComputeGalleries.svg" alt="Azure Compute Gallery" height="12"> | Azure Compute Gallery | Azure service that helps to build structure and organization for managed images. Provides global replication, versioning, grouping, sharing across subscriptions and scaling. The plain resource in itself is like an empty container. |
| <img src="./src/icons/VMImageDefinitions.svg" alt="Azure Compute Gallery Image" height="12"> | Azure Compute Gallery Image | Created within a gallery and contains information about the image and requirements for using it internally. This includes metadata like whether the image is Windows or Linux, release notes and recommended compute resources. Like the image gallery itself it acts like a container for the actual images. |
| <img src="./src/icons/ImageTemplates.svg" alt="Image Template" height="12"> | Image Template | A standard Azure Image Builder template that defines the parameters for building a custom image with AIB. The parameters include image source (Marketplace, custom image, etc.), customization options (i.e., Updates, scripts, restarts), and distribution (i.e., managed image, Azure Compute Gallery). The template is not an actual resource. Instead, when an image template is created, Azure stores all the metadata of the referenced Azure Compute Gallery Image alongside other image backing instructions as a hidden resource in a temporary resource group. |
| <img src="./src/icons/VMImageVersions.svg" alt="Image Version" height="12"> | Image Version | An image version (for example `0.24322.55884`) is what you use to create a VM when using a gallery. You can have multiple versions of an image as needed for your environment. This value **cannot** be chosen. |

<p>

<img src="./src/image/imageBuilderimage.png" alt="Run workflow" height="350">

### First deployment
When triggering the deployment for the first time, make sure you either select `All` or `Only base` for the `deploymentsToPerform` parameter. In either case the template will deploy all resources and scripts you will subsequently need to create the images. For any subsequent run, you can go with any option you need.

The steps the _Azure Image Builder_ performs on the image are defined by elements configured in the `customizationSteps` parameter of the image template parameter file. In our setup we [Usage Examples](#usage-examples) we use one or multiple custom scripts that are uploaded by the template to a storage account ahead of the image deployment.

Supporting storage accounts created by this module default to `Standard_LRS`, allowing deployment in regions without geo-replication support. Use `assetsStorageAccountSkuName` and `deploymentScriptStorageAccountSkuName` to configure their SKUs independently, choosing SKUs supported in the deployment region. Reused storage accounts retain their existing redundancy configuration.

### Reusing existing resources

Each parent resource has an optional `existing<Resource>ResourceId` parameter: the primary and image build resource groups, deployment script and image managed identities, Azure Compute Gallery, virtual network, and assets and deployment script storage accounts. Provide the full resource ID to reuse a resource, including resources in another resource group or subscription where supported by Azure Image Builder and deployment scripts. The ID takes precedence over the corresponding name parameter. Omit the ID to retain the selected `deploymentsToPerform` behavior.

Existing resources are caller-managed. The module does not redeploy them or configure their children, networking, or role assignments. Use the existing name parameters to select the gallery image definition, storage container, and subnets within reused parents. `computeGalleryName` and `computeGalleryImageDefinitions` do not need to be supplied when reusing a gallery.

Resource selection is explicit, rather than automatically detecting whether resources exist. Typed `existing` declarations resolve the selected resources and their children without deploying them. A missing caller-managed dependency is not silently replaced or created.

Before deploying, ensure the reused resources meet the same prerequisites as module-created resources:

- The image managed identity has permission to build resources in the image build resource group, publish to the gallery, use the virtual network, and read the assets container.
- The deployment script managed identity can upload to the assets container and access the deployment script storage account.
- The gallery image definition and assets container already exist.
- The virtual network contains the named image, optional container instance, and deployment script subnets, with the required delegations, private link policies, and storage service endpoints.
- The deployment script storage account permits shared key access and allows the deployment script subnet through its firewall.

Role assignment overrides apply only to resources created by this module. The image template is always module-managed, so its role assignments can still grant the deployment script identity access, including when that identity is reused.

You can mix existing and newly created resources with `deploymentsToPerform: 'All'` or `'Only base'`. Providing all eight IDs with `'All'` deploys only the upload/build/wait deployment scripts and image template. As before, `'Only assets & image'` and `'Only image'` do not create base resources; they can now resolve those resources from either IDs or the existing name parameters.

### Mermaid Graphs

The following graphs show which services are created based on the chosen `deploymentsToPerform`. As such, they show a (simplified) view of the order and relations in between the included deployments.

#### (Simplified) All
```mermaid
  graph TD;
      imageTemplateRg --> imageTemplate
      rg --> vnet
      rg --> dsMsi
      rg --> imageMSI
      rg --> azureComputeGallery

      azureComputeGallery --> imageTemplate

      imageMSI --> imageMSI_rbac

      dsMsi --> assetsStorageAccount
      imageMSI --> assetsStorageAccount

      dsMsi --> dsStorageAccount
      vnet --> dsStorageAccount

      dsStorageAccount --> storageAccount_upload
      assetsStorageAccount --> storageAccount_upload
      dsMsi --> imageTemplate
      storageAccount_upload ==> imageTemplate

      imageTemplate --> imageTemplate_trigger

      imageTemplate_trigger ==> imageTemplate_wait
      imageMSI_rbac ==> imageTemplate
```



#### (Simplified) Only base
```mermaid
  graph TD;
      rg -- provides value to --> azureComputeGallery
      rg -- provides value to --> vnet
      rg -- provides value to --> dsMsi
      rg -- provides value to --> imageMSI

      imageTemplateRg

      vnet -- provides value to --> dsStorageAccount

      dsMsi -- provides value to --> dsStorageAccount
      dsStorageAccount -- provides value to --> storageAccount_upload
      assetsStorageAccount -- provides value to --> storageAccount_upload

      dsMsi -- provides value to --> assetsStorageAccount
      imageMSI -- provides value to --> assetsStorageAccount
      imageMSI -- provides value to --> imageMSI_rbac
```

#### Only assets & image
Assumes all other services + permissions are deployed
```mermaid
  graph TD;
      imageTemplateRg -- provides value to --> imageTemplate
      storageAccount_upload -- must come after --> imageTemplate
      imageTemplate -- provides value to --> imageTemplate_trigger
      imageTemplate -- provides value to --> imageTemplate_wait
      imageTemplate_trigger -- must come after --> imageTemplate_wait
```

#### Only image
Assumes all other services + permissions are deployed
```mermaid
  graph TD;
      imageTemplateRg -- provides value to --> imageTemplate
      imageTemplate -- provides value to --> imageTemplate_trigger
      imageTemplate -- provides value to --> imageTemplate_wait
      imageTemplate_trigger -- must come after --> imageTemplate_wait
```

### Troubleshooting

Most commonly issues with the construct occur during the image building process due to script errors. As those are hard to troubleshoot and the AIB VMs that are used to bake images are not accessible, the AIB service writes logs into a storage account in the 'staging' resource group it generates during the building process as documented [here](https://docs.microsoft.com/en-us/azure/virtual-machines/linux/image-builder-troubleshoot#customization-log).

Aside from the packer logs, it will also contain the logs generated by the provided customization scripts and hence provide you insights into 'where' something wrong, and ideally also 'what' went wrong.

## Data Collection

The software may collect information about you and your use of the software and send it to Microsoft. Microsoft may use this information to provide services and improve our products and services. You may turn off the telemetry as described in the [repository](https://aka.ms/avm/telemetry). There are also some features in the software that may enable you and Microsoft to collect data from users of your applications. If you use these features, you must comply with applicable law, including providing appropriate notices to users of your applications together with a copy of Microsoft's privacy statement. Our privacy statement is located at <https://go.microsoft.com/fwlink/?LinkID=824704>. You can learn more about data collection and use in the help documentation and our privacy statement. Your use of the software operates as your consent to these practices.
