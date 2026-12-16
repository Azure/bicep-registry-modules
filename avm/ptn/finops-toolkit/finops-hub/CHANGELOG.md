# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/ptn/finops-toolkit/finops-hub/CHANGELOG.md).

## 0.2.0

### Changes

- Upgraded the embedded FinOps hub implementation from Toolkit 0.3 to Toolkit v15
- Added Azure Data Explorer, Microsoft Fabric, managed exports, recommendations, remote hubs, and retention settings
- Added opt-in NAT Gateway egress for private hubs and private Azure Files access for deployment scripts
- Preserved existing retention settings when retention parameters are omitted on redeploy
- Added Azure Data Explorer outputs and retained exportScopes as a compatibility alias for scopesToMonitor
- Defaulted Data Explorer to one node for dev/test SKUs and two nodes for standard SKUs
- Preserved the upstream Key Vault 2026-02-01 API and metadata-driven telemetry prefix

### Breaking Changes

- Updated the FinOps hub storage paths, datasets, schemas, pipelines, and triggers to the Toolkit v15 implementation
- Removed the obsolete configContainer, exportContainer, ingestionContainer, and convertToParquet parameters
- Enabled managed exports by default; they require role assignment permissions on the storage account

## 0.1.2

### Changes

- Updated Key Vault API references to `2026-02-01`.
- Updated the Key Vault module dependency to `0.14.2`.
- Adapted secret inputs without changing stored values or access policies.
- Corrected the existing `hubName` description to identify the required parameter.

### Breaking Changes

- None

## 0.1.1

### Changes

- Initial version
- Updated ReadMe with AzAdvertizer reference

### Breaking Changes

- None
