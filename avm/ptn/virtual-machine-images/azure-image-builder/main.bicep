targetScope = 'subscription'

metadata name = 'Custom Images using Azure Image Builder'
metadata description = 'This module provides you with a packaged solution to create custom images using the Azure Image Builder service publishing to an Azure Compute Gallery.'

import { roleAssignmentType } from 'br/public:avm/utl/types/avm-common-types:0.7.0'

// ================ //
// Input Parameters //
// ================ //

@description('Optional. A parameter to control which deployments should be executed.')
@allowed([
  'All'
  'Only base'
  'Only assets & image'
  'Only image'
])
param deploymentsToPerform string = 'Only assets & image'

// Resource Group Parameters
@description('Optional. The name of the Resource Group.')
param resourceGroupName string = 'rg-ado-agents'

@description('Optional. The resource ID of an existing resource group to host the module resources. Takes precedence over resourceGroupName. The resource group is not modified.')
@minLength(1)
param existingResourceGroupResourceId string?

@description('Optional. The name of the Resource Group to deploy the Image Template resources into.')
param imageTemplateResourceGroupName string = '${last(split(existingResourceGroupResourceId ?? resourceGroupName, '/'))}-image-build'

@description('Optional. The resource ID of an existing image build resource group. Takes precedence over imageTemplateResourceGroupName. The resource group and its role assignments are not modified.')
@minLength(1)
param existingImageTemplateResourceGroupResourceId string?

@description('Optional. An override for the role assignments applied to the image template build resource group. By default, the module assigns the "Contributor" role to the image managed identity. Provide an empty array to skip role assignments entirely.')
param imageTemplateResourceGroupRoleAssignmentsOverride roleAssignmentType[]?

// User Assigned Identity (MSI) Parameters
@description('Optional. The name of the Managed Identity used by deployment scripts.')
param deploymentScriptManagedIdentityName string = 'msi-ds'

@description('Optional. The resource ID of an existing managed identity for deployment scripts. Takes precedence over deploymentScriptManagedIdentityName.')
@minLength(1)
param existingDeploymentScriptManagedIdentityResourceId string?

@description('Optional. The name of the Managed Identity used by the Azure Image Builder.')
param imageManagedIdentityName string = 'msi-aib'

@description('Optional. The resource ID of an existing managed identity for Azure Image Builder. Takes precedence over imageManagedIdentityName.')
@minLength(1)
param existingImageManagedIdentityResourceId string?

// Azure Compute Gallery Parameters
@description('Conditional. The name of the Azure Compute Gallery. Required if existingComputeGalleryResourceId is not provided.')
param computeGalleryName string?

@description('Optional. The resource ID of an existing Azure Compute Gallery. Takes precedence over computeGalleryName. Image definitions and role assignments must already be configured.')
@minLength(1)
param existingComputeGalleryResourceId string?

import { imageType } from 'br/public:avm/res/compute/gallery:0.9.3'
@description('Conditional. The Image Definitions to create in the Azure Compute Gallery. Required when creating a gallery. Required if existingComputeGalleryResourceId is not provided.')
param computeGalleryImageDefinitions imageType[]?

@description('Optional. An override for the role assignments applied to the Azure Compute Gallery. By default, the module assigns the "Contributor" role to the image managed identity. Provide an empty array to skip role assignments entirely.')
param computeGalleryRoleAssignmentsOverride roleAssignmentType[]?

// Storage Account Parameters
@description('Optional. The name of the storage account. Only needed if you want to upload scripts to be used during image baking.')
param assetsStorageAccountName string?

@description('Optional. The SKU of the assets storage account. Ignored when an existing assets storage account is provided.')
param assetsStorageAccountSkuName string = 'Standard_LRS'

@description('Optional. The resource ID of an existing assets storage account. Takes precedence over assetsStorageAccountName. The container, networking, and role assignments must already be configured.')
@minLength(1)
param existingAssetsStorageAccountResourceId string?

@description('Optional. The name of the storage account.')
param deploymentScriptStorageAccountName string = '${last(split(existingAssetsStorageAccountResourceId ?? assetsStorageAccountName ?? '', '/'))}ds'

@description('Optional. The SKU of the deployment script storage account. Ignored when an existing deployment script storage account is provided.')
param deploymentScriptStorageAccountSkuName string = 'Standard_LRS'

@description('Optional. The resource ID of an existing deployment script storage account. Takes precedence over deploymentScriptStorageAccountName. Networking, shared key access, and role assignments must already be configured.')
@minLength(1)
param existingDeploymentScriptStorageAccountResourceId string?

@description('Optional. The name of container in the Storage Account.')
param assetsStorageAccountContainerName string = 'aibscripts'

@description('Optional. An override for the role assignments applied to the assets storage account container. By default, the module assigns "Storage Blob Data Contributor" to the deployment script managed identity and "Storage Blob Data Reader" to the image managed identity. Provide an empty array to skip role assignments entirely.')
param assetsStorageAccountContainerRoleAssignmentsOverride roleAssignmentType[]?

@description('Optional. An override for the role assignments applied to the deployment script storage account. By default, the module assigns "Storage File Data Privileged Contributor" to the deployment script managed identity. Provide an empty array to skip role assignments entirely.')
param deploymentScriptStorageAccountRoleAssignmentsOverride roleAssignmentType[]?

// Virtual Network Parameters
@description('Optional. The name of the Virtual Network.')
param virtualNetworkName string = 'vnet-it'

@description('Optional. The resource ID of an existing virtual network. Takes precedence over virtualNetworkName. Subnets, delegations, service endpoints, and role assignments must already be configured.')
@minLength(1)
param existingVirtualNetworkResourceId string?

@description('Optional. An override for the role assignments applied to the Virtual Network. By default, the module assigns the "Network Contributor" role to the image managed identity. Provide an empty array to skip role assignments entirely.')
param virtualNetworkRoleAssignmentsOverride roleAssignmentType[]?

@description('Optional. The address space of the Virtual Network.')
param virtualNetworkAddressPrefix string = '10.0.0.0/16'

@description('Optional. The name of the Image Template Virtual Network Subnet to create.')
param imageSubnetName string = 'subnet-it'

@description('Optional. The name of the Virtual Network Subnet to create and use for Azure Container Instances for isolated builds. For more information please refer to [docs](https://learn.microsoft.com/en-us/azure/virtual-machines/security-isolated-image-builds-image-builder#bring-your-own-build-vm-subnet-and-bring-your-own-aci-subnet).')
param imageContainerInstanceSubnetName string = 'subnet-it-container'

@description('Optional. The address space of the Virtual Network Subnet.')
param virtualNetworkSubnetAddressPrefix string = cidrSubnet(virtualNetworkAddressPrefix, 24, 0)

@description('Optional. The address space of the Virtual Network Subnet used by the Azure Container Instances for isolated builds. Only relevant if `imageContainerInstanceSubnetName` is not empty.')
param imagecontainerInstanceSubnetAddressPrefix string = cidrSubnet(virtualNetworkAddressPrefix, 24, 2)

@description('Optional. The name of the Image Template Virtual Network Subnet to create.')
param deploymentScriptSubnetName string = 'subnet-ds'

@description('Optional. The address space of the Virtual Network Subnet used by the deployment script.')
param virtualNetworkDeploymentScriptSubnetAddressPrefix string = cidrSubnet(virtualNetworkAddressPrefix, 24, 1)

// Deployment Script Parameters
@description('Optional. The name of the Deployment Script to upload files to the assets storage account.')
param storageDeploymentScriptName string = 'ds-triggerUpload-storage'

@description('Optional. The files to upload to the Assets Storage Account. Note, the file you\'re uploading should not contain emojis as they may cause problems when loaded into the environment of the uploading deployment script.')
param storageAccountFilesToUpload storageAccountFilesToUploadType[]?

@description('Optional. The name of the Deployment Script to trigger the image template baking.')
param imageTemplateDeploymentScriptName string = 'ds-triggerBuild-imageTemplate'

@description('Optional. The name of the Deployment Script to wait for for the image baking to conclude.')
param waitDeploymentScriptName string = 'ds-wait-imageTemplate-build'

// Image Template Parameters
@description('Optional. The name of the Image Template.')
param imageTemplateName string = 'it-aib'

@description('Required. The image source to use for the Image Template.')
param imageTemplateImageSource resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2024-02-01'>.properties.source

@description('Optional. The VM size to use for the Image Template during its build process.')
param imageTemplateVmSize string = 'Standard_D2s_v5'

@description('Optional. The customization steps to use for the Image Template.')
@minLength(1)
param imageTemplateCustomizationSteps array?

@description('Optional. An override for the role assignments applied to the image template resource. By default, the module assigns the "Contributor" role to the deployment script managed identity. Use this parameter if you need to apply custom role assignments. Provide an empty array to skip role assignments entirely.')
param imageTemplateRoleAssignmentsOverride roleAssignmentType[]?

@description('Required. The name of Image Definition of the Azure Compute Gallery to host the new image version.')
param computeGalleryImageDefinitionName string

@description('Optional. A parameter to control if the deployment should wait for the image build to complete.')
param waitForImageBuild bool = true

@description('Optional. A parameter to control the timeout of the deployment script waiting for the image build.')
param waitForImageBuildTimeout string = 'PT3H'

// Shared Parameters
@description('Optional. The location to deploy into.')
param location string = deployment().location

@description('Optional. Enable/Disable usage telemetry for module.')
param enableTelemetry bool = true

@description('Generated. Do not provide a value! This date value is used to generate a SAS token to access the modules.')
param baseTime string = utcNow()

var formattedTime = replace(replace(replace(baseTime, ':', ''), '-', ''), ' ', '')

var deployBase = deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base'
var deploymentScriptManagedIdentityPrincipalId = deployBase && existingDeploymentScriptManagedIdentityResourceId == null
  ? dsMsi!.outputs.principalId
  : dsMsi_existing.properties.principalId
var imageManagedIdentityPrincipalId = deployBase && existingImageManagedIdentityResourceId == null
  ? imageMSI!.outputs.principalId
  : imageMsi_existing.properties.principalId

// Resolve aliases from inputs to avoid ARM self-dependencies on the groups being created.
resource targetResourceGroup 'Microsoft.Resources/resourceGroups@2025-04-01' existing = {
  name: last(split(existingResourceGroupResourceId ?? resourceGroupName, '/'))
  scope: subscription(split(existingResourceGroupResourceId ?? subscription().id, '/')[2])
}

resource imageTemplateRg_existing 'Microsoft.Resources/resourceGroups@2025-04-01' existing = if (existingImageTemplateResourceGroupResourceId != null || !empty(imageTemplateResourceGroupName)) {
  name: last(split(existingImageTemplateResourceGroupResourceId ?? imageTemplateResourceGroupName, '/'))
  scope: subscription(split(existingImageTemplateResourceGroupResourceId ?? subscription().id, '/')[2])
}

resource dsMsi_existing 'Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30' existing = {
  name: last(split(existingDeploymentScriptManagedIdentityResourceId ?? deploymentScriptManagedIdentityName, '/'))
  scope: resourceGroup(
    split(existingDeploymentScriptManagedIdentityResourceId ?? targetResourceGroup.id, '/')[2],
    split(existingDeploymentScriptManagedIdentityResourceId ?? targetResourceGroup.id, '/')[4]
  )
}

resource imageMsi_existing 'Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30' existing = {
  name: last(split(existingImageManagedIdentityResourceId ?? imageManagedIdentityName, '/'))
  scope: resourceGroup(
    split(existingImageManagedIdentityResourceId ?? targetResourceGroup.id, '/')[2],
    split(existingImageManagedIdentityResourceId ?? targetResourceGroup.id, '/')[4]
  )
}

resource gallery_existing 'Microsoft.Compute/galleries@2025-03-03' existing = {
  name: last(split(
    existingComputeGalleryResourceId ?? computeGalleryName ?? fail('Provide computeGalleryName or existingComputeGalleryResourceId.'),
    '/'
  ))
  scope: resourceGroup(
    split(existingComputeGalleryResourceId ?? targetResourceGroup.id, '/')[2],
    split(existingComputeGalleryResourceId ?? targetResourceGroup.id, '/')[4]
  )
}

resource galleryImageDefinition 'Microsoft.Compute/galleries/images@2025-03-03' existing = {
  parent: gallery_existing
  name: computeGalleryImageDefinitionName
}

resource vnet_existing 'Microsoft.Network/virtualNetworks@2025-01-01' existing = {
  name: last(split(existingVirtualNetworkResourceId ?? virtualNetworkName, '/'))
  scope: resourceGroup(
    split(existingVirtualNetworkResourceId ?? targetResourceGroup.id, '/')[2],
    split(existingVirtualNetworkResourceId ?? targetResourceGroup.id, '/')[4]
  )
}

resource imageSubnet 'Microsoft.Network/virtualNetworks/subnets@2025-01-01' existing = {
  parent: vnet_existing
  name: imageSubnetName
}

resource imageContainerInstanceSubnet 'Microsoft.Network/virtualNetworks/subnets@2025-01-01' existing = if (!empty(imageContainerInstanceSubnetName)) {
  parent: vnet_existing
  name: imageContainerInstanceSubnetName
}

resource deploymentScriptSubnet 'Microsoft.Network/virtualNetworks/subnets@2025-01-01' existing = {
  parent: vnet_existing
  name: deploymentScriptSubnetName
}

resource assetsStorageAccount_existing 'Microsoft.Storage/storageAccounts@2025-01-01' existing = if (deploymentsToPerform != 'Only image') {
  name: last(split(existingAssetsStorageAccountResourceId ?? assetsStorageAccountName!, '/'))
  scope: resourceGroup(
    split(existingAssetsStorageAccountResourceId ?? targetResourceGroup.id, '/')[2],
    split(existingAssetsStorageAccountResourceId ?? targetResourceGroup.id, '/')[4]
  )
}

resource dsStorageAccount_existing 'Microsoft.Storage/storageAccounts@2025-01-01' existing = {
  name: last(split(existingDeploymentScriptStorageAccountResourceId ?? deploymentScriptStorageAccountName, '/'))
  scope: resourceGroup(
    split(existingDeploymentScriptStorageAccountResourceId ?? targetResourceGroup.id, '/')[2],
    split(existingDeploymentScriptStorageAccountResourceId ?? targetResourceGroup.id, '/')[4]
  )
}

// =========== //
// Deployments //
// =========== //

var telemetryIdPrefix = loadJsonContent('metadata.json', 'telemetryIdPrefix')

#disable-next-line no-deployments-resources
resource avmTelemetry 'Microsoft.Resources/deployments@2025-04-01' = if (enableTelemetry) {
  name: '${telemetryIdPrefix}.${replace('-..--..-', '.', '-')}.${substring(uniqueString(deployment().name, location), 0, 4)}'
  location: location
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

//////////////////////////
//   START: ALL         //
//   START: ONLY BASE   //
// ==================== //

// Primary Resource Group
resource rg 'Microsoft.Resources/resourceGroups@2025-04-01' = if (deployBase && existingResourceGroupResourceId == null) {
  name: resourceGroupName
  location: location
}

// Optional Image Staging RG
resource imageTemplateRg 'Microsoft.Resources/resourceGroups@2025-04-01' = if (deployBase && existingImageTemplateResourceGroupResourceId == null && !empty(imageTemplateResourceGroupName)) {
  name: imageTemplateResourceGroupName
  location: location
}

// User Assigned Identity (MSI)
module dsMsi 'br/public:avm/res/managed-identity/user-assigned-identity:0.6.0' = if (deployBase && existingDeploymentScriptManagedIdentityResourceId == null) {
  name: '${deployment().name}-ds-msi'
  scope: targetResourceGroup
  params: {
    name: deploymentScriptManagedIdentityName
    location: location
    enableTelemetry: enableTelemetry
  }
  dependsOn: [
    rg
  ]
}

module imageMSI 'br/public:avm/res/managed-identity/user-assigned-identity:0.6.0' = if (deployBase && existingImageManagedIdentityResourceId == null) {
  name: '${deployment().name}-image-msi'
  scope: targetResourceGroup
  params: {
    name: imageManagedIdentityName
    location: location
    enableTelemetry: enableTelemetry
  }
  dependsOn: [
    rg
  ]
}

// MSI RG contributor assignment
module imageMSI_build_rg_rbac 'br/public:avm/res/authorization/role-assignment/rg-scope:0.1.1' = [
  for (roleAssignment, index) in (imageTemplateResourceGroupRoleAssignmentsOverride ?? [
    {
      roleDefinitionIdOrName: 'Contributor'
      principalType: 'ServicePrincipal'
    }
  ]): if (deployBase && existingImageTemplateResourceGroupResourceId == null && !empty(imageTemplateResourceGroupName)) {
    scope: imageTemplateRg
    name: index == 0
      ? '${deployment().name}-image-msi-rbac-build-rg'
      : '${deployment().name}-image-msi-rbac-build-rg-${index}'
    params: {
      name: roleAssignment.?name
      principalId: roleAssignment.?principalId ?? imageManagedIdentityPrincipalId
      roleDefinitionIdOrName: roleAssignment.roleDefinitionIdOrName
      principalType: roleAssignment.?principalType
      description: roleAssignment.?description
      condition: roleAssignment.?condition
      conditionVersion: roleAssignment.?conditionVersion ?? '2.0'
      delegatedManagedIdentityResourceId: roleAssignment.?delegatedManagedIdentityResourceId
      enableTelemetry: enableTelemetry
    }
  }
]

// Azure Compute Gallery
module azureComputeGallery 'br/public:avm/res/compute/gallery:0.9.5' = if (deployBase && existingComputeGalleryResourceId == null) {
  name: '${deployment().name}-acg'
  scope: targetResourceGroup
  params: {
    name: gallery_existing.name
    images: computeGalleryImageDefinitions ?? fail('Provide computeGalleryImageDefinitions when creating a gallery.')
    location: location
    enableTelemetry: enableTelemetry
    roleAssignments: computeGalleryRoleAssignmentsOverride ?? [
      {
        principalId: imageManagedIdentityPrincipalId
        roleDefinitionIdOrName: 'Contributor' // Required to publish images to the Azure Compute Gallery (ref: https://learn.microsoft.com/en-us/azure/virtual-machines/linux/image-builder-permissions-cli#allow-vm-image-builder-to-distribute-images)
        principalType: 'ServicePrincipal'
      }
    ]
  }
  dependsOn: [
    rg
  ]
}

// Image Template Virtual Network
module vnet 'br/public:avm/res/network/virtual-network:0.10.2' = if (deployBase && existingVirtualNetworkResourceId == null) {
  name: '${deployment().name}-vnet'
  scope: targetResourceGroup
  params: {
    name: virtualNetworkName
    addressPrefixes: [
      virtualNetworkAddressPrefix
    ]
    subnets: [
      {
        name: imageSubnetName
        addressPrefix: virtualNetworkSubnetAddressPrefix
        privateLinkServiceNetworkPolicies: 'Disabled' // Required if using Azure Image Builder with existing VNET
        serviceEndpoints: [
          'Microsoft.Storage'
        ]
      }
      ...(!empty(imageContainerInstanceSubnetName)
        ? [
            {
              name: imageContainerInstanceSubnetName
              addressPrefix: imagecontainerInstanceSubnetAddressPrefix
              privateLinkServiceNetworkPolicies: 'Disabled' // Required if using Azure Image Builder with existing VNET
              delegation: 'Microsoft.ContainerInstance/containerGroups'
            }
          ]
        : [])
      {
        name: deploymentScriptSubnetName
        addressPrefix: virtualNetworkDeploymentScriptSubnetAddressPrefix
        privateLinkServiceNetworkPolicies: 'Disabled' // Required if using Azure Image Builder with existing VNET - temp
        serviceEndpoints: [
          'Microsoft.Storage'
        ]
        delegation: 'Microsoft.ContainerInstance/containerGroups'
      }
    ]
    location: location
    enableTelemetry: enableTelemetry
    roleAssignments: virtualNetworkRoleAssignmentsOverride ?? [
      {
        principalId: imageManagedIdentityPrincipalId
        roleDefinitionIdOrName: 'Network Contributor' // Required to use private networking (ref: https://learn.microsoft.com/en-us/azure/virtual-machines/linux/image-builder-permissions-cli#permission-to-customize-images-on-your-virtual-networks)
        principalType: 'ServicePrincipal'
      }
    ]
  }
  dependsOn: [
    rg
  ]
}

// Assets Storage Account
module assetsStorageAccount 'br/public:avm/res/storage/storage-account:0.33.3' = if (deployBase && existingAssetsStorageAccountResourceId == null) {
  name: '${deployment().name}-files-sa'
  scope: targetResourceGroup
  params: {
    name: assetsStorageAccountName!
    skuName: assetsStorageAccountSkuName
    allowSharedKeyAccess: false // Keys not needed if MSI is granted access
    enableTelemetry: enableTelemetry
    location: location
    networkAcls: {
      // NOTE: If Firewall is enabled, it causes the Image Template to not be able to connect to the storage account. It's NOT a permission issue (ref: https://github.com/danielsollondon/azvmimagebuilder/issues/31#issuecomment-1793779854)
      defaultAction: 'Allow'
      // defaultAction: 'Deny'
      // virtualNetworkRules: [
      //   {
      //     // Allow image template to access data
      //     action: 'Allow'
      //     id: filter(vnet.outputs.subnetResourceIds, resourceId => last(split(resourceId, '/')) == imageSubnetName)[0]
      //   }
      //   {
      //     // Allow deployment script to access storage account to upload data
      //     action: 'Allow'
      //     id: filter(vnet.outputs.subnetResourceIds, resourceId => last(split(resourceId, '/')) == deploymentScriptSubnetName)[0]
      //   }
      // ]
    }
    blobServices: {
      containers: [
        {
          name: assetsStorageAccountContainerName
          publicAccess: 'None'
          roleAssignments: assetsStorageAccountContainerRoleAssignmentsOverride ?? [
            {
              // Allow Infra MSI to access storage account container to upload files - DO NOT REMOVE
              roleDefinitionIdOrName: 'Storage Blob Data Contributor'
              principalId: deploymentScriptManagedIdentityPrincipalId
              principalType: 'ServicePrincipal'
            }
            {
              // Allow image MSI to access storage account container to read files - DO NOT REMOVE
              roleDefinitionIdOrName: 'Storage Blob Data Reader' // 'Storage Blob Data Reader'
              principalId: imageManagedIdentityPrincipalId
              principalType: 'ServicePrincipal'
            }
          ]
        }
      ]
      containerDeleteRetentionPolicyEnabled: true
      containerDeleteRetentionPolicyDays: 10
    }
  }
  dependsOn: [
    rg
  ]
}

// Deployment scripts & their storage account
module dsStorageAccount 'br/public:avm/res/storage/storage-account:0.33.3' = if (deployBase && existingDeploymentScriptStorageAccountResourceId == null) {
  name: '${deployment().name}-ds-sa'
  scope: targetResourceGroup
  params: {
    name: deploymentScriptStorageAccountName
    skuName: deploymentScriptStorageAccountSkuName
    allowSharedKeyAccess: true // May not be disabled to allow deployment script to access storage account files
    enableTelemetry: enableTelemetry
    roleAssignments: deploymentScriptStorageAccountRoleAssignmentsOverride ?? [
      {
        // Allow MSI to leverage the storage account for private networking of container instance
        // ref: https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/deployment-script-bicep#access-private-virtual-network
        roleDefinitionIdOrName: 'Storage File Data Privileged Contributor'
        principalId: deploymentScriptManagedIdentityPrincipalId
        principalType: 'ServicePrincipal'
      }
    ]
    location: location
    networkAcls: {
      bypass: 'AzureServices'
      defaultAction: 'Deny'
      virtualNetworkRules: [
        {
          // Allow deployment script to use storage account for private networking of container instance
          action: 'Allow'
          id: deploymentScriptSubnet.id
        }
      ]
    }
  }
  dependsOn: [
    rg
    vnet
  ]
}

////////////////////////////////////
//   START: ONLY ASSETS & IMAGE   //
// ============================== //

// Upload storage account files
module storageAccount_upload 'br/public:avm/res/resources/deployment-script:0.5.2' = if (deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base' || deploymentsToPerform == 'Only assets & image') {
  name: '${deployment().name}-storage-upload-ds'
  scope: targetResourceGroup
  params: {
    name: '${storageDeploymentScriptName}-${formattedTime}'
    kind: 'AzurePowerShell'
    azPowerShellVersion: '12.0'
    enableTelemetry: enableTelemetry
    managedIdentities: {
      userAssignedResourceIds: [
        dsMsi_existing.id
      ]
    }
    scriptContent: loadTextContent('../../../../utilities/e2e-template-assets/scripts/Set-StorageContainerContentByEnvVar.ps1')
    environmentVariables: map(storageAccountFilesToUpload ?? [], file => {
      name: '__SCRIPT__${replace(replace(file.name, '-', '__'), '.', '_') }' // May only be alphanumeric characters & underscores. The upload will replace '_' with '.' and '__' with '-'. E.g., Install__LinuxPowerShell_sh will be Install-LinuxPowerShell.sh
      value: file.?value
      secureValue: file.?secureValue
    })
    arguments: ' -StorageAccountName "${assetsStorageAccount_existing!.name}" -TargetContainer "${assetsStorageAccountContainerName}" -SubscriptionId "${split(assetsStorageAccount_existing!.id, '/')[2]}"'
    timeout: 'PT30M'
    cleanupPreference: 'Always'
    location: location
    storageAccountResourceId: dsStorageAccount_existing.id
    subnetResourceIds: [
      deploymentScriptSubnet.id
    ]
  }
  dependsOn: [
    // Conditionally required
    rg
    assetsStorageAccount
    dsMsi
    dsStorageAccount
    vnet
  ]
}

// ================== //
//   END: ONLY BASE   //
////////////////////////

///////////////////////////
//   START: ONLY IMAGE   //
// ===================== //

// Image template
module imageTemplate 'br/public:avm/res/virtual-machine-images/image-template:0.6.1' = if (deploymentsToPerform == 'All' || deploymentsToPerform == 'Only assets & image' || deploymentsToPerform == 'Only image') {
  name: '${deployment().name}-it'
  scope: targetResourceGroup
  params: {
    customizationSteps: imageTemplateCustomizationSteps
    imageSource: imageTemplateImageSource
    name: imageTemplateName
    enableTelemetry: enableTelemetry
    vmSize: imageTemplateVmSize
    managedIdentities: {
      userAssignedResourceIds: [
        imageMsi_existing.id
      ]
    }
    distributions: [
      {
        type: 'SharedImage'
        sharedImageGalleryImageDefinitionResourceId: galleryImageDefinition.id
      }
    ]
    vnetConfig: {
      subnetResourceId: imageSubnet.id
      containerInstanceSubnetResourceId: imageContainerInstanceSubnet.?id
    }
    location: location
    stagingResourceGroupResourceId: imageTemplateRg_existing.?id
    roleAssignments: imageTemplateRoleAssignmentsOverride ?? [
      {
        roleDefinitionIdOrName: 'Contributor'
        principalId: deploymentScriptManagedIdentityPrincipalId
        principalType: 'ServicePrincipal'
      }
    ]
  }
  dependsOn: [
    rg
    imageTemplateRg
    storageAccount_upload
    imageMSI_build_rg_rbac
    imageMSI
    azureComputeGallery
    vnet
  ]
}

// Deployment script to trigger image build
module imageTemplate_trigger 'br/public:avm/res/resources/deployment-script:0.5.2' = if (deploymentsToPerform == 'All' || deploymentsToPerform == 'Only assets & image' || deploymentsToPerform == 'Only image') {
  name: '${deployment().name}-imageTemplate-trigger-ds'
  scope: targetResourceGroup
  params: {
    name: '${imageTemplateDeploymentScriptName}-${formattedTime}-${imageTemplate!.outputs.name}'
    kind: 'AzurePowerShell'
    azPowerShellVersion: '12.0'
    managedIdentities: {
      userAssignedResourceIds: [
        dsMsi_existing.id
      ]
    }
    enableTelemetry: enableTelemetry
    scriptContent: 'Set-AzContext -Subscription ${split(targetResourceGroup.id, '/')[2]}; ${imageTemplate!.outputs.runThisCommand}'
    timeout: 'PT30M'
    cleanupPreference: 'Always'
    location: location
    storageAccountResourceId: dsStorageAccount_existing.id
    subnetResourceIds: [
      deploymentScriptSubnet.id
    ]
  }
  dependsOn: [
    // Always required
    // imageTemplate
    // Conditionally required
    rg
    // dsMsi
    dsStorageAccount
    storageAccount_upload
    vnet
  ]
}

module imageTemplate_wait 'br/public:avm/res/resources/deployment-script:0.5.2' = if (waitForImageBuild && (deploymentsToPerform == 'All' || deploymentsToPerform == 'Only assets & image' || deploymentsToPerform == 'Only image')) {
  name: '${deployment().name}-imageTemplate-wait-ds'
  scope: targetResourceGroup
  params: {
    name: '${waitDeploymentScriptName}-${formattedTime}'
    kind: 'AzurePowerShell'
    azPowerShellVersion: '12.0'
    managedIdentities: {
      userAssignedResourceIds: [
        dsMsi_existing.id
      ]
    }
    scriptContent: loadTextContent('../../../../utilities/e2e-template-assets/scripts/Wait-ForImageBuild.ps1')
    arguments: ' -ImageTemplateName "${imageTemplate!.outputs.name}" -ResourceGroupName "${targetResourceGroup.name}" -SubscriptionId "${split(targetResourceGroup.id, '/')[2]}"'
    timeout: waitForImageBuildTimeout
    cleanupPreference: 'Always'
    location: location
    storageAccountResourceId: dsStorageAccount_existing.id
    subnetResourceIds: [
      deploymentScriptSubnet.id
    ]
    enableTelemetry: enableTelemetry
  }
  dependsOn: [
    imageTemplate_trigger
    rg
    vnet
    dsStorageAccount
    // dsMsi
  ]
}

// ============================= //
//   END: ALL                    //
//   END: ONLY ASSETS  & IMAGE   //
//   END: ONLY IMAGE             //
///////////////////////////////////

// =============== //
//   Definitions   //
// =============== //
@export()
@description('The type for specifying the storage account files to upload.')
type storageAccountFilesToUploadType = {
  @description('Required. The name of the environment variable.')
  name: string

  @description('Optional. The value of the secure environment variable.')
  @secure()
  secureValue: string?

  @description('Optional. The value of the environment variable.')
  value: string?
}
