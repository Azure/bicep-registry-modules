targetScope = 'subscription'

metadata name = 'P2S Entra ID and Certificate Authentication'
metadata description = 'This instance deploys the module with Point-to-Site VPN configured for both Entra ID and certificate authentication, including user groups (policy groups) that assign address pools based on Entra ID group membership.'

// ========== //
// Parameters //
// ========== //

@description('Optional. The name of the resource group to deploy for testing purposes.')
@maxLength(90)
param resourceGroupName string = 'dep-${namePrefix}-network.virtualnetworkgateways-${serviceShort}-rg'

@description('Optional. The location to deploy resources to.')
param resourceLocation string = deployment().location

@description('Optional. A short identifier for the kind of deployment. Should be kept short to not run into resource-name length-constraints.')
param serviceShort string = 'nvgp2sec'

@description('Optional. A token to inject into the name of each resource.')
param namePrefix string = '#_namePrefix_#'

// ============ //
// Dependencies //
// ============ //

resource resourceGroup 'Microsoft.Resources/resourceGroups@2025-04-01' = {
  name: resourceGroupName
  location: resourceLocation
}

module nestedDependencies 'dependencies.bicep' = {
  scope: resourceGroup
  name: '${uniqueString(deployment().name, resourceLocation)}-nestedDependencies'
  params: {
    location: resourceLocation
    virtualNetworkName: 'dep-${namePrefix}-vnet-${serviceShort}'
  }
}

// ============== //
// Test Execution //
// ============== //

@batchSize(1)
module testDeployment '../../../main.bicep' = [
  for iteration in ['init', 'idem']: {
    scope: resourceGroup
    name: '${uniqueString(deployment().name, resourceLocation)}-test-${serviceShort}-${iteration}'
    params: {
      name: '${namePrefix}${serviceShort}001'
      gatewayType: 'Vpn'
      virtualNetworkResourceId: nestedDependencies.outputs.vnetResourceId
      clusterSettings: {
        clusterMode: 'activePassiveNoBgp'
      }
      vpnClientAddressPoolPrefix: '172.16.10.0/24'
      clientRootCertData: 'MIIDXzCCAkegAwIBAgILBAAAAAABIVhTCKIwDQYJKoZIhvcNAQELBQAwTDEgMB4GA1UECxMXR4xvYmFsU2lnbiBSb290IENBIC0gUjMxEzARBgNVBAoTCkdsb8JhbFNpZ24xEzARBgNVBAMTCkdsb2JhbFNpZ24wHhcNMDkwMzE4MTAwMDAwWhcNMjkwMzE4MTAwMDAwWjBMMSAwHgYDVQQLExdHbG9iYWxTaWduIFJvb3QgQ0EgLSBSMzETMBEGA1UEChMKR2xvYmFsU2lnbjETMBEGA1UEAxMKR2xvYmFsU2lnbjCCASIwDQYJKoZIhvcNAQEBBQADggEPADCCAQoCggEBAMwldpB5BngiFvXAg7aEyiie/QV2EcWtiHL8RgJDx7KKnQRfJMsuS+FggkbhUqsMgUdwbN1k0ev1LKMPgj0MK66X17YUhhB5uzsTgHeMCOFJ0mpiLx9e+pZo34knlTifBtc+ycsmWQ1z3rDI6SYOgxXG71uL0gRgykmmKPZpO/bLyCiR5Z2KYVc3rHQU3HTgOu5yLy6c+9C7v/U9AOEGM+iCK65TpjoWc4zdQQ4gOsC0p6Hpsk+QLjJg6VfLuQSSaGjlOCZgdbKfd/+RFO+uIEn8rUAVSNECMWEZXriX7613t2Saer9fwRPvm2L7DWzgVGkWqQPabumDk3F2xmmFghcCAwEAAaNCMEAwDgYDVR0PAQH/BAQDAgEGMA8GA1UdEwEB/wQFMAMBAf8wHQYDVR0OBBYEFI/wS3+oLkUkrk1Q+mOai97i3Ru8MA0GCSqGSIb3DQEBCwUAA4IBAQBLQNvAUKr+yAzv95ZURUm7lgAJQayzE4aGKAczymvmdLm6AC2upArT9fHxD4q/c2dKg8dEe3jgr25sbwMpjjM5RcOO5LlXbKr8EpbsU8Yt5CRsuZRj+9xTaGdWPoO4zzUhw8lo/s7awlOqzJCK6fBdRoyV3XpYKBovHd7NADdBj+1EbddTKJd+82cEHhXXipa0095MJ6RMG3NzdvQXmcIfeg7jLQitChws/zyrVQ4PkX4268NXSb7hLi18YIvDQVETI53O9zJrlAGomecsMx86OyXShkDOOyyGeMlhLxS67ttVb9+E7gUJTb0o2HLO02JQZR7rkpeDMdmztcpHWD8f'
      clientRevokedCertThumbprint: '1f24c630cda418ef2069ffad4fdd5f463a1b69aa'
      vpnClientAadConfiguration: {
        aadAudience: '11111111-1234-4321-1234-111111111111'
        aadIssuer: 'https://sts.windows.net/11111111-1111-1111-1111-111111111111/'
        aadTenant: '${environment().authentication.loginEndpoint}11111111-1111-1111-1111-111111111111'
        vpnAuthenticationTypes: [
          'AAD'
        ]
        vpnClientProtocols: [
          'OpenVPN'
        ]
      }
      virtualNetworkGatewayPolicyGroups: [
        {
          name: 'default'
          isDefault: true
          priority: 0
          policyMembers: [
            {
              name: 'all-users'
              attributeType: 'AADGroupId'
              attributeValue: '22222222-2222-2222-2222-222222222222'
            }
          ]
        }
        {
          name: 'admins'
          isDefault: false
          priority: 1
          policyMembers: [
            {
              name: 'vpn-admins'
              attributeType: 'AADGroupId'
              attributeValue: '33333333-3333-3333-3333-333333333333'
            }
          ]
        }
      ]
      vngClientConnectionConfigurations: [
        {
          name: 'default-pool'
          vpnClientAddressPoolPrefixes: [
            '172.16.20.0/24'
          ]
          virtualNetworkGatewayPolicyGroupNames: [
            'default'
          ]
        }
        {
          name: 'admins-pool'
          vpnClientAddressPoolPrefixes: [
            '172.16.30.0/24'
          ]
          virtualNetworkGatewayPolicyGroupNames: [
            'admins'
          ]
        }
      ]
      vpnGatewayGeneration: 'Generation2'
      skuName: 'VpnGw2AZ'
      vpnType: 'RouteBased'
    }
  }
]

output activeActive bool = testDeployment[0].outputs.activeActive
output location string = testDeployment[0].outputs.location
output name string = testDeployment[0].outputs.name
output primaryPublicIpAddress string? = testDeployment[0].outputs.?primaryPublicIpAddress
output resourceGroupName string = testDeployment[0].outputs.resourceGroupName
output resourceId string = testDeployment[0].outputs.resourceId
