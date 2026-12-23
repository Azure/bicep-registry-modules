# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/res/storage/storage-account/file-service/CHANGELOG.md).

## 0.2.3

### Changes

- Updated file service input type references (`protocolSettings` and `shareDeleteRetentionPolicy`) to use `Microsoft.Storage/storageAccounts/fileServices@2025-06-01`.

### Breaking Changes

- None

## 0.2.2

### Changes

- Fixed file share creation on StandardV2 storage accounts by omitting the default access tier.

### Breaking Changes

- None

## 0.2.1

### Changes

- Regenerated ARM template artifacts with Bicep 0.48.1 without changing resource configuration.

### Breaking Changes

- None

## 0.2.0

### Changes

- None

### Breaking Changes

- Updated the diagnostic implementation to avoid automatically enabling both metrics and logs when only one is specified.

## 0.1.0

### Changes

- Initial version

### Breaking Changes

- None
