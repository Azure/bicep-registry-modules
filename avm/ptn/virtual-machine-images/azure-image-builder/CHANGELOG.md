# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/ptn/virtual-machine-images/azure-image-builder/CHANGELOG.md).

## 0.2.3

### Changes

- Added optional role assignment overrides for the image template, build resource group, Azure Compute Gallery, virtual network, assets storage account container, and deployment script storage account. Omitted overrides retain the default assignments. The parameters follow the pattern `<ImpactedResource>RoleAssignmentsOverride`.
- Added optional resource IDs to reuse either resource group, either managed identity, the gallery, virtual network, and either storage account without modifying reused resources or their configuration.
- Resolved resource IDs and child resources through typed `existing` declarations and symbolic references.
- Removed resource group alias self-dependencies while preserving deployment ordering, and corrected image identity selection for partial deployment modes.
- Added independent `assetsStorageAccountSkuName` and `deploymentScriptStorageAccountSkuName` parameters defaulting to `Standard_LRS` instead of the inherited `Standard_GRS`.
- Added `imageTemplateVmSize` to configure the image build VM size, defaulting to `Standard_D2s_v5`.

### Breaking Changes

- None

## 0.2.2

### Changes

- Removed icon from parameter description that can conflict with upstream tools
- Updated ReadMe with AzAdvertizer reference

### Breaking Changes

- None

## 0.2.1

### Changes

- Added disclaimer for `storageAccountFilesToUpload` parameter to **not** upload files containing emojis (🍪) as they may cause problems when loaded into the environment of the uploading deployment script.
- Updated to latest Compute Gallery version `0.9.3` to incorporate a disclaimer for DevBox-tailored images

### Breaking Changes

- None

## 0.2.0

### Changes

- Updated to latest AVM versions
- Adjusted image template deployment to make use of the of the `vnetConfig` parameter's `containerInstanceSubnetResourceId` property of the `avm/res/virtual-machine-images/image-template` version `0.6.0` by adding the optional parameters
  - `imageContainerInstanceSubnetName`
  - `imagecontainerInstanceSubnetAddressPrefix`
  If you **don't** want to make use of the container instance subnet, pass the `imagecontainerInstanceSubnetAddressName` parameter as empty(`''`) into the deployment to override its default
- Added type to `imageTemplateImageSource` parameter.
- Updated the deployment of the image template MSI permissions to not configure the `Contributor` role on both the primary & build resource groups but instead granting it
  - `Contributor` only on the build resource group (to deploy the required resources during the image build),
  - `Contributor` on the Compute Gallery (to distribute images to the gallery)
  - `Network Contributor` on the Virtual Network (to deploy the required resource during the image build into the corresponding subnets)
- Removed now redundant conditions in conditional properties referencing other modules that were required to prevent Bicep from evaluating outputs of conditionally-deployed resources. Reference of the bugfix issue: [ref](https://github.com/Azure/bicep/issues/2371)
- Added the conscious configuration of the intended subscription to the deployment scripts logic to avoid issues with identities that have access to multiple subscriptions.
- Removed/disabled several redundant dependencies

### Breaking Changes

- None

## 0.1.6

### Changes

- Initial version

### Breaking Changes

- None
