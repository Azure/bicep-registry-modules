# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/res/storage/storage-account/blob-service/CHANGELOG.md).

## 0.2.2

### Changes

- Aligned `allowPermanentDelete` in `deleteRetentionPolicy` and `containerDeleteRetentionPolicy` with the values the service returns, so `what-if` no longer reports a change for them after deployment. The deployed behaviour is unchanged.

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
