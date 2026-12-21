# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/res/cognitive-services/account/CHANGELOG.md).

## 0.20.0

### Changes

- Removed the `${name}-deployments` default for `deployments[*].name`, which caused a template validation error (`... is defined multiple times in a template`) as soon as more than one model deployment was specified (fixes [#4794](https://github.com/Azure/bicep-registry-modules/issues/4794)).

### Breaking Changes

- The `name` property of the `deployments` parameter items is now required, as each `Microsoft.CognitiveServices/accounts/deployments` resource must have a unique name. Specify an explicit name for every model deployment.

## 0.19.3

### Changes

- Fixed concurrent key reads and account child writes by waiting for model deployments and commitment plans before fetching keys for outputs or Key Vault export.

### Breaking Changes

- None

## 0.19.2

### Changes

- Updated `Microsoft.KeyVault/vaults` and `Microsoft.KeyVault/vaults/secrets` API versions from `2025-05-01` to `2026-02-01`.

### Breaking Changes

- None

## 0.19.1

### Changes

- Added the customer-managed key's user-assigned identity to the resource's managed identities.
- Updated the Key Vault API version used for customer-managed key references.

### Breaking Changes

- None

## 0.19.0

### Changes

- Added optional `modelProviderData` (`organizationName`, `countryCode`, `industry`) to `deploymentType`, and project it onto `Microsoft.CognitiveServices/accounts/deployments`. This carries the model-provider attestation that the Cognitive Services RP requires for partner models such as Anthropic Claude (`model.format == 'Anthropic'`), which it uses to auto-accept the partner's Azure Marketplace offer (fixes [#7197](https://github.com/Azure/bicep-registry-modules/issues/7197)). Documented in [Deploy and use Claude on Microsoft Foundry](https://learn.microsoft.com/en-us/azure/developer/ai/how-to/deploy-claude-foundry#terms-of-use); the `industry` enum values come from the same source. The property is not yet reflected in the resource's public OpenAPI spec ([Azure/azure-rest-api-specs#43610](https://github.com/Azure/azure-rest-api-specs/issues/43610)), so its exact shape may still change once the spec catches up

### Breaking Changes

- None.

## 0.18.0

### Changes

- Bumped the `Microsoft.CognitiveServices/accounts/deployments` API version from `@2025-06-01` to `@2026-05-01`, the minimum version verified to accept `properties.modelProviderData`
- Refactored `Microsoft.CognitiveServices/accounts/deployments` from an inline resource loop into a dedicated `deployment` child module while preserving the parent module's existing `deployments` parameter contract.

### Breaking Changes

- None.

## 0.17.0

### Changes

- None

### Breaking Changes

- Updated the diagnostic implementation to avoid automatically enabling both metrics and logs when only one is specified.

## 0.16.0

### Changes

- Added the `enableDefenderForAI` parameter to enable or disable Microsoft Defender for AI (`Microsoft.CognitiveServices/accounts/defenderForAISettings`) on the account. When not set, the Defender for AI settings are left unmanaged by the module (fixes [#6603](https://github.com/Azure/bicep-registry-modules/issues/6603))

### Breaking Changes

- None

## 0.15.1

### Changes

- Fixed intermittent private endpoint deployment failures (`AccountProvisioningStateInvalid` - account in state `Accepted`) by making private endpoints depend on the account's model deployments and commitment plans, so they are only created once the account has returned to a `Succeeded` provisioning state (fixes [#5957](https://github.com/Azure/bicep-registry-modules/issues/5957))

### Breaking Changes

- None

## 0.15.0

### Changes

- Added `bypass` property to `networkAcls` so callers can allow trusted Microsoft services (`AzureServices`) through the Cognitive Services firewall (fixes [#7062](https://github.com/Azure/bicep-registry-modules/issues/7062))
- Replaced the untyped `networkAcls object?` parameter with the strongly-typed `networkAclsType` user-defined type, exposing `bypass`, `defaultAction`, `ipRules` and `virtualNetworkRules`
- Bumped the AVM telemetry deployment API version from `Microsoft.Resources/deployments@2024-03-01` to `@2025-04-01` to satisfy the `use-recent-api-versions` linter

### Breaking Changes

- The `networkAcls` parameter is now strongly typed via `networkAclsType`. Consumers passing properties outside of `bypass`, `defaultAction`, `ipRules` or `virtualNetworkRules` (which were previously silently dropped) will now receive a validation error.
## 0.14.3

### Changes

- Fixed invalid default `sku` for model deployments. The fallback previously used the account-level SKU name (e.g. `S0`), which is not a valid deployment SKU and caused `The deployment sku name 'S0' is invalid.` errors. The default is now `{ name: 'Standard', capacity: 1 }`.

### Breaking Changes

- None

## 0.14.2

### Changes

- Updated `model.version` in `deploymentType` to be a conditional parameter.

### Breaking Changes

- None

## 0.14.1

### Changes

- Added `primaryKey` and `primaryKey` outputs

### Breaking Changes

- None

## 0.14.0

### Changes

- Added support for managed HSM customer-managed key encryption
- Updated all 'avm-common-types' references to version `0.6.1`
- Updated `avm/res/network/private-endpoint` cross-referenced module to version `0.11.1`

### Breaking Changes

- None

## 0.13.2

### Changes

- Updated `privateEndpoints` parameter type to 'avm-common-types' `0.6.1`, adding a type to its `tags` property

### Breaking Changes

- None

## 0.13.1

### Changes

- Recompiled template with latest Bicep version 0.37.4

### Breaking Changes

- None

## 0.13.0

### Changes

- Added support for `networkInjections` to supply private networking options for agent services
- Updated ReadMe with AzAdvertizer reference

### Breaking Changes

- None

## 0.12.0

### Changes

- Added support for deploying commitment plans via the new `commitmentPlans` parameter, enabling Disconnected Container and other hosting models (e.g., NTTS, STT, CUSTOMSTT, ADDON).
- Introduced type commitmentPlanType to define plan configuration including autoRenew, hostingModel, and tiered instance count.
- Updated main.bicep to provision `Microsoft.CognitiveServices/accounts/commitmentPlans` resources under the account.
- Added support for the DC0 SKU, enabling Disconnected Container provisioning for Speech Services.
- Updated API versions

### Breaking Changes

- None

## 0.11.0

### Changes

- Initial version

### Breaking Changes

- None
