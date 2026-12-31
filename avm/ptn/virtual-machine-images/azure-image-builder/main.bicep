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

@description('Optional. The name of the storage account to be used by deployment scripts. Required to use them with private networking.')
param deploymentScriptStorageAccountName string?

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

@nullIfNotFound()
resource dsMsi_existing 'Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30' existing = {
  name: last(split(existingDeploymentScriptManagedIdentityResourceId ?? '', '/'))
  scope: resourceGroup(
    split(existingDeploymentScriptManagedIdentityResourceId ?? '', '/')[2],
    split(existingDeploymentScriptManagedIdentityResourceId ?? '', '/')[4]
  )
}

@nullIfNotFound()
resource imageMsi_existing 'Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30' existing = {
  name: last(split(existingImageManagedIdentityResourceId ?? '', '/'))
  scope: resourceGroup(
    split(existingImageManagedIdentityResourceId ?? '', '/')[2],
    split(existingImageManagedIdentityResourceId ?? '', '/')[4]
  )
}

// =========== //
// Validations //
// =========== //
var resolvedResourceGroupName = !empty(existingResourceGroupResourceId) || !empty(resourceGroupName)
  ? resourceGroupName ?? last(split(existingResourceGroupResourceId ?? '', '/'))
  : ('Either `existingResourceGroupResourceId` or `resourceGroupName` must be specified.')
var resolvedComputeGalleryName = !empty(existingComputeGalleryResourceId) || !empty(computeGalleryName)
  ? computeGalleryName ?? last(split(existingComputeGalleryResourceId ?? '', '/'))
  : ('Either `existingComputeGalleryResourceId` or `computeGalleryName` must be specified.')
var resolvedVirtualNetworkName = !empty(existingVirtualNetworkResourceId) || !empty(virtualNetworkName)
  ? virtualNetworkName ?? last(split(existingVirtualNetworkResourceId ?? '', '/'))
  : ('Either `existingVirtualNetworkResourceId` or `virtualNetworkName` must be specified.')
var resolvedDeploymentScriptStorageAccountName = !empty(existingDeploymentScriptStorageAccountResourceId) || !empty(deploymentScriptStorageAccountName)
  ? deploymentScriptStorageAccountName ?? last(split(existingDeploymentScriptStorageAccountResourceId ?? '', '/'))
  : ('Either `existingDeploymentScriptStorageAccountResourceId` or `deploymentScriptStorageAccountName` must be specified.')
var resolvedDeploymentScriptMSIName = !empty(existingDeploymentScriptManagedIdentityResourceId) || !empty(deploymentScriptManagedIdentityName)
  ? deploymentScriptManagedIdentityName ?? last(split(existingDeploymentScriptManagedIdentityResourceId ?? '', '/'))
  : ('Either `existingDeploymentScriptManagedIdentityResourceId` or `deploymentScriptManagedIdentityName` must be specified.')
var resolvedAssetsStorageAccountName = !empty(existingAssetsStorageAccountResourceId) || !empty(assetsStorageAccountName)
  ? assetsStorageAccountName ?? last(split(existingAssetsStorageAccountResourceId ?? '', '/'))
  : null // Not a required resource
var resolvedImageMSIName = !empty(existingImageManagedIdentityResourceId) || !empty(imageManagedIdentityName)
  ? imageManagedIdentityName ?? last(split(existingImageManagedIdentityResourceId ?? '', '/'))
  : ('Either `existingImageManagedIdentityResourceId` or `imageManagedIdentityName` must be specified.')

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
resource rg 'Microsoft.Resources/resourceGroups@2025-04-01' = if ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base') && empty(existingResourceGroupResourceId)) {
  name: resourceGroupName
  location: location
}

// Optional Image Staging RG
resource imageTemplateRg 'Microsoft.Resources/resourceGroups@2025-04-01' = if ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base') && empty(existingImageTemplateResourceGroupResourceId) && !empty(imageTemplateResourceGroupName)) {
  name: imageTemplateResourceGroupName
  location: location
}

// User Assigned Identity (MSI)
module dsMsi 'br/public:avm/res/managed-identity/user-assigned-identity:0.6.0' = if ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base') && empty(existingDeploymentScriptManagedIdentityResourceId)) {
  name: '${deployment().name}-ds-msi'
  scope: resourceGroup(resolvedResourceGroupName)
  params: {
    name: deploymentScriptManagedIdentityName
    location: location
    enableTelemetry: enableTelemetry
  }
  dependsOn: [
    rg
  ]
}

module imageMSI 'br/public:avm/res/managed-identity/user-assigned-identity:0.6.0' = if ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base') && empty(existingImageManagedIdentityResourceId)) {
  name: '${deployment().name}-image-msi'
  scope: resourceGroup(resolvedResourceGroupName)
  params: {
    name: resolvedImageMSIName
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
  ]): if ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base') && empty(existingImageTemplateResourceGroupResourceId) && !empty(imageTemplateResourceGroupName)) {
    scope: imageTemplateRg
    name: index == 0
      ? '${deployment().name}-image-msi-rbac-build-rg'
      : '${deployment().name}-image-msi-rbac-build-rg-${index}'
    params: {
      name: roleAssignment.?name
      principalId: roleAssignment.?principalId ?? (!empty(existingImageManagedIdentityResourceId)
        ? imageMsi_existing!.properties.principalId
        : imageMSI!.outputs.principalId)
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
module azureComputeGallery 'br/public:avm/res/compute/gallery:0.9.5' = if ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base') && empty(existingComputeGalleryResourceId)) {
  name: '${deployment().name}-acg'
  scope: resourceGroup(resolvedResourceGroupName)
  params: {
    name: resolvedComputeGalleryName
    images: computeGalleryImageDefinitions ?? fail('Provide computeGalleryImageDefinitions when creating a gallery.')
    location: location
    enableTelemetry: enableTelemetry
    roleAssignments: computeGalleryRoleAssignmentsOverride ?? [
      {
        principalId: !empty(existingImageManagedIdentityResourceId)
          ? imageMsi_existing!.properties.principalId
          : imageMSI!.outputs.principalId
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
module vnet 'br/public:avm/res/network/virtual-network:0.11.0' = if ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base') && empty(existingVirtualNetworkResourceId)) {
  name: '${deployment().name}-vnet'
  scope: resourceGroup(resolvedResourceGroupName)
  params: {
    name: resolvedVirtualNetworkName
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
        principalId: !empty(existingImageManagedIdentityResourceId)
          ? imageMsi_existing!.properties.principalId
          : imageMSI!.outputs.principalId
        roleDefinitionIdOrName: 'Network Contributor' // Required to use private networking (ref: https://learn.microsoft.com/en-us/azure/virtual-machines/linux/image-builder-permissions-cli#permission-to-customize-images-on-your-virtual-networks)
        principalType: 'ServicePrincipal'
      }
    ]
  }
  dependsOn: [
    rg
  ]
}

// Assets Storage Account (if needed)
module assetsStorageAccount 'br/public:avm/res/storage/storage-account:0.33.4' = if ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base') && empty(existingAssetsStorageAccountResourceId) && !empty(assetsStorageAccountName)) {
  name: '${deployment().name}-files-sa'
  scope: resourceGroup(resolvedResourceGroupName)
  params: {
    name: resolvedAssetsStorageAccountName!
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
              principalId: !empty(existingDeploymentScriptManagedIdentityResourceId)
                ? dsMsi_existing!.properties.principalId
                : dsMsi!.outputs.principalId
              principalType: 'ServicePrincipal'
            }
            {
              // Allow image MSI to access storage account container to read files - DO NOT REMOVE
              roleDefinitionIdOrName: 'Storage Blob Data Reader' // 'Storage Blob Data Reader'
              principalId: !empty(existingImageManagedIdentityResourceId)
                ? imageMsi_existing!.properties.principalId
                : imageMSI!.outputs.principalId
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
module dsStorageAccount 'br/public:avm/res/storage/storage-account:0.33.4' = if ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base') && empty(existingDeploymentScriptStorageAccountResourceId)) {
  name: '${deployment().name}-ds-sa'
  scope: resourceGroup(resolvedResourceGroupName)
  params: {
    name: resolvedDeploymentScriptStorageAccountName
    skuName: deploymentScriptStorageAccountSkuName
    allowSharedKeyAccess: true // May not be disabled to allow deployment script to access storage account files
    enableTelemetry: enableTelemetry
    roleAssignments: deploymentScriptStorageAccountRoleAssignmentsOverride ?? [
      {
        // Allow MSI to leverage the storage account for private networking of container instance
        // ref: https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/deployment-script-bicep#access-private-virtual-network
        roleDefinitionIdOrName: 'Storage File Data Privileged Contributor'
        principalId: !empty(existingDeploymentScriptManagedIdentityResourceId)
          ? dsMsi_existing!.properties.principalId
          : dsMsi!.outputs.principalId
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
          id: !empty(existingVirtualNetworkResourceId)
            ? '${existingVirtualNetworkResourceId}/subnets/${deploymentScriptSubnetName}'
            : resourceId(
                subscription().subscriptionId,
                resourceGroupName,
                'Microsoft.Network/virtualNetworks/subnets',
                virtualNetworkName,
                deploymentScriptSubnetName
              )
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

// Upload storage account files (if needed)
module storageAccount_upload 'br/public:avm/res/resources/deployment-script:0.5.2' = if ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base' || deploymentsToPerform == 'Only assets & image') && !empty(resolvedAssetsStorageAccountName)) {
  name: '${deployment().name}-storage-upload-ds'
  scope: resourceGroup(resolvedResourceGroupName)
  params: {
    name: '${storageDeploymentScriptName}-${formattedTime}'
    kind: 'AzurePowerShell'
    azPowerShellVersion: '12.0'
    enableTelemetry: enableTelemetry
    managedIdentities: {
      userAssignedResourceIds: [
        !empty(existingDeploymentScriptManagedIdentityResourceId)
          ? existingDeploymentScriptManagedIdentityResourceId!
          : resourceId(
              subscription().subscriptionId,
              resourceGroupName,
              'Microsoft.ManagedIdentity/userAssignedIdentities',
              resolvedDeploymentScriptMSIName
            )
      ]
    }
    scriptContent: loadTextContent('../../../../utilities/e2e-template-assets/scripts/Set-StorageContainerContentByEnvVar.ps1')
    environmentVariables: map(storageAccountFilesToUpload ?? [], file => {
      name: '__SCRIPT__${replace(replace(file.name, '-', '__'), '.', '_') }' // May only be alphanumeric characters & underscores. The upload will replace '_' with '.' and '__' with '-'. E.g., Install__LinuxPowerShell_sh will be Install-LinuxPowerShell.sh
      value: file.?value
      secureValue: file.?secureValue
    })
    arguments: ' -StorageAccountName "${resolvedAssetsStorageAccountName}" -TargetContainer "${assetsStorageAccountContainerName}" -SubscriptionId "${subscription().subscriptionId}"'
    timeout: 'PT30M'
    cleanupPreference: 'Always'
    location: location
    storageAccountResourceId: !empty(existingDeploymentScriptStorageAccountResourceId)
      ? existingDeploymentScriptStorageAccountResourceId
      : resourceId(
          subscription().subscriptionId,
          resourceGroupName,
          'Microsoft.Storage/storageAccounts',
          resolvedDeploymentScriptStorageAccountName
        )
    subnetResourceIds: [
      !empty(existingVirtualNetworkResourceId)
        ? '${existingVirtualNetworkResourceId}/subnets/${deploymentScriptSubnetName}'
        : resourceId(
            subscription().subscriptionId,
            resourceGroupName,
            'Microsoft.Network/virtualNetworks/subnets',
            virtualNetworkName,
            deploymentScriptSubnetName
          )
    ]
  }
  dependsOn: [
    // Conditionally required
    rg
    assetsStorageAccount
    dsMsi! // In case the resource is created during the deployment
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
  scope: resourceGroup(resolvedResourceGroupName)
  params: {
    customizationSteps: imageTemplateCustomizationSteps
    imageSource: imageTemplateImageSource
    name: imageTemplateName
    enableTelemetry: enableTelemetry
    vmSize: imageTemplateVmSize
    managedIdentities: {
      userAssignedResourceIds: []
    }
    distributions: [
      {
        type: 'SharedImage'
        sharedImageGalleryImageDefinitionResourceId: !empty(existingComputeGalleryResourceId)
          ? '${existingComputeGalleryResourceId}/images/${computeGalleryImageDefinitionName}'
          : resourceId(
              subscription().subscriptionId,
              resourceGroupName,
              'Microsoft.Compute/galleries/images',
              computeGalleryName!,
              computeGalleryImageDefinitionName
            )
      }
    ]
    vnetConfig: {
      subnetResourceId: resourceId(
        subscription().subscriptionId,
        resourceGroupName,
        'Microsoft.Network/virtualNetworks/subnets',
        virtualNetworkName,
        imageSubnetName
      )
      ...(!empty(imageContainerInstanceSubnetName)
        ? {
            containerInstanceSubnetResourceId: resourceId(
              subscription().subscriptionId,
              resourceGroupName,
              'Microsoft.Network/virtualNetworks/subnets',
              virtualNetworkName,
              imageContainerInstanceSubnetName
            )
          }
        : {})
    }
    location: location
    stagingResourceGroupResourceId: !empty(imageTemplateResourceGroupName)
      ? subscriptionResourceId(
          subscription().subscriptionId,
          'Microsoft.Resources/resourceGroups',
          imageTemplateResourceGroupName
        )
      : null
    roleAssignments: imageTemplateRoleAssignmentsOverride ?? [
      {
        roleDefinitionIdOrName: 'Contributor'
        principalId: !empty(existingDeploymentScriptManagedIdentityResourceId)
          ? dsMsi_existing!.properties.principalId
          : dsMsi!.outputs.principalId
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
  scope: resourceGroup(resolvedResourceGroupName)
  params: {
    name: '${imageTemplateDeploymentScriptName}-${formattedTime}-${imageTemplate!.outputs.name}'
    kind: 'AzurePowerShell'
    azPowerShellVersion: '12.0'
    managedIdentities: {
      userAssignedResourceIds: [
        !empty(existingDeploymentScriptManagedIdentityResourceId)
          ? existingDeploymentScriptManagedIdentityResourceId!
          : resourceId(
              subscription().subscriptionId,
              resourceGroupName,
              'Microsoft.ManagedIdentity/userAssignedIdentities',
              resolvedDeploymentScriptMSIName
            )
      ]
    }
    enableTelemetry: enableTelemetry
    scriptContent: 'Set-AzContext -Subscription ${subscription().subscriptionId}; ${imageTemplate!.outputs.runThisCommand}'
    timeout: 'PT30M'
    cleanupPreference: 'Always'
    location: location
    storageAccountResourceId: !empty(existingDeploymentScriptStorageAccountResourceId)
      ? existingDeploymentScriptStorageAccountResourceId
      : resourceId(
          subscription().subscriptionId,
          resourceGroupName,
          'Microsoft.Storage/storageAccounts',
          resolvedDeploymentScriptStorageAccountName
        )
    subnetResourceIds: [
      !empty(existingVirtualNetworkResourceId)
        ? '${existingVirtualNetworkResourceId}/subnets/${deploymentScriptSubnetName}'
        : resourceId(
            subscription().subscriptionId,
            resourceGroupName,
            'Microsoft.Network/virtualNetworks/subnets',
            virtualNetworkName,
            deploymentScriptSubnetName
          )
    ]
  }
  dependsOn: [
    // Always required
    // imageTemplate
    // Conditionally required
    rg
    dsMsi! // In case the resource is created during the deployment
    dsStorageAccount
    storageAccount_upload
    vnet
  ]
}

module imageTemplate_wait 'br/public:avm/res/resources/deployment-script:0.5.2' = if (waitForImageBuild && (deploymentsToPerform == 'All' || deploymentsToPerform == 'Only assets & image' || deploymentsToPerform == 'Only image')) {
  name: '${deployment().name}-imageTemplate-wait-ds'
  scope: resourceGroup(resolvedResourceGroupName)
  params: {
    name: '${waitDeploymentScriptName}-${formattedTime}'
    kind: 'AzurePowerShell'
    azPowerShellVersion: '12.0'
    managedIdentities: {
      userAssignedResourceIds: [
        !empty(existingDeploymentScriptManagedIdentityResourceId)
          ? existingDeploymentScriptManagedIdentityResourceId!
          : resourceId(
              subscription().subscriptionId,
              resourceGroupName,
              'Microsoft.ManagedIdentity/userAssignedIdentities',
              resolvedDeploymentScriptMSIName
            )
      ]
    }
    scriptContent: loadTextContent('../../../../utilities/e2e-template-assets/scripts/Wait-ForImageBuild.ps1')
    arguments: ' -ImageTemplateName "${imageTemplate!.outputs.name}" -ResourceGroupName "${resourceGroupName}" -SubscriptionId "${subscription().subscriptionId}"'
    timeout: waitForImageBuildTimeout
    cleanupPreference: 'Always'
    location: location
    storageAccountResourceId: !empty(existingDeploymentScriptStorageAccountResourceId)
      ? existingDeploymentScriptStorageAccountResourceId
      : resourceId(
          subscription().subscriptionId,
          resourceGroupName,
          'Microsoft.Storage/storageAccounts',
          resolvedDeploymentScriptStorageAccountName
        )
    subnetResourceIds: [
      !empty(existingVirtualNetworkResourceId)
        ? '${existingVirtualNetworkResourceId}/subnets/${deploymentScriptSubnetName}'
        : resourceId(
            subscription().subscriptionId,
            resourceGroupName,
            'Microsoft.Network/virtualNetworks/subnets',
            virtualNetworkName,
            deploymentScriptSubnetName
          )
    ]
    enableTelemetry: enableTelemetry
  }
  dependsOn: [
    imageTemplate_trigger
    rg
    vnet
    dsStorageAccount
    dsMsi! // In case the resource is created during the deployment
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

// ======= //
// Outputs //
// ======= //

@description('The resource ID of the primary resource group.')
output resourceGroupResourceId string? = existingResourceGroupResourceId ?? ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base')
  ? rg.id
  : null)

@description('The resource ID of the image template resource group.')
output imageTemplateResourceGroupResourceId string? = existingImageTemplateResourceGroupResourceId ?? ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base')
  ? imageTemplateRg.id
  : null)

@description('The resource ID of the compute gallery.')
output computeGalleryResourceId string? = existingComputeGalleryResourceId ?? ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base')
  ? azureComputeGallery!.outputs.resourceId
  : null)

@description('The resource ID of the created image template.')
output imageTemplateResourceId string? = (deploymentsToPerform == 'All' || deploymentsToPerform == 'Only assets & image' || deploymentsToPerform == 'Only image')
  ? imageTemplate!.outputs.resourceId
  : null

@description('The resource ID of the virtual network.')
output vnetResourceId string? = existingVirtualNetworkResourceId ?? ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base')
  ? vnet!.outputs.resourceId
  : null)
@description('The resource ID of the assets storage account.')
output assetsStorageAccountResourceId string? = existingAssetsStorageAccountResourceId ?? (((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base') && !empty(assetsStorageAccountName))
  ? assetsStorageAccount!.outputs.resourceId
  : null)

@description('The resource ID of the deployment script storage account.')
output deploymentScriptStrorageAccountResourceId string? = existingDeploymentScriptStorageAccountResourceId ?? ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base')
  ? dsStorageAccount!.outputs.resourceId
  : null)

@description('The resource ID of the image managed identity.')
output imageManagedIdentityResourceId string? = existingImageManagedIdentityResourceId ?? ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base')
  ? imageMSI!.outputs.resourceId
  : null)

@description('The resource ID of the deployment script managed identity.')
output deploymentScriptManagedIdentityResourceId string? = existingDeploymentScriptManagedIdentityResourceId ?? ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base')
  ? dsMsi!.outputs.resourceId
  : null)

@description('The resource ID of the assets uploading deployment script.')
output assetsUploadDeploymentScriptResourceId string? = ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base' || deploymentsToPerform == 'Only assets & image') && !empty(resolvedAssetsStorageAccountName))
  ? storageAccount_upload!.outputs.resourceId
  : null

@description('The deployment script logs of the assets uploading deployment script.')
output assetsUploadDeploymentScriptLogs string[]? = ((deploymentsToPerform == 'All' || deploymentsToPerform == 'Only base' || deploymentsToPerform == 'Only assets & image') && !empty(resolvedAssetsStorageAccountName))
  ? storageAccount_upload!.outputs.deploymentScriptLogs
  : null

@description('The resource ID of the image template triggering deployment script.')
output imageTemplateTriggerDeploymentScriptResourceId string? = (deploymentsToPerform == 'All' || deploymentsToPerform == 'Only assets & image' || deploymentsToPerform == 'Only image')
  ? imageTemplate_trigger!.outputs.resourceId
  : null

@description('The deployment script logs of the image template triggering deployment script.')
output imageTemplateTriggerDeploymentScriptLogs string[]? = (deploymentsToPerform == 'All' || deploymentsToPerform == 'Only assets & image' || deploymentsToPerform == 'Only image')
  ? imageTemplate_trigger!.outputs.deploymentScriptLogs
  : null

@description('The resource ID of the image template build waiting deployment script.')
output imageTemplateWaitDeploymentScriptResourceId string? = (waitForImageBuild && (deploymentsToPerform == 'All' || deploymentsToPerform == 'Only assets & image' || deploymentsToPerform == 'Only image'))
  ? imageTemplate_wait!.outputs.resourceId
  : null

@description('The deployment script logs of the image template build waiting deployment script.')
output imageTemplateWaitDeploymentScriptLogs string[]? = (waitForImageBuild && (deploymentsToPerform == 'All' || deploymentsToPerform == 'Only assets & image' || deploymentsToPerform == 'Only image'))
  ? imageTemplate_wait!.outputs.deploymentScriptLogs
  : null
