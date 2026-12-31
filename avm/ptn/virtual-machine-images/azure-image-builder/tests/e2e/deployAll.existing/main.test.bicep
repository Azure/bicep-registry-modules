targetScope = 'subscription'

metadata name = 'Deploying with existing resources'
metadata description = 'This instance reuses all base resources by resource ID with the All deployment mode, updating only the assets and building the image with an image template role assignment override.'

@description('Optional. The name of the resource group to deploy for testing purposes.')
@maxLength(90)
param resourceGroupName string = 'dep-${namePrefix}-virtualmachineimages.azureimagebuilder-${serviceShort}-rg'

@description('Optional. The location to deploy resource group to.')
param resourceLocation string = deployment().location

@description('Optional. A short identifier for the kind of deployment. Should be kept short to not run into resource-name length-constraints.')
param serviceShort string = 'apvmiaibex'

@description('Optional. A token to inject into the name of each resource. This value can be automatically injected by the CI.')
param namePrefix string = '#_namePrefix_#'

// ============ //
// Dependencies //
// ============ //

// General resources
// =================
module nestedDependencies 'dependencies.bicep' = {
  name: '${uniqueString(deployment().name, resourceLocation)}-nestedDependencies'
  params: {
    computeGalleryName: 'dep${namePrefix}gal${serviceShort}'
    deploymentScriptManagedIdentityName: 'dep-${namePrefix}-ds-msi-${serviceShort}'
    imageManagedIdentityName: 'dep-${namePrefix}-it-msi-${serviceShort}'
    resourceGroupName: resourceGroupName
    imageTemplateResourceGroupName: '${resourceGroupName}-image-build'
    virtualNetworkName: 'dep-${namePrefix}-vnet-${serviceShort}'
    deploymentScriptStorageAccountName: 'dep${namePrefix}dsst${serviceShort}'
    assetsStorageAccountName: 'dep${namePrefix}ast${serviceShort}'
    location: resourceLocation
  }
}

var exampleScriptName = 'exampleScript.sh'

// No idempotency test as we don't want to bake 2 images.
module testDeployment '../../../main.bicep' = {
  name: '${uniqueString(deployment().name, resourceLocation)}-test-${serviceShort}'
  params: {
    deploymentsToPerform: 'All'
    existingResourceGroupResourceId: nestedDependencies.outputs.resourceGroupResourceId
    existingImageTemplateResourceGroupResourceId: nestedDependencies.outputs.imageTemplateResourceGroupResourceId
    existingComputeGalleryResourceId: nestedDependencies.outputs.computeGalleryResourceId
    existingVirtualNetworkResourceId: nestedDependencies.outputs.virtualNetworkResourceId
    existingAssetsStorageAccountResourceId: nestedDependencies.outputs.assetsStorageAccountResourceId
    existingDeploymentScriptManagedIdentityResourceId: nestedDependencies.outputs.deploymentScriptManagedIdentityResourceId
    existingDeploymentScriptStorageAccountResourceId: nestedDependencies.outputs.deploymentScriptStorageAccountResourceId
    existingImageManagedIdentityResourceId: nestedDependencies.outputs.imageManagedIdentityResourceId
    location: resourceLocation
    computeGalleryImageDefinitionName: nestedDependencies.outputs.computeGalleryImageDefinitions[0].name
    assetsStorageAccountContainerName: nestedDependencies.outputs.assetsStorageAccountContainerName
    deploymentScriptSubnetName: nestedDependencies.outputs.deploymentScriptSubnetName
    imageSubnetName: nestedDependencies.outputs.imageSubnetName
    imageContainerInstanceSubnetName: nestedDependencies.outputs.containerInstanceSubnetName
    imageTemplateRoleAssignmentsOverride: [
      {
        roleDefinitionIdOrName: 'Contributor'
        principalId: nestedDependencies.outputs.deploymentScriptManagedIdentityPrincipalId
        principalType: 'ServicePrincipal'
        description: 'Custom image template role assignment for the deployment script identity.'
      }
    ]
    imageTemplateCustomizationSteps: [
      {
        type: 'Shell'
        name: 'Example script'
        scriptUri: 'https://${nestedDependencies.outputs.assetsStorageAccountName}.blob.${az.environment().suffixes.storage}/${nestedDependencies.outputs.assetsStorageAccountContainerName}/${exampleScriptName}'
      }
    ]
    imageTemplateImageSource: {
      type: 'PlatformImage'
      publisher: 'canonical'
      offer: 'ubuntu-24_04-lts'
      sku: 'server'
      version: 'latest'
    }
    storageAccountFilesToUpload: [
      {
        name: exampleScriptName
        value: loadTextContent('../deployOnlyAssetsAndImage/scripts/${exampleScriptName}')
      }
    ]
  }
}
