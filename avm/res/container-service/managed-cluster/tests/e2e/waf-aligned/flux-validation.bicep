@description('Required. The name of the AKS cluster whose Flux configuration is validated.')
param clusterName string

@description('Required. The resource ID of the test managed identity.')
param managedIdentityResourceId string

@description('Required. The principal ID of the test managed identity.')
param managedIdentityPrincipalId string

resource cluster 'Microsoft.ContainerService/managedClusters@2025-10-01' existing = {
  name: clusterName
}

resource reader 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(cluster.id, managedIdentityPrincipalId, 'Reader')
  scope: cluster
  properties: {
    principalId: managedIdentityPrincipalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId(
      'Microsoft.Authorization/roleDefinitions',
      'acdd72a7-3385-48ef-bd42-f606fba81ae7'
    )
  }
}

resource validation 'Microsoft.Resources/deploymentScripts@2023-08-01' = {
  name: '${clusterName}-flux-validation'
  location: resourceGroup().location
  kind: 'AzurePowerShell'
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${managedIdentityResourceId}': {}
    }
  }
  properties: {
    azPowerShellVersion: '11.0'
    retentionInterval: 'P1D'
    cleanupPreference: 'Always'
    timeout: 'PT25M'
    forceUpdateTag: deployment().name
    environmentVariables: [
      {
        name: 'FLUX_RESOURCE_ID'
        value: '${cluster.id}/providers/Microsoft.KubernetesConfiguration/fluxConfigurations/namespaces'
      }
    ]
    scriptContent: loadTextContent('Validate-FluxReconciliation.ps1')
  }
  dependsOn: [
    reader
  ]
}
