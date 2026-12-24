metadata name = 'Azure Stack HCI Cluster'
metadata description = 'This module deploys an Azure Stack HCI Cluster on the provided Arc Machines.'

// ============== //
//   Parameters   //
// ============== //

@description('Required. The name of the Azure Stack HCI cluster - this will be the name of your cluster in Azure.')
@maxLength(40)
@minLength(4)
param name string

@description('Optional. The name of the Azure Stack HCI cluster - this must be a valid Active Directory computer name.')
@maxLength(15)
@minLength(4)
param clusterADName string?

@description('Optional. Location for all resources.')
param location string = resourceGroup().location

@description('Optional. Tags of the resource.')
param tags resourceInput<'Microsoft.AzureStackHCI/clusters@2026-10-01'>.tags?

@description('Optional. The cluster deployment operations to execute. Defaults to "[Validate, Deploy]".')
@allowed([
  'Deploy'
  'Validate'
])
param deploymentOperations string[] = ['Validate', 'Deploy']

@description('Optional. Enable/Disable usage telemetry for module.')
param enableTelemetry bool = true

@description('Required. The deployment settings of the cluster.')
param deploymentSettings deploymentSettingsType

import { roleAssignmentType } from 'br/public:avm/utl/types/avm-common-types:0.5.1'
@description('Optional. Array of role assignments to create.')
param roleAssignments roleAssignmentType[]?

@description('Optional. Specify whether to use the shared key vault for the HCI cluster.')
param useSharedKeyVault bool = true

@description('Conditional. The name of the deployment user. Required if useSharedKeyVault is true.')
param deploymentUser string?

@secure()
@description('Conditional. The password of the deployment user. Required if useSharedKeyVault is true.')
param deploymentUserPassword string?

@description('Conditional. The name of the local admin user. Required if useSharedKeyVault is true.')
param localAdminUser string?

@secure()
@description('Conditional. The password of the local admin user. Required if useSharedKeyVault is true.')
param localAdminPassword string?

@description('Conditional. The service principal ID for ARB. Required if useSharedKeyVault is true and need ARB service principal id.')
param servicePrincipalId string?

@secure()
@description('Conditional. The service principal secret for ARB. Required if useSharedKeyVault is true and need ARB service principal id.')
param servicePrincipalSecret string?

@description('Optional. Content type of the azure stack lcm user credential.')
param azureStackLCMUserCredentialContentType string = 'Secret'

@description('Optional. Content type of the local admin credential.')
param localAdminCredentialContentType string = 'Secret'

@description('Optional. Content type of the witness storage key.')
param witnessStoragekeyContentType string = 'Secret'

@description('Optional. Content type of the default ARB application.')
param defaultARBApplicationContentType string = 'Secret'

@description('Optional. Tags of azure stack LCM user credential.')
param azureStackLCMUserCredentialTags resourceInput<'Microsoft.KeyVault/vaults/secrets@2026-02-01'>.tags?

@description('Optional. Tags of the local admin credential.')
param localAdminCredentialTags resourceInput<'Microsoft.KeyVault/vaults/secrets@2026-02-01'>.tags?

@description('Optional. Tags of the witness storage key.')
param witnessStoragekeyTags resourceInput<'Microsoft.KeyVault/vaults/secrets@2026-02-01'>.tags?

@description('Optional. Tags of the default ARB application.')
param defaultARBApplicationTags resourceInput<'Microsoft.KeyVault/vaults/secrets@2026-02-01'>.tags?

@description('Optional. Key vault subscription ID, which is used for for storing secrets for the HCI cluster.')
param keyvaultSubscriptionId string?

@description('Optional. Key vault resource group, which is used for for storing secrets for the HCI cluster.')
param keyvaultResourceGroup string?

@description('Optional. Storage account subscription ID, which is used as the witness for the HCI Windows Failover Cluster.')
param witnessStorageAccountSubscriptionId string?

@description('Optional. Storage account resource group, which is used as the witness for the HCI Windows Failover Cluster.')
param witnessStorageAccountResourceGroup string?

@description('Required. The service principal object ID of the Azure Stack HCI Resource Provider in this tenant. Can be fetched via `Get-AzADServicePrincipal -ApplicationId 1412d89f-b8a8-4111-b4fd-e82905cbd85d` after the \'Microsoft.AzureStackHCI\' provider was registered in the subscription.')
@secure()
param hciResourceProviderObjectId string

@description('Optional. The intended operation for a cluster.')
@allowed([
  'ClusterProvisioning'
  'ClusterUpgrade'
])
param operationType string = 'ClusterProvisioning'

@description('Optional. Set to false to skip creating built-in role assignments for the HCI resource provider and Arc nodes when RBAC is pre-configured.')
param createBuiltInRoleAssignments bool = true

@description('Optional. The Arc extensions to install on the cluster. Extensions are only installed when `deploymentOperations` contains `Deploy`, after the cluster deployment completes. A failed extension fails the module deployment, even if the cluster deployment succeeded.')
param arcSettingExtensions arcSettingExtensionType[]?

// ============= //
//   Variables   //
// ============= //

var builtInRoleNames = {
  // Add other relevant built-in roles here for your resource as per BCPNFR5
  Contributor: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'b24988ac-6180-42a0-ab88-20f7382dd24c')
  Owner: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '8e3af657-a8ff-443c-a75c-2fe8c4bcb635')
  Reader: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'acdd72a7-3385-48ef-bd42-f606fba81ae7')
  'Role Based Access Control Administrator': subscriptionResourceId(
    'Microsoft.Authorization/roleDefinitions',
    'f58310d9-a9f6-439a-9e8d-f62e7b41a168'
  )
  'User Access Administrator': subscriptionResourceId(
    'Microsoft.Authorization/roleDefinitions',
    '18d7d88d-d35e-4fb5-a5c3-7773c20a72d9'
  )
  'Azure Stack HCI Administrator': subscriptionResourceId(
    'Microsoft.Authorization/roleDefinitions',
    'bda0d508-adf1-4af0-9c28-88919fc3ae06'
  )
  'Windows Admin Center Administrator Login': subscriptionResourceId(
    'Microsoft.Authorization/roleDefinitions',
    'a6333a3e-0164-44c3-b281-7a577aff287f'
  )
}

var formattedRoleAssignments = [
  for (roleAssignment, index) in (roleAssignments ?? []): union(roleAssignment, {
    roleDefinitionId: builtInRoleNames[?roleAssignment.roleDefinitionIdOrName] ?? (contains(
        roleAssignment.roleDefinitionIdOrName,
        '/providers/Microsoft.Authorization/roleDefinitions/'
      )
      ? roleAssignment.roleDefinitionIdOrName
      : subscriptionResourceId('Microsoft.Authorization/roleDefinitions', roleAssignment.roleDefinitionIdOrName))
  })
]

var azureConnectedMachineResourceManagerRoleID = subscriptionResourceId(
  'Microsoft.Authorization/roleDefinitions',
  'f5819b54-e033-4d82-ac66-4fec3cbf3f4c'
)
var readerRoleID = subscriptionResourceId(
  'Microsoft.Authorization/roleDefinitions',
  'acdd72a7-3385-48ef-bd42-f606fba81ae7'
)
var azureStackHCIDeviceManagementRole = subscriptionResourceId(
  'Microsoft.Authorization/roleDefinitions',
  '865ae368-6a45-4bd1-8fbf-0d5151f56fc1'
)

var enableReferencedModulesTelemetry = false

resource spConnectedMachineResourceManagerRolePermissions 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (createBuiltInRoleAssignments) {
  name: guid(
    subscription().subscriptionId,
    hciResourceProviderObjectId,
    'ConnectedMachineResourceManagerRolePermissions',
    resourceGroup().id
  )
  scope: resourceGroup()
  properties: {
    roleDefinitionId: azureConnectedMachineResourceManagerRoleID
    principalId: hciResourceProviderObjectId
    principalType: 'ServicePrincipal'
    description: 'Created by Azure Stack HCI deployment template'
  }
}

resource nodeAzureConnectedMachineResourceManagerRolePermissions 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
  for hciNode in arcNodeResourceIds: if (createBuiltInRoleAssignments) {
    name: guid(
      subscription().subscriptionId,
      hciResourceProviderObjectId,
      'azureConnectedMachineResourceManager',
      hciNode,
      resourceGroup().id
    )
    properties: {
      roleDefinitionId: azureConnectedMachineResourceManagerRoleID
      principalId: reference(hciNode, '2026-07-15', 'Full').identity.principalId
      principalType: 'ServicePrincipal'
      description: 'Created by Azure Stack HCI deployment template'
    }
  }
]

resource nodeazureStackHCIDeviceManagementRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
  for hciNode in arcNodeResourceIds: if (createBuiltInRoleAssignments) {
    name: guid(
      subscription().subscriptionId,
      hciResourceProviderObjectId,
      'azureStackHCIDeviceManagementRole',
      hciNode,
      resourceGroup().id
    )
    properties: {
      roleDefinitionId: azureStackHCIDeviceManagementRole
      principalId: reference(hciNode, '2026-07-15', 'Full').identity.principalId
      principalType: 'ServicePrincipal'
      description: 'Created by Azure Stack HCI deployment template'
    }
  }
]

resource nodereaderRoleIDPermissions 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
  for hciNode in arcNodeResourceIds: if (createBuiltInRoleAssignments) {
    name: guid(subscription().subscriptionId, hciResourceProviderObjectId, 'reader', hciNode, resourceGroup().id)
    properties: {
      roleDefinitionId: readerRoleID
      principalId: reference(hciNode, '2026-07-15', 'Full').identity.principalId
      principalType: 'ServicePrincipal'
      description: 'Created by Azure Stack HCI deployment template'
    }
  }
]

// if deployment operations requested, validation must be performed first so we reverse sort the array
var sortedDeploymentOperations = (!empty(deploymentOperations)) ? sort(deploymentOperations, (a, b) => a > b) : []

// ============= //
//   Resources   //
// ============= //

var telemetryIdPrefix = loadJsonContent('metadata.json', 'telemetryIdPrefix')

#disable-next-line no-deployments-resources
resource avmTelemetry 'Microsoft.Resources/deployments@2025-04-01' = if (enableTelemetry) {
  name: '${telemetryIdPrefix}.${replace('-..--..-', '.', '-')}.${substring(uniqueString(deployment().name, location), 0, 4)}'
  properties: {
    mode: 'Incremental'
    template: {
      '$schema': 'https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#'
      contentVersion: '0.0.0'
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

var arcNodeResourceIds = [
  for (nodeName, index) in deploymentSettings!.clusterNodeNames: resourceId(
    'Microsoft.HybridCompute/machines',
    nodeName
  )
]

resource arcMachines 'Microsoft.HybridCompute/machines@2026-07-15' existing = [
  for nodeName in deploymentSettings!.clusterNodeNames: {
    name: nodeName
  }
]

@batchSize(1) // Serialize edgeDevice creation to avoid HCI RP race condition when provisioning multiple nodes simultaneously
resource edgeDevices 'Microsoft.AzureStackHCI/edgeDevices@2026-10-01' = [
  for (nodeName, index) in deploymentSettings!.clusterNodeNames: {
    name: 'default'
    scope: arcMachines[index]
    kind: 'HCI'
    properties: {
      deviceConfiguration: {
        deviceMetadata: ''
        nicDetails: []
      }
    }
  }
]

resource cluster 'Microsoft.AzureStackHCI/clusters@2026-10-01' = {
  name: name
  identity: {
    type: 'SystemAssigned'
  }
  location: location
  properties: {}
  tags: tags
  dependsOn: [
    edgeDevices
  ]
}

module secrets './modules/secrets.bicep' = if (useSharedKeyVault) {
  name: '${uniqueString(deployment().name, location)}-secrets'
  scope: resourceGroup(
    keyvaultSubscriptionId ?? subscription().subscriptionId,
    keyvaultResourceGroup ?? resourceGroup().name
  )
  params: {
    clusterName: name
    cloudId: cluster.properties.cloudId
    keyVaultName: deploymentSettings!.keyVaultName
    storageAccountName: deploymentSettings!.clusterWitnessStorageAccountName
    deploymentUser: deploymentUser!
    deploymentUserPassword: deploymentUserPassword!
    localAdminUser: localAdminUser!
    localAdminPassword: localAdminPassword!
    servicePrincipalId: servicePrincipalId!
    servicePrincipalSecret: servicePrincipalSecret!
    azureStackLCMUserCredentialContentType: azureStackLCMUserCredentialContentType
    localAdminCredentialContentType: localAdminCredentialContentType
    witnessStoragekeyContentType: witnessStoragekeyContentType
    defaultARBApplicationContentType: defaultARBApplicationContentType
    azureStackLCMUserCredentialTags: azureStackLCMUserCredentialTags
    localAdminCredentialTags: localAdminCredentialTags
    witnessStoragekeyTags: witnessStoragekeyTags
    defaultARBApplicationTags: defaultARBApplicationTags
    witnessStorageAccountResourceGroup: witnessStorageAccountResourceGroup ?? resourceGroup().name
    witnessStorageAccountSubscriptionId: witnessStorageAccountSubscriptionId ?? subscription().subscriptionId
    hciResourceProviderObjectId: hciResourceProviderObjectId
    arcNodeResourceIds: arcNodeResourceIds
    partnerCredentialList: deploymentSettings!.?partnerCredentialList ?? []
  }
}

resource managedIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30' = {
  name: 'temp-${name}'
  location: location
  tags: tags
}

// Contributor
resource roleAssignmentContributor 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(managedIdentity.id, builtInRoleNames.Contributor, resourceGroup().id)
  scope: resourceGroup()
  properties: {
    roleDefinitionId: builtInRoleNames.Contributor
    principalId: managedIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}

// Reader
resource roleAssignmentReader 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(managedIdentity.id, builtInRoleNames.Reader, resourceGroup().id)
  scope: resourceGroup()
  properties: {
    roleDefinitionId: builtInRoleNames.Reader
    principalId: managedIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}

// Role Based Access Control Administrator
resource roleAssignmentRBACAdmin 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(managedIdentity.id, builtInRoleNames['Role Based Access Control Administrator'], resourceGroup().id)
  scope: resourceGroup()
  properties: {
    roleDefinitionId: builtInRoleNames['Role Based Access Control Administrator']
    principalId: managedIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}

// Use deployment script to run the full deployment inline (single-phase approach)
// This eliminates the two-phase overhead of ACI cleanup → separate Bicep deploy
resource deploymentScript 'Microsoft.Resources/deploymentScripts@2023-08-01' = {
  name: 'hci-deployment-script-${uniqueString(resourceGroup().id)}'
  location: resourceGroup().location
  kind: 'AzureCLI'
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${managedIdentity.id}': {}
    }
  }
  properties: {
    azCliVersion: '2.67.0'
    // Derive the force-update tag from the requested phase so a Validate -> Deploy transition re-runs the script, while identical inputs keep it idempotent.
    forceUpdateTag: join(concat(sortedDeploymentOperations, [operationType]), '-')
    timeout: 'PT5H'
    retentionInterval: 'P1D'
    cleanupPreference: 'OnSuccess'
    environmentVariables: [
      {
        name: 'RESOURCE_GROUP_NAME'
        value: resourceGroup().name
      }
      {
        name: 'SUBSCRIPTION_ID'
        value: subscription().subscriptionId
      }
      {
        name: 'CLUSTER_NAME'
        value: cluster.name
      }
      {
        name: 'CLUSTER_AD_NAME'
        value: clusterADName ?? cluster.name
      }
      {
        name: 'CLOUD_ID'
        value: cluster.properties.cloudId
      }
      {
        name: 'USE_SHARED_KEYVAULT'
        value: string(useSharedKeyVault)
      }
      {
        name: 'DEPLOYMENT_OPERATIONS'
        value: join(sortedDeploymentOperations, ',')
      }
      {
        name: 'OPERATION_TYPE'
        value: operationType
      }
      {
        name: 'DEPLOYMENT_SETTINGS'
        value: string(deploymentSettings)
      }
      {
        name: 'DEPLOYMENT_SETTING_BICEP_BASE64'
        value: base64(loadTextContent('./modules/deployment-setting.bicep'))
      }
      {
        name: 'DEPLOYMENT_SETTING_MAIN_BICEP_BASE64'
        value: base64(loadTextContent('./deployment-setting/main.bicep'))
      }
      {
        name: 'NEED_ARB_SECRET'
        value: empty(servicePrincipalId) || empty(servicePrincipalSecret) ? string(false) : string(true)
      }
    ]
    scriptContent: loadTextContent('./src/deploy.sh')
  }
  dependsOn: [
    edgeDevices
    spConnectedMachineResourceManagerRolePermissions
    nodeAzureConnectedMachineResourceManagerRolePermissions
    nodeazureStackHCIDeviceManagementRole
    nodereaderRoleIDPermissions
    roleAssignmentContributor
    roleAssignmentReader
    roleAssignmentRBACAdmin
    secrets
  ]
}

resource cluster_roleAssignments 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
  for (roleAssignment, index) in (formattedRoleAssignments ?? []): {
    name: roleAssignment.?name ?? guid(cluster.id, roleAssignment.principalId, roleAssignment.roleDefinitionId)
    properties: {
      roleDefinitionId: roleAssignment.roleDefinitionId
      principalId: roleAssignment.principalId
      description: roleAssignment.?description
      principalType: roleAssignment.?principalType
      condition: roleAssignment.?condition
      conditionVersion: !empty(roleAssignment.?condition) ? (roleAssignment.?conditionVersion ?? '2.0') : null // Must only be set if condtion is set
      delegatedManagedIdentityResourceId: roleAssignment.?delegatedManagedIdentityResourceId
    }
    scope: cluster
  }
]

// Extensions are installed on the cluster nodes, so they wait until the deployment script completed the Deploy operation
module cluster_arcSettingExtensions 'arc-setting/extension/main.bicep' = [
  for (arcSettingExtension, index) in (arcSettingExtensions ?? []): if (contains(deploymentOperations, 'Deploy')) {
    name: '${uniqueString(cluster.id, location)}-Cluster-ArcSettingExtension-${index}'
    params: {
      clusterName: cluster.name
      name: arcSettingExtension.name
      publisher: arcSettingExtension.publisher
      type: arcSettingExtension.type
      typeHandlerVersion: arcSettingExtension.?typeHandlerVersion
      autoUpgradeMinorVersion: arcSettingExtension.?autoUpgradeMinorVersion
      enableAutomaticUpgrade: arcSettingExtension.?enableAutomaticUpgrade
      forceUpdateTag: arcSettingExtension.?forceUpdateTag
      settings: arcSettingExtension.?settings
      protectedSettings: arcSettingExtension.?protectedSettings
      enableTelemetry: enableReferencedModulesTelemetry
    }
    dependsOn: [
      deploymentScript
    ]
  }
]

var managementNetworks = filter(deploymentSettings.networkIntents, n => contains(n.trafficType, 'Management'))
var managementIntentName = length(managementNetworks) > 0 ? managementNetworks[0].name : ''

@description('The name of the cluster.')
output name string = cluster.name

@description('The ID of the cluster.')
output resourceId string = cluster.id

@description('The resource group of the cluster.')
output resourceGroupName string = resourceGroup().name

@description('The managed identity of the cluster.')
output systemAssignedMIPrincipalId string = cluster.identity.principalId

@description('The location of the cluster.')
output location string = cluster.location

@description('The name of the vSwitch.')
output vSwitchName string = 'ConvergedSwitch(${managementIntentName})'

// =============== //
//   Definitions   //
// =============== //

@export()
type networkIntentType = {
  @description('Required. The names of the network adapters to include in the intent.')
  adapter: string[]

  @description('Required. The name of the network intent.')
  name: string

  @description('Required. Specify whether to override the adapter property. Use false by default.')
  overrideAdapterProperty: bool

  @description('Required. The adapter property overrides for the network intent.')
  adapterPropertyOverrides: {
    @description('Required. The jumboPacket configuration for the network adapters.')
    jumboPacket: string

    @description('Required. The networkDirect configuration for the network adapters.')
    networkDirect: ('Enabled' | 'Disabled')

    @description('Optional. The networkDirectTechnology configuration for the network adapters.')
    networkDirectTechnology: ('' | 'RoCEv2' | 'iWARP')?
  }

  @description('Required. Specify whether to override the qosPolicy property. Use false by default.')
  overrideQosPolicy: bool

  @description('Optional. The qosPolicy overrides for the network intent. Required when overrideQosPolicy is true.')
  qosPolicyOverrides: {
    @description('Required. The bandwidthPercentage for the network intent. Recommend 50.')
    bandwidthPercentageSMB: string

    @description('Required. Recommend 7.')
    priorityValue8021ActionCluster: string

    @description('Required. Recommend 3.')
    priorityValue8021ActionSMB: string
  }?

  @description('Required. Specify whether to override the virtualSwitchConfiguration property. Use false by default.')
  overrideVirtualSwitchConfiguration: bool

  @description('Required. The virtualSwitchConfiguration overrides for the network intent.')
  virtualSwitchConfigurationOverrides: {
    @description('Required. The enableIov configuration for the network intent.')
    enableIov: ('' | 'true' | 'false')

    @description('Required. The loadBalancingAlgorithm configuration for the network intent.')
    loadBalancingAlgorithm: ('' | 'Dynamic' | 'HyperVPort' | 'IPHash')
  }

  @description('Required. The traffic types for the network intent.')
  trafficType: ('Compute' | 'Management' | 'Storage')[]
}

// define custom type for storage adapter IP info for 3-node switchless deployments
@export()
type storageAdapterIPInfoType = {
  @description('Required. The HCI node name.')
  physicalNode: string

  @description('Required. The IPv4 address for the storage adapter.')
  ipv4Address: string

  @description('Required. The subnet mask for the storage adapter.')
  subnetMask: string
}

// define custom type for storage network objects
@export()
type storageNetworksType = {
  @description('Required. The name of the storage network.')
  name: string

  @description('Required. The name of the storage adapter.')
  adapterName: string

  @description('Required. The VLAN for the storage adapter.')
  vlan: string

  @description('Optional. The storage adapter IP information for 3-node switchless or manual config deployments.')
  storageAdapterIPInfo: storageAdapterIPInfoType[]? // optional for switched deployments
}

// cluster security configuration settings
@export()
type securityConfigurationType = {
  @description('Required. Enable/Disable HVCI protection.')
  hvciProtection: bool

  @description('Required. Enable/Disable DRTM protection.')
  drtmProtection: bool

  @description('Required. Enable/Disable Drift Control enforcement.')
  driftControlEnforced: bool

  @description('Required. Enable/Disable Credential Guard enforcement.')
  credentialGuardEnforced: bool

  @description('Required. Enable/Disable SMB signing enforcement.')
  smbSigningEnforced: bool

  @description('Required. Enable/Disable SMB cluster encryption.')
  smbClusterEncryption: bool

  @description('Required. Enable/Disable Side Channel Mitigation enforcement.')
  sideChannelMitigationEnforced: bool

  @description('Required. Enable/Disable BitLocker protection for boot volume.')
  bitlockerBootVolume: bool

  @description('Required. Enable/Disable BitLocker protection for data volumes.')
  bitlockerDataVolumes: bool

  @description('Required. Enable/Disable WDAC enforcement.')
  wdacEnforced: bool
}

@export()
type physicalNodeSettingType = {
  @description('Required. The name of the physical node. This should match the Arc machine display name for the node.')
  name: string

  @description('Required. The IPv4 address of the physical node.')
  ipv4Address: string
}

@export()
type deploymentSettingsType = {
  @minLength(4)
  @maxLength(8)
  @description('Required. The prefix for the resource for the deployment. This value is used in key vault and storage account names in this template, as well as for the deploymentSettings.properties.deploymentConfiguration.scaleUnits.deploymentData.namingPrefix property which requires regex pattern: ^[a-zA-Z0-9-]{1,8}$.')
  deploymentPrefix: string

  @description('Required. Names of the cluster node Arc Machine resources. These are the name of the Arc Machine resources created when the new HCI nodes were Arc initialized. Example: [hci-node-1, hci-node-2].')
  clusterNodeNames: array

  @description('Optional. Physical node settings to pass through to the deployment settings resource. If not provided, the module derives node IPs from Arc edgeDevices.')
  physicalNodesSettings: physicalNodeSettingType[]?

  @description('Required. The domain name of the Active Directory Domain Services. Example: "contoso.com".')
  domainFqdn: string

  @description('Required. The ADDS OU path - ex "OU=HCI,DC=contoso,DC=com".')
  domainOUPath: string

  @description('Optional. The Hypervisor-protected Code Integrity setting.')
  hvciProtection: bool?

  @description('Optional. The hardware-dependent Secure Boot setting.')
  drtmProtection: bool?

  @description('Optional. When set to true, the security baseline is re-applied regularly.')
  driftControlEnforced: bool?

  @description('Optional. Enables the Credential Guard.')
  credentialGuardEnforced: bool?

  @description('Optional. When set to true, the SMB default instance requires sign in for the client and server services.')
  smbSigningEnforced: bool?

  @description('Optional. When set to true, cluster east-west traffic is encrypted.')
  smbClusterEncryption: bool?

  @description('Optional. When set to true, all the side channel mitigations are enabled.')
  sideChannelMitigationEnforced: bool?

  @description('Optional. When set to true, BitLocker XTS_AES 256-bit encryption is enabled for all data-at-rest on the OS volume of your Azure Stack HCI cluster. This setting is TPM-hardware dependent.')
  bitlockerBootVolume: bool?

  @description('Optional. When set to true, BitLocker XTS-AES 256-bit encryption is enabled for all data-at-rest on your Azure Stack HCI cluster shared volumes.')
  bitlockerDataVolumes: bool?

  @description('Optional. Limits the applications and the code that you can run on your Azure Stack HCI cluster.')
  wdacEnforced: bool?

  // cluster diagnostics and telemetry configuration
  @description('Optional. The metrics data for deploying a HCI cluster.')
  streamingDataClient: bool?

  @description('Optional. The location data for deploying a HCI cluster.')
  isEuropeanUnionLocation: bool?

  @description('Optional. The diagnostic data for deploying a HCI cluster.')
  episodicDataUpload: bool?

  // storage configuration
  @description('Optional. The storage volume configuration mode. See documentation for details.')
  storageConfigurationMode: ('Express' | 'InfraOnly' | 'KeepStorage')?

  // cluster network configuration details
  @description('Required. The subnet mask pf the Management Network for the HCI cluster - ex: 255.255.252.0.')
  subnetMask: string

  @description('Required. The default gateway of the Management Network. Example: 192.168.0.1.')
  defaultGateway: string

  @description('Required. The starting IP address for the Infrastructure Network IP pool. There must be at least 6 IPs between startingIPAddress and endingIPAddress and this pool should be not include the node IPs.')
  startingIPAddress: string

  @description('Required. The ending IP address for the Infrastructure Network IP pool. There must be at least 6 IPs between startingIPAddress and endingIPAddress and this pool should be not include the node IPs.')
  endingIPAddress: string

  @description('Required. The DNS servers accessible from the Management Network for the HCI cluster.')
  dnsServers: string[]

  @description('Optional. If true, the infrastructure network uses DHCP. If false, static IP pools are used.')
  useDhcp: bool?

  @description('Required. An array of Network ATC Network Intent objects that define the Compute, Management, and Storage network configuration for the cluster.')
  networkIntents: networkIntentType[]

  @description('Required. Specify whether the Storage Network connectivity is switched or switchless.')
  storageConnectivitySwitchless: bool

  @description('Optional. Enable storage auto IP assignment. This should be true for most deployments except when deploying a three-node switchless cluster, in which case storage IPs should be configured before deployment and this value set to false.')
  enableStorageAutoIp: bool?

  @description('Required. An array of JSON objects that define the storage network configuration for the cluster. Each object should contain the adapterName, VLAN properties, and (optionally) IP configurations.')
  storageNetworks: storageNetworksType[]

  // other cluster configuration parameters
  @description('Required. The name of the Custom Location associated with the Arc Resource Bridge for this cluster. This value should reflect the physical location and identifier of the HCI cluster. Example: cl-hci-den-clu01.')
  customLocationName: string

  @description('Required. The name of the storage account to be used as the witness for the HCI Windows Failover Cluster.')
  clusterWitnessStorageAccountName: string

  @description('Optional. Witness type for the cluster. Use `No Witness` to omit witness configuration in the RP payload.')
  witnessType: ('Cloud' | 'No Witness')?

  @description('Required. The name of the key vault to be used for storing secrets for the HCI cluster. This currently needs to be unique per HCI cluster.')
  keyVaultName: string

  @description('Optional. Solution builder extension (SBE) version.')
  sbeVersion: string?

  @description('Optional. Solution builder extension (SBE) family value.')
  sbeFamily: string?

  @description('Optional. Solution builder extension (SBE) publisher name.')
  sbePublisher: string?

  @description('Optional. Solution builder extension (SBE) manifest source.')
  sbeManifestSource: string?

  @description('Optional. Solution builder extension (SBE) creation date.')
  sbeManifestCreationDate: string?

  @description('Optional. Solution builder extension (SBE) partner properties.')
  partnerProperties: array?

  @description('Optional. Solution builder extension (SBE) partner credential properties.')
  partnerCredentialList: array?
}

@export()
@description('The type of an Arc extension to install on the cluster.')
type arcSettingExtensionType = {
  @description('Required. The name of the extension, for example `AzureMonitorWindowsAgent`.')
  name: string

  @description('Required. The name of the extension handler publisher, for example `Microsoft.Azure.Monitor`.')
  publisher: string

  @description('Required. The type of the extension, for example `AzureMonitorWindowsAgent`.')
  type: string

  @description('Optional. The version of the extension handler. The latest version is used if not specified.')
  typeHandlerVersion: string?

  @description('Optional. Indicates whether the extension should use a newer minor version if one is available at deployment time. Once deployed, the extension will not upgrade minor versions unless redeployed, even with this property set to true.')
  autoUpgradeMinorVersion: bool?

  @description('Optional. Indicates whether the extension should be automatically upgraded by the platform if there is a newer version available.')
  enableAutomaticUpgrade: bool?

  @description('Optional. How the extension handler should be forced to update even if the extension configuration has not changed.')
  forceUpdateTag: string?

  @description('Optional. The JSON formatted public settings for the extension.')
  settings: resourceInput<'Microsoft.AzureStackHCI/clusters/arcSettings/extensions@2026-10-01'>.properties.extensionParameters.settings?

  @description('Optional. The JSON formatted protected settings for the extension.')
  @secure()
  protectedSettings: object?
}
