targetScope = 'subscription'

extension microsoftGraphV1

metadata name = 'Using managed HSM Customer-Managed-Keys with User-Assigned identity'
metadata description = 'This instance deploys the module with Managed HSM-based Customer Managed Key (CMK) encryption, using a User-Assigned Managed Identity to access the HSM key.'

// ========== //
// Parameters //
// ========== //

@description('Optional. The name of the resource group to deploy for testing purposes.')
@maxLength(90)
param resourceGroupName string = 'dep-${namePrefix}-databricks.workspaces-${serviceShort}-rg'

@description('Optional. A short identifier for the kind of deployment. Should be kept short to not run into resource-name length-constraints.')
param serviceShort string = 'dwhsm'

@description('Optional. A token to inject into the name of each resource.')
param namePrefix string = '#_namePrefix_#'

@description('Generated. Used as a basis for unique resource names.')
param baseTime string = utcNow('u')

@description('Required. The resource ID of the Managed Identity used by the deployment script. This value is tenant-specific and must be stored in the CI Key Vault in a secret named \'CI-deploymentMSIName\'.')
@secure()
param deploymentMSIResourceId string = ''

@description('Required. The resource ID of the managed HSM used for encryption. This value is tenant-specific and must be stored in the CI Key Vault in a secret named \'CI-managedHSMResourceId\'.')
@secure()
param managedHSMResourceId string = ''

@description('Optional. The object id of the AzureDatabricks Enterprise Application. This value is tenant-specific and must be stored in the CI Key Vault in a secret named \'CI-AzureDatabricksEnterpriseApplicationObjectId\'. When omitted, resolve it through Microsoft Graph.')
@secure()
param azureDatabricksEnterpriseApplicationObjectId string?

// Enforce location of HSM
var enforcedLocation = 'uksouth'

// ============ //
// Dependencies //
// ============ //

// General resources
// =================
resource azureDatabricksEnterpriseApplication 'Microsoft.Graph/servicePrincipals@v1.0' existing = if (azureDatabricksEnterpriseApplicationObjectId == null) {
  appId: '2ff814a6-3304-4ab8-85cb-cd0e6f879c1d'
}

resource resourceGroup 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: resourceGroupName
  location: enforcedLocation
}

module nestedHsmDependencies '../../../../../../../utilities/e2e-template-assets/templates/hsm.dependencies.bicep' = {
  name: '${uniqueString(deployment().name)}-nestedHsmDependencies'
  params: {
    primaryHSMKeyName: '${namePrefix}-${serviceShort}-key-${substring(uniqueString(baseTime), 0, 3)}'
    secondaryHSMKeyName: '${namePrefix}-${serviceShort}-disk-key-${substring(uniqueString(baseTime), 0, 3)}'
    managedHSMName: last(split(managedHSMResourceId, '/'))
  }
  scope: az.resourceGroup(split(managedHSMResourceId, '/')[2], split(managedHSMResourceId, '/')[4])
}

module nestedDependencies 'dependencies.bicep' = {
  scope: resourceGroup
  name: '${uniqueString(deployment().name, enforcedLocation)}-nestedDependencies'
  params: {
    azureDatabricksEnterpriseApplicationObjectId: azureDatabricksEnterpriseApplicationObjectId != null
      ? azureDatabricksEnterpriseApplicationObjectId!
      : azureDatabricksEnterpriseApplication!.id
    primaryHSMKeyName: nestedHsmDependencies.outputs.primaryKeyName
    secondaryHSMKeyName: nestedHsmDependencies.?outputs.?secondaryKeyName
    deploymentScriptNamePrefix: 'dep-${namePrefix}-ds-${serviceShort}'
    deploymentMSIResourceId: deploymentMSIResourceId
    managedHSMResourceId: managedHSMResourceId
  }
}

// ============== //
// Test Execution //
// ============== //

@batchSize(1)
module testDeployment '../../../main.bicep' = [
  for iteration in ['init', 'idem']: {
    scope: resourceGroup
    name: '${uniqueString(deployment().name, enforcedLocation)}-test-${serviceShort}-${iteration}'
    params: {
      name: '${namePrefix}${serviceShort}001'
      customerManagedKey: {
        keyName: nestedHsmDependencies.outputs.primaryKeyName
        keyVaultResourceId: nestedHsmDependencies.outputs.keyVaultResourceId
        keyVersion: nestedHsmDependencies.outputs.primaryKeyVersion
      }
      customerManagedKeyManagedDisk: {
        keyName: nestedHsmDependencies.outputs.secondaryKeyName!
        keyVaultResourceId: nestedHsmDependencies.outputs.keyVaultResourceId
        keyVersion: nestedHsmDependencies.outputs.secondaryKeyVersion!
      }
    }
    dependsOn: [nestedDependencies]
  }
]

// =============== //
// Post-Deployment //
// =============== //
// The managed-disk's disk-encryption-set requires its identity to have at least 'Managed HSM Crypto Service Encryption User' permissions on the used key.
module configureHSM 'br/public:avm/res/resources/deployment-script:0.5.2' = {
  name: '${uniqueString(deployment().name, enforcedLocation)}-managedDiskEncryptionSetPermissions'
  scope: resourceGroup
  params: {
    name: 'dep-${namePrefix}-ds-configureHSMDisk-${serviceShort}'
    kind: 'AzureCLI'
    azCliVersion: '2.67.0'
    arguments: '"${last(split(managedHSMResourceId, '/'))}" "${nestedHsmDependencies.?outputs.?secondaryKeyName!}" "${testDeployment[1].outputs.managedDiskIdentityPrincipalId!}" "Managed HSM Crypto Service Encryption User"'
    scriptContent: loadTextContent('../../../../../../../utilities/e2e-template-assets/scripts/Set-mHSMKeyConfig.sh')
    retentionInterval: 'P1D'
    managedIdentities: {
      userAssignedResourceIds: [
        deploymentMSIResourceId
      ]
    }
  }
}
