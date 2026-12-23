BeforeAll {
    $modulePath = Join-Path $PSScriptRoot '..' '..'

    function Get-AksFixture {
        param ([Parameter(Mandatory)] [string] $Name)

        $source = Join-Path $modulePath 'tests' 'e2e' $Name 'main.test.bicep'
        $output = Join-Path $TestDrive "$Name.json"
        $diagnostics = bicep build $source --outfile $output 2>&1
        if ($LASTEXITCODE -ne 0) { throw ($diagnostics | Out-String) }
        $template = Get-Content -LiteralPath $output -Raw | ConvertFrom-Json -AsHashtable
        $resources = $template.resources -is [System.Collections.IDictionary] ? @($template.resources.Values) : @($template.resources)
        $testModules = @($resources | Where-Object {
                $_.type -eq 'Microsoft.Resources/deployments' -and $_.properties.parameters.ContainsKey('primaryAgentPoolProfiles')
            })
        if ($testModules.Count -ne 1) { throw "Expected one tested AKS module in the $Name fixture." }
        [pscustomobject]@{
            Template = $template
            Resources = $resources
            TestModule = $testModules[0]
        }
    }
}

Describe 'Flux protected settings' {
    It 'Preserves secure settings in nested Flux configurations' {
        $fixture = Get-AksFixture -Name 'defaults'
        $definitions = $fixture.TestModule.properties.template.definitions
        $fluxType = $definitions.extensionType.properties.fluxConfigurations.items
        if ($fluxType.ContainsKey('$ref')) {
            $fluxType = $definitions[$fluxType.'$ref'.Replace('#/definitions/', '')]
        }

        $fluxType.properties.configurationProtectedSettings.type | Should -Be 'secureObject'
    }

    It 'Exercises secure Flux forwarding in the required WAF scenario' {
        $fixture = Get-AksFixture -Name 'waf-aligned'
        $fixture.Template.parameters.fluxHttpsKey.type | Should -Be 'secureString'
        $extension = $fixture.TestModule.properties.parameters.fluxExtension.value
        $extension.fluxConfigurations[0].configurationProtectedSettings.httpsKey | Should -Be "[parameters('fluxHttpsKey')]"
        $extension.ContainsKey('releaseTrain') | Should -BeFalse
        $extension.fluxConfigurations[0].gitRepository.url | Should -Be 'https://github.com/Azure/arc-k8s-demo'
        $fixture.TestModule.copy.mode | Should -Be 'serial'
        $fixture.TestModule.copy.count | Should -Be "[length(createArray('init', 'idem'))]"
    }
}

Describe 'Flux reconciliation validation' {
    BeforeAll {
        $validationScript = Join-Path $modulePath 'tests/e2e/waf-aligned/Validate-FluxReconciliation.ps1'
    }

    BeforeEach {
        Mock Start-Sleep {}
    }

    It 'Waits for Reader access and reconciliation before succeeding' {
        $script:fluxReads = 0
        Mock Invoke-AzRestMethod {
            $script:fluxReads++
            switch ($script:fluxReads) {
                1 { @{ StatusCode = 403 } }
                2 { @{ StatusCode = 200; Content = '{"properties":{"provisioningState":"Succeeded","complianceState":"Pending"}}' } }
                3 { @{ StatusCode = 200; Content = '{"properties":{"provisioningState":"Succeeded","complianceState":"Compliant"}}' } }
                default { throw 'Unexpected extra Flux read.' }
            }
        }

        & $validationScript | Should -Contain 'Flux reconciled the namespace manifests after init and idem.'
        Should -Invoke Start-Sleep -Times 2 -Exactly
    }

    It 'Fails rather than accepting a failed deployment' {
        Mock Invoke-AzRestMethod {
            @{ StatusCode = 200; Content = '{"properties":{"provisioningState":"Failed","complianceState":"Compliant"}}' }
        }

        { & $validationScript } | Should -Throw '*provisioning failed*'
    }

    It 'Surfaces unexpected API errors' {
        Mock Invoke-AzRestMethod { @{ StatusCode = 500; Content = 'test API failure' } }

        { & $validationScript } | Should -Throw '*HTTP 500: test API failure*'
    }

    It 'Fails when reconciliation never completes' {
        $script:clockReads = 0
        Mock Get-Date {
            $script:clockReads++
            ([datetime]'2026-01-01').AddMinutes(30 * ($script:clockReads - 1))
        }
        Mock Invoke-AzRestMethod {
            @{ StatusCode = 200; Content = '{"properties":{"provisioningState":"Succeeded","complianceState":"Pending"}}' }
        }

        { & $validationScript } | Should -Throw '*within 20 minutes*'
        Should -Invoke Invoke-AzRestMethod -Times 1 -Exactly
    }
}

Describe 'Default fixture compatibility' {
    BeforeAll {
        $fixture = Get-AksFixture -Name 'defaults'
        $parameters = $fixture.TestModule.properties.parameters
        $pools = @($parameters.primaryAgentPoolProfiles.value)
        $clusterResources = $fixture.TestModule.properties.template.resources
        $clusterResources = $clusterResources -is [System.Collections.IDictionary] ? @($clusterResources.Values) : @($clusterResources)
        $cluster = @($clusterResources | Where-Object type -EQ 'Microsoft.ContainerService/managedClusters')[0]
    }

    It 'Uses the supported zonal system-pool size and preserves the node count' {
        $pools.Count | Should -Be 1
        $pools[0].vmSize | Should -Be 'Standard_D2s_v5'
        $pools[0].count | Should -Be 3
        $pools[0].mode | Should -Be 'System'
    }

    It 'Preserves the module default zone and OS disk settings' {
        $pools[0].ContainsKey('availabilityZones') | Should -BeFalse
        $pools[0].ContainsKey('osDiskType') | Should -BeFalse
        $cluster.properties.agentPoolProfiles | Should -Match 'createArray\(1, 2, 3\)'
    }

    It 'Keeps sequential initial and idempotency deployments' {
        $fixture.TestModule.copy.mode | Should -Be 'serial'
        $fixture.TestModule.copy.batchSize | Should -Be 1
        $fixture.TestModule.copy.count | Should -Be "[length(createArray('init', 'idem'))]"
    }
}

Describe 'Kubenet fixture compatibility' {
    BeforeAll {
        $fixture = Get-AksFixture -Name 'kubenet'
        $template = $fixture.Template
        $resources = $fixture.Resources
        $testModule = $fixture.TestModule
        $parameters = $testModule.properties.parameters
        $primaryPools = @($parameters.primaryAgentPoolProfiles.value)
        $userPools = @($parameters.agentPools.value)
    }

    It 'Uses a supported size in the manual scale profile' {
        $profiles = @($userPools[0].virtualMachinesProfile.scale.manual)
        $profiles.Count | Should -Be 1
        $profiles[0].size | Should -Be 'Standard_D8ds_v5'
    }

    It 'Keeps two manually scaled Virtual Machines user nodes' {
        $userPools.Count | Should -Be 1
        $userPools[0].type | Should -Be 'VirtualMachines'
        $userPools[0].mode | Should -Be 'User'
        $userPools[0].virtualMachinesProfile.scale.manual[0].count | Should -Be 2
    }

    It 'Keeps the user pool Linux OS and disk size' {
        $userPools[0].osType | Should -Be 'Linux'
        $userPools[0].osDiskSizeGB | Should -Be 128
    }

    It 'Keeps the existing zonal scale-set system pool' {
        $primaryPools.Count | Should -Be 1
        $primaryPools[0].type | Should -Be 'VirtualMachineScaleSets'
        $primaryPools[0].mode | Should -Be 'System'
        $primaryPools[0].vmSize | Should -Be 'Standard_D8ds_v5'
        $primaryPools[0].availabilityZones.Count | Should -Be 1
        $primaryPools[0].availabilityZones[0] | Should -Be 3
    }

    It 'Keeps the system pool autoscaling bounds' {
        $primaryPools[0].count | Should -Be 1
        $primaryPools[0].enableAutoScaling | Should -BeTrue
        $primaryPools[0].minCount | Should -Be 1
        $primaryPools[0].maxCount | Should -Be 3
    }

    It 'Keeps the kubenet network plugin' {
        $parameters.networkPlugin.value | Should -Be 'kubenet'
    }

    It 'Lets CI choose the resource location' {
        $template.parameters.resourceLocation.defaultValue | Should -Be '[deployment().location]'
        $resourceGroups = @($resources | Where-Object type -EQ 'Microsoft.Resources/resourceGroups')
        $resourceGroups.Count | Should -Be 1
        $resourceGroups[0].location | Should -Be "[parameters('resourceLocation')]"
    }

    It 'Keeps sequential initial and idempotency deployments' {
        $testModule.copy.count | Should -Be "[length(createArray('init', 'idem'))]"
        $testModule.copy.mode | Should -Be 'serial'
        $testModule.copy.batchSize | Should -Be 1
    }

    Context 'Custom role-assignment names' {
        BeforeAll {
            $source = Get-Content -LiteralPath (Join-Path $modulePath 'tests' 'e2e' 'kubenet' 'main.test.bicep') -Raw
            $roleMatches = [regex]::Matches($source, '(?s)\{\s*name:\s*(?<expression>guid\(.*?)\s+roleDefinitionIdOrName:')
            if ($roleMatches.Count -ne 2) { throw 'Expected exactly two explicit kubenet role-assignment names.' }
            $expressions = @($roleMatches | ForEach-Object { $_.Groups['expression'].Value.Trim() })
            $scenarios = @(
                @{}
                @{ Subscription = '22222222-2222-2222-2222-222222222222' }
                @{ Group = 'fixture-b' }
                @{ Principal = '44444444-4444-4444-4444-444444444444' }
                @{ Prefix = 'local' }
                @{ Short = 'another' }
            )
            $parameterLines = @('using none')
            for ($scopeIndex = 0; $scopeIndex -lt $scenarios.Count; $scopeIndex++) {
                $scenario = $scenarios[$scopeIndex]
                $subscription = $scenario.Subscription ?? '11111111-1111-1111-1111-111111111111'
                $group = $scenario.Group ?? 'fixture-a'
                $principal = $scenario.Principal ?? '33333333-3333-3333-3333-333333333333'
                $prefix = $scenario.Prefix ?? 'gci'
                $short = $scenario.Short ?? $template.parameters.serviceShort.defaultValue
                $groupId = "/subscriptions/$subscription/resourceGroups/$group"
                $identityId = "$groupId/providers/Microsoft.ManagedIdentity/userAssignedIdentities/fixture-identity"
                foreach ($attempt in 1..3) {
                    $location = @('norwayeast', 'swedencentral', 'koreacentral')[$attempt - 1]
                    foreach ($iteration in @('init', 'idem')) {
                        for ($roleIndex = 0; $roleIndex -lt $expressions.Count; $roleIndex++) {
                            $expression = $expressions[$roleIndex].
                            Replace('resourceGroup.id', "'$groupId'").
                            Replace('resourceGroup.name', "'$group'").
                            Replace('subscription().subscriptionId', "'$subscription'").
                            Replace('nestedDependencies.outputs.managedIdentityPrincipalId', "'$principal'").
                            Replace('nestedDependencies.outputs.managedIdentityResourceId', "'$identityId'").
                            Replace('namePrefix', "'$prefix'").
                            Replace('serviceShort', "'$short'").
                            Replace('deployment().name', "'root-$attempt'").
                            Replace('deployment().location', "'$location'").
                            Replace('resourceLocation', "'$location'").
                            Replace('iteration', "'$iteration'")
                            $parameterLines += "param role${roleIndex}scope${scopeIndex}t${attempt}${iteration} = $expression"
                        }
                    }
                }
            }
            $parameterPath = Join-Path $TestDrive 'kubenet-role-names.bicepparam'
            $parameterOutput = Join-Path $TestDrive 'kubenet-role-names.json'
            $parameterLines -join "`n" | Set-Content -LiteralPath $parameterPath
            $diagnostics = bicep build-params $parameterPath --no-restore --outfile $parameterOutput 2>&1
            if ($LASTEXITCODE -ne 0) { throw ($diagnostics | Out-String) }
            $names = (Get-Content -LiteralPath $parameterOutput -Raw | ConvertFrom-Json -AsHashtable).parameters
            $assignments = @($parameters.roleAssignments.value)
        }

        It 'Separates <role> assignment names across <dimension>' -ForEach @(
            @{ role = 'Reader'; roleIndex = 0; dimension = 'subscriptions'; scopeIndex = 1 }
            @{ role = 'Contributor'; roleIndex = 1; dimension = 'subscriptions'; scopeIndex = 1 }
            @{ role = 'Reader'; roleIndex = 0; dimension = 'resource groups'; scopeIndex = 2 }
            @{ role = 'Contributor'; roleIndex = 1; dimension = 'resource groups'; scopeIndex = 2 }
            @{ role = 'Reader'; roleIndex = 0; dimension = 'recreated principals'; scopeIndex = 3 }
            @{ role = 'Contributor'; roleIndex = 1; dimension = 'recreated principals'; scopeIndex = 3 }
            @{ role = 'Reader'; roleIndex = 0; dimension = 'cluster name prefixes'; scopeIndex = 4 }
            @{ role = 'Contributor'; roleIndex = 1; dimension = 'cluster name prefixes'; scopeIndex = 4 }
            @{ role = 'Reader'; roleIndex = 0; dimension = 'cluster short names'; scopeIndex = 5 }
            @{ role = 'Contributor'; roleIndex = 1; dimension = 'cluster short names'; scopeIndex = 5 }
        ) {
            $names["role${roleIndex}scope${scopeIndex}t1init"].value |
                Should -Not -Be $names["role${roleIndex}scope0t1init"].value
        }

        It 'Keeps <role> names stable for retained resources across init, idem and regional retries' -ForEach @(
            @{ role = 'Reader'; roleIndex = 0 }
            @{ role = 'Contributor'; roleIndex = 1 }
        ) {
            for ($scopeIndex = 0; $scopeIndex -lt $scenarios.Count; $scopeIndex++) {
                $scopedNames = @(
                    foreach ($attempt in 1..3) {
                        foreach ($iteration in @('init', 'idem')) {
                            $names["role${roleIndex}scope${scopeIndex}t${attempt}${iteration}"].value
                        }
                    }
                )
                @($scopedNames | Select-Object -Unique).Count | Should -Be 1
            }
        }

        It 'Produces distinct valid GUIDs for both explicit assignments' {
            foreach ($entry in $names.Values) {
                $entry.value | Should -Match '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
            }
            for ($scopeIndex = 0; $scopeIndex -lt $scenarios.Count; $scopeIndex++) {
                $names["role0scope${scopeIndex}t1init"].value |
                    Should -Not -Be $names["role1scope${scopeIndex}t1init"].value
            }
        }

        It 'Keeps two explicit-name cases and the third automatic-name case' {
            $assignments.Count | Should -Be 3
            $assignments[0].ContainsKey('name') | Should -BeTrue
            $assignments[1].ContainsKey('name') | Should -BeTrue
            $assignments[2].ContainsKey('name') | Should -BeFalse
        }

        It 'Preserves all roles, principal types and managed-identity references' {
            $assignments[0].roleDefinitionIdOrName | Should -BeExactly 'Reader'
            $assignments[1].roleDefinitionIdOrName | Should -BeExactly 'b24988ac-6180-42a0-ab88-20f7382dd24c'
            $assignments[2].roleDefinitionIdOrName |
                Should -BeExactly "[subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '43d0d8ad-25c7-4714-9337-8ba259a9fe05')]"
            foreach ($assignment in $assignments) {
                $assignment.principalType | Should -BeExactly 'ServicePrincipal'
                $assignment.principalId | Should -BeExactly $assignments[0].principalId
                $assignment.principalId | Should -Match '\.outputs\.managedIdentityPrincipalId\.value'
            }
            $identities = @($parameters.managedIdentities.value.userAssignedResourceIds)
            $identities.Count | Should -Be 1
            $identities[0] | Should -Match '\.outputs\.managedIdentityResourceId\.value'
        }
    }
}

Describe 'AKS deployment properties' {
    BeforeAll {
        function Get-AksSnapshot {
            param ([string] $Settings)

            $source = [IO.Path]::GetRelativePath($TestDrive, (Resolve-Path (Join-Path $modulePath 'main.bicep')).Path).Replace('\', '/')
            $parameterPath = Join-Path $TestDrive 'cluster.bicepparam'
            @"
using '$source'
param name = 'aks-test'
param networkPlugin = 'azure'
param networkDataplane = 'cilium'
$Settings
"@ | Set-Content -LiteralPath $parameterPath
            $diagnostics = bicep snapshot $parameterPath --mode overwrite --subscription-id '11111111-1111-1111-1111-111111111111' --resource-group 'test-rg' --location 'westeurope' 2>&1
            if ($LASTEXITCODE -ne 0) { throw ($diagnostics | Out-String) }
            $snapshot = Get-Content (Join-Path $TestDrive 'cluster.snapshot.json') -Raw | ConvertFrom-Json -AsHashtable
            $snapshot.diagnostics | Should -BeNullOrEmpty
            $snapshot.predictedResources
        }
    }

    It 'Keeps Cilium overlay and leaves Gateway API unconfigured without opt-in' {
        $resources = Get-AksSnapshot "param primaryAgentPoolProfiles = [{ name: 'system' }]"
        $cluster = $resources | Where-Object type -EQ 'Microsoft.ContainerService/managedClusters'
        $cluster.properties.networkProfile.networkPluginMode | Should -Be 'overlay'
        $cluster.properties.ingressProfile.gatewayAPI | Should -BeNullOrEmpty
        $cluster.properties.ingressProfile.webAppRouting.gatewayAPIImplementations | Should -BeNullOrEmpty
    }

    It 'Omits overlay for a primary pod subnet and forwards the managed Gateway API controller' {
        $resources = Get-AksSnapshot @'
param primaryAgentPoolProfiles = [{ name: 'system', podSubnetResourceId: 'system-subnet' }]
param networkPluginMode = 'overlay'
param gatewayAPI = { installation: 'Standard' }
param gatewayAPIImplementations = { appRoutingIstio: { mode: 'Enabled' } }
'@
        $cluster = $resources | Where-Object type -EQ 'Microsoft.ContainerService/managedClusters'
        $cluster.properties.networkProfile.networkPluginMode | Should -BeNullOrEmpty
        $cluster.properties.agentPoolProfiles[0].podSubnetID | Should -Be 'system-subnet'
        $cluster.properties.ingressProfile.gatewayAPI.installation | Should -Be 'Standard'
        $cluster.properties.ingressProfile.webAppRouting.gatewayAPIImplementations.appRoutingIstio.mode | Should -Be 'Enabled'
    }

    It 'Detects a secondary-only pod subnet and preserves independent capacity reservations' {
        $resources = Get-AksSnapshot @'
param primaryAgentPoolProfiles = [{ name: 'system', capacityReservationGroupResourceId: 'system-crg' }]
param agentPools = [{ name: 'user', mode: 'User', podSubnetResourceId: 'user-subnet', capacityReservationGroupResourceId: 'user-crg' }]
param gatewayAPI = { installation: 'Disabled' }
'@
        $cluster = $resources | Where-Object type -EQ 'Microsoft.ContainerService/managedClusters'
        $pool = $resources | Where-Object type -EQ 'Microsoft.ContainerService/managedClusters/agentPools'
        $cluster.properties.networkProfile.networkPluginMode | Should -BeNullOrEmpty
        $cluster.properties.ingressProfile.gatewayAPI.installation | Should -Be 'Disabled'
        $cluster.properties.agentPoolProfiles[0].capacityReservationGroupID | Should -Be 'system-crg'
        $pool.properties.capacityReservationGroupID | Should -Be 'user-crg'
        $pool.properties.podSubnetID | Should -Be 'user-subnet'
    }
}

Describe 'Maximum fixture compatibility' {
    BeforeAll {
        $fixture = Get-AksFixture -Name 'max'
        $parameters = $fixture.TestModule.properties.parameters
        $primaryPools = @($parameters.primaryAgentPoolProfiles.value)
        $userPools = @($parameters.agentPools.value)
        if ($userPools.Count -ne 1 -or $userPools[0].name -cne 'userpool1') {
            throw 'Expected the maximum fixture userpool1.'
        }
        $userPool = $userPools[0]
        $dependencies = @($fixture.Resources | Where-Object { $_.name -match '-nestedDependencies|-paramNested' })[0]
        $dependencyResources = $dependencies.properties.template.resources
        $dependencyResources = $dependencyResources -is [System.Collections.IDictionary] ? @($dependencyResources.Values) : @($dependencyResources)
        $virtualNetwork = @($dependencyResources | Where-Object type -EQ 'Microsoft.Network/virtualNetworks')[0]
        $applicationGateway = @($dependencyResources | Where-Object type -EQ 'Microsoft.Network/applicationGateways')[0]
    }

    It 'Uses the Dds_v5 size for the user pool' {
        $userPool.vmSize | Should -Be 'Standard_D2ds_v5'
    }

    It 'Keeps the ephemeral Linux OS disk' {
        $userPool.osType | Should -Be 'Linux'
        $userPool.osDiskType | Should -Be 'Ephemeral'
        $userPool.osDiskSizeGB | Should -Be 30
    }

    It 'Keeps the zonal scale-set user pool and autoscaling bounds' {
        $userPool.type | Should -Be 'VirtualMachineScaleSets'
        $userPool.mode | Should -Be 'User'
        $userPool.availabilityZones.Count | Should -Be 1
        $userPool.availabilityZones[0] | Should -Be 1
        $userPool.count | Should -Be 1
        $userPool.enableAutoScaling | Should -BeTrue
        $userPool.minCount | Should -Be 1
        $userPool.maxCount | Should -Be 2
    }

    It 'Keeps the managed system disk and two system-pool zones' {
        $primaryPools.Count | Should -Be 1
        $primaryPools[0].vmSize | Should -Be 'Standard_D2s_v5'
        $primaryPools[0].type | Should -Be 'VirtualMachineScaleSets'
        $primaryPools[0].mode | Should -Be 'System'
        $primaryPools[0].count | Should -Be 1
        $primaryPools[0].enableAutoScaling | Should -BeTrue
        $primaryPools[0].minCount | Should -Be 1
        $primaryPools[0].maxCount | Should -Be 3
        $primaryPools[0].osDiskType | Should -Be 'Managed'
        $primaryPools[0].osDiskSizeGB | Should -Be 128
        $primaryPools[0].availabilityZones.Count | Should -Be 2
        $primaryPools[0].availabilityZones[0] | Should -Be 1
        $primaryPools[0].availabilityZones[1] | Should -Be 2
    }

    It 'Lets CI choose the resource location' {
        $fixture.Template.parameters.resourceLocation.defaultValue | Should -Be '[deployment().location]'
        $parameters.location.value | Should -Be "[parameters('resourceLocation')]"
        $resourceGroups = @($fixture.Resources | Where-Object type -EQ 'Microsoft.Resources/resourceGroups')
        $resourceGroups.Count | Should -Be 1
        $resourceGroups[0].location | Should -Be "[parameters('resourceLocation')]"
    }

    It 'Keeps sequential initial and idempotency deployments' {
        $fixture.TestModule.copy.count | Should -Be "[length(createArray('init', 'idem'))]"
        $fixture.TestModule.copy.mode | Should -Be 'serial'
        $fixture.TestModule.copy.batchSize | Should -Be 1
    }

    It 'Delegates only the gateway subnet to the Application Gateway service' {
        $subnet = @($virtualNetwork.properties.subnets | Where-Object name -EQ 'appGatewaySubnet')[0]
        $subnet.properties.Contains('delegations') | Should -BeTrue
        @($subnet.properties.delegations).Count | Should -Be 1
        $subnet.properties.delegations[0].properties.serviceName | Should -BeExactly 'Microsoft.Network/applicationGateways'
        $gatewaySubnets = @($virtualNetwork.properties.subnets | Where-Object {
                $_.properties.delegations.properties.serviceName -contains 'Microsoft.Network/applicationGateways'
            })
        $gatewaySubnets.Count | Should -Be 1
        $gatewaySubnets[0].name | Should -BeExactly 'appGatewaySubnet'
    }

    It 'Preserves subnet ranges, policies and the API server delegation' {
        @($virtualNetwork.properties.subnets).Count | Should -Be 4
        $podSubnet = @($virtualNetwork.properties.subnets | Where-Object name -EQ 'podSubnet')[0]
        $podSubnet.properties.addressPrefix | Should -BeExactly '10.0.32.0/19'
        $primaryPools[0].podSubnetResourceId | Should -Match '\.outputs\.podSubnetResourceId\.value'
        $userPool.podSubnetResourceId | Should -Be $primaryPools[0].podSubnetResourceId
        $defaultSubnet = @($virtualNetwork.properties.subnets | Where-Object name -EQ 'defaultSubnet')[0]
        $defaultSubnet.properties.addressPrefix | Should -BeExactly '10.0.0.0/20'
        $defaultSubnet.properties.privateEndpointNetworkPolicies | Should -BeExactly 'Disabled'
        $defaultSubnet.properties.privateLinkServiceNetworkPolicies | Should -BeExactly 'Enabled'
        $gatewaySubnet = @($virtualNetwork.properties.subnets | Where-Object name -EQ 'appGatewaySubnet')[0]
        $gatewaySubnet.properties.addressPrefix | Should -BeExactly '10.0.16.0/24'
        $apiSubnet = @($virtualNetwork.properties.subnets | Where-Object name -EQ 'apiServerSubnet')[0]
        $apiSubnet.properties.addressPrefix | Should -BeExactly '10.0.17.0/28'
        @($apiSubnet.properties.delegations).Count | Should -Be 1
        $apiSubnet.properties.delegations[0].properties.serviceName | Should -BeExactly 'Microsoft.ContainerService/managedClusters'
    }

    It 'Keeps the gateway and ingress add-on connected to the delegated subnet' {
        $applicationGateway.properties.gatewayIPConfigurations[0].properties.subnet.id | Should -Match '/subnets/appGatewaySubnet'
        $applicationGateway.properties.gatewayIPConfigurations[0].properties.subnet.id | Should -Match "parameters\('virtualNetworkName'\)"
        $applicationGateway.properties.sku.name | Should -BeExactly 'Standard_v2'
        $applicationGateway.properties.sku.capacity | Should -Be 2
        $gatewayOutputs = @($dependencies.properties.template.outputs.GetEnumerator() | Where-Object {
                $_.Value.value -match 'Microsoft.Network/applicationGateways'
            })
        $gatewayOutputs.Count | Should -Be 1
        $parameters | ConvertTo-Json -Depth 30 -Compress |
            Should -Match "\.outputs\.$([regex]::Escape($gatewayOutputs[0].Key))\.value"
    }
}

Describe 'Private fixture compatibility' {
    BeforeAll {
        $fixture = Get-AksFixture -Name 'priv'
        $parameters = $fixture.TestModule.properties.parameters
        $primaryPools = @($parameters.primaryAgentPoolProfiles.value)
        $userPools = @($parameters.agentPools.value)
        if ($primaryPools.Count -ne 1 -or $userPools.Count -ne 1) {
            throw 'Expected one system pool and one user pool in the private fixture.'
        }
        $pools = @($primaryPools[0], $userPools[0])
    }

    It 'Uses the D8ds_v5 size for both pools' {
        foreach ($pool in $pools) {
            $pool.vmSize | Should -Be 'Standard_D8ds_v5'
        }
    }

    It 'Keeps both scale-set pools in zone three' {
        $primaryPools[0].mode | Should -Be 'System'
        $userPools[0].mode | Should -Be 'User'
        foreach ($pool in $pools) {
            $pool.type | Should -Be 'VirtualMachineScaleSets'
            $pool.availabilityZones.Count | Should -Be 1
            $pool.availabilityZones[0] | Should -Be 3
        }
    }

    It 'Keeps the initial node counts and autoscaling bounds' {
        $primaryPools[0].count | Should -Be 1
        $userPools[0].count | Should -Be 2
        foreach ($pool in $pools) {
            $pool.enableAutoScaling | Should -BeTrue
            $pool.minCount | Should -Be 1
            $pool.maxCount | Should -Be 3
        }
    }

    It 'Keeps the Linux disks, pod limits and system taint' {
        $primaryPools[0].osDiskSizeGB | Should -Be 0
        $userPools[0].osDiskSizeGB | Should -Be 128
        $userPools[0].minPods | Should -Be 2
        $primaryPools[0].nodeTaints | Should -Contain 'CriticalAddonsOnly=true:NoSchedule'
        foreach ($pool in $pools) {
            $pool.osType | Should -Be 'Linux'
            $pool.maxPods | Should -Be 30
        }
    }

    It 'Keeps private networking, custom DNS and managed identity access' {
        $parameters.apiServerAccessProfile.value.enablePrivateCluster | Should -BeTrue
        $parameters.apiServerAccessProfile.value.privateDNSZone | Should -Match '\.outputs\.privateDnsZoneResourceId\.value'
        $parameters.networkPlugin.value | Should -Be 'azure'
        $parameters.aadProfile.value.enableAzureRBAC | Should -BeTrue
        $parameters.aadProfile.value.managed | Should -BeTrue
        $identities = @($parameters.managedIdentities.value.userAssignedResourceIds)
        $identities.Count | Should -Be 1
        $identities[0] | Should -Match '\.outputs\.managedIdentityResourceId\.value'
        $primaryPools[0].vnetSubnetResourceId | Should -Match '\.outputs\.vNetResourceId\.value'
        $primaryPools[0].vnetSubnetResourceId | Should -Be $userPools[0].vnetSubnetResourceId
    }

    It 'Lets CI choose the resource location' {
        $fixture.Template.parameters.resourceLocation.defaultValue | Should -Be '[deployment().location]'
        $parameters.ContainsKey('location') | Should -BeFalse
        $resourceGroups = @($fixture.Resources | Where-Object type -EQ 'Microsoft.Resources/resourceGroups')
        $resourceGroups.Count | Should -Be 1
        $resourceGroups[0].location | Should -Be "[parameters('resourceLocation')]"
    }

    It 'Keeps sequential initial and idempotency deployments' {
        $fixture.TestModule.copy.count | Should -Be "[length(createArray('init', 'idem'))]"
        $fixture.TestModule.copy.mode | Should -Be 'serial'
        $fixture.TestModule.copy.batchSize | Should -Be 1
    }
}

Describe 'AKS fixture scope isolation: <Scenario>' -ForEach @(
    @{ Scenario = 'priv' }
    @{ Scenario = 'waf-aligned' }
) {
    BeforeAll {
        $fixture = Get-AksFixture -Name $Scenario
        $sourcePath = Join-Path $modulePath 'tests' 'e2e' $Scenario 'main.test.bicep'
        $source = Get-Content -LiteralPath $sourcePath -Raw
        $dependencySource = Get-Content -LiteralPath (Join-Path (Split-Path $sourcePath) 'dependencies.bicep') -Raw
        $moduleSource = Get-Content -LiteralPath (Join-Path $modulePath 'main.bicep') -Raw
        $expressions = @{}
        foreach ($item in @(
                @{ Name = 'Group'; Source = $source; Pattern = '(?m)^param resourceGroupName string = (?<expression>[^\r\n]+)' }
                @{ Name = 'Cluster'; Source = $source; Pattern = '(?s)module testDeployment .*?params:\s*\{\s*name:\s*(?<expression>[^\r\n]+)' }
                @{ Name = 'Network'; Source = $source; Pattern = '(?m)^\s+virtualNetworkName:\s*(?<expression>[^\r\n]+)' }
                @{ Name = 'Identity'; Source = $source; Pattern = '(?m)^\s+managedIdentityName:\s*(?<expression>[^\r\n]+)' }
                @{ Name = 'Dns'; Source = $source; Pattern = '(?m)^\s+privateDnsZoneName:\s*(?<expression>[^\r\n]+)' }
                @{ Name = 'NodeGroup'; Source = $moduleSource; Pattern = '(?m)^param nodeResourceGroup string = (?<expression>[^\r\n]+)' }
                @{ Name = 'NetworkRole'; Source = $dependencySource; Pattern = "(?s)resource msiVnetRoleAssignment '[^']+' = \{\s*name:\s*(?<expression>[^\r\n]+)" }
                @{ Name = 'DnsRole'; Source = $dependencySource; Pattern = "(?s)resource msiPrivDnsZoneRoleAssignment '[^']+' = \{\s*name:\s*(?<expression>[^\r\n]+)" }
            )) {
            $matches = [regex]::Matches($item.Source, $item.Pattern)
            if ($matches.Count -ne 1) { throw "Expected one $($item.Name) naming expression in the $Scenario fixture." }
            $expressions[$item.Name] = $matches[0].Groups['expression'].Value.Trim()
        }

        $cases = @(
            @{ Deployment = 'root-one'; Location = 'norwayeast'; Prefix = 'gci' }
            @{ Deployment = 'root-two'; Location = 'koreacentral'; Prefix = 'gci' }
            @{ Deployment = 'root-three'; Location = 'swedencentral'; Prefix = 'gci' }
            @{ Deployment = 'later-run'; Location = 'norwayeast'; Prefix = 'gci' }
            @{ Deployment = 'root-one'; Location = 'norwayeast'; Prefix = 'gci' }
            @{ Deployment = 'root-one'; Location = 'koreacentral'; Prefix = 'gci' }
            @{ Deployment = 'root-one'; Location = 'norwayeast'; Prefix = 'gci'; Subscription = '22222222-2222-2222-2222-222222222222' }
            @{ Deployment = ('r' * 64); Location = 'australiasoutheast'; Prefix = 'local' }
            @{ Deployment = ('r' * 64); Location = 'australiasoutheast'; Prefix = 'abcdefghij' }
        )
        $parameterLines = @('using none')
        for ($index = 0; $index -lt $cases.Count; $index++) {
            $case = $cases[$index]
            $subscription = $case.Subscription ?? '11111111-1111-1111-1111-111111111111'
            $bound = @{}
            foreach ($key in @('Group', 'Cluster', 'Network', 'Identity', 'Dns')) {
                $bound[$key] = $expressions[$key].
                Replace('deployment().name', "'$($case.Deployment)'").
                Replace('resourceLocation', "'$($case.Location)'").
                Replace('namePrefix', "'$($case.Prefix)'").
                Replace('serviceShort', "'$($fixture.Template.parameters.serviceShort.defaultValue)'")
            }
            $nodeExpression = $expressions.NodeGroup.Replace('resourceGroup().name', "group$index")
            $nodeExpression = [regex]::Replace($nodeExpression, '\bname\b', "cluster$index")
            $networkRole = $expressions.NetworkRole.Replace('resourceGroup().id', "groupId$index").Replace('managedIdentity.id', "identityId$index")
            $dnsRole = $expressions.DnsRole.Replace('resourceGroup().id', "groupId$index").Replace('managedIdentity.id', "identityId$index")
            $parameterLines += @"
var group$index = $($bound.Group)
var cluster$index = $($bound.Cluster)
var nodeGroup$index = $nodeExpression
var groupId$index = concat('/subscriptions/$subscription/resourceGroups/', group$index)
var networkId$index = concat(groupId$index, '/providers/Microsoft.Network/virtualNetworks/', $($bound.Network))
var identityId$index = concat(groupId$index, '/providers/Microsoft.ManagedIdentity/userAssignedIdentities/', $($bound.Identity))
var dnsId$index = concat(groupId$index, '/providers/Microsoft.Network/privateDnsZones/', $($bound.Dns))
param names$index = {
  group: group$index
  nodeGroup: nodeGroup$index
  groupId: groupId$index
  networkId: networkId$index
  identityId: identityId$index
  dnsId: dnsId$index
  clusterId: concat(groupId$index, '/providers/Microsoft.ContainerService/managedClusters/', cluster$index)
  nodeGroupId: concat('/subscriptions/$subscription/resourceGroups/', nodeGroup$index)
  networkRoleId: concat(networkId$index, '/providers/Microsoft.Authorization/roleAssignments/', $networkRole)
  dnsRoleId: concat(dnsId$index, '/providers/Microsoft.Authorization/roleAssignments/', $dnsRole)
}
"@
        }
        $parameterPath = Join-Path $TestDrive "$Scenario-scopes.bicepparam"
        $parameterOutput = Join-Path $TestDrive "$Scenario-scopes.json"
        $parameterLines -join "`n" | Set-Content -LiteralPath $parameterPath
        $diagnostics = bicep build-params $parameterPath --no-restore --outfile $parameterOutput 2>&1
        if ($LASTEXITCODE -ne 0) { throw ($diagnostics | Out-String) }
        $names = (Get-Content -LiteralPath $parameterOutput -Raw | ConvertFrom-Json -AsHashtable).parameters
    }

    It 'Separates retries, later runs and changed locations into different resource groups' {
        $groups = @(0, 1, 2, 3, 5 | ForEach-Object { $names["names$_"].value.groupId })
        @($groups | Select-Object -Unique).Count | Should -Be 5
    }

    It 'Does not reuse cluster, network, identity, DNS, node-group or role IDs after an earlier deployment' {
        foreach ($property in @('clusterId', 'networkId', 'identityId', 'dnsId', 'nodeGroupId', 'networkRoleId', 'dnsRoleId')) {
            $ids = @(0..3 | ForEach-Object { $names["names$_"].value[$property] })
            @($ids | Select-Object -Unique).Count | Should -Be 4 -Because "$property must not be targeted by earlier cleanup"
        }
    }

    It 'Keeps names deterministic for the same root deployment and location' {
        $names.names0.value | ConvertTo-Json -Compress |
            Should -BeExactly ($names.names4.value | ConvertTo-Json -Compress)
    }

    It 'Scopes initial and idempotency deployments to the same resource group' {
        $fixture.TestModule.copy.count | Should -Be "[length(createArray('init', 'idem'))]"
        $fixture.TestModule.copy.mode | Should -Be 'serial'
        $fixture.TestModule.copy.batchSize | Should -Be 1
        $fixture.TestModule.resourceGroup | Should -Be "[parameters('resourceGroupName')]"
        $fixture.TestModule.properties.parameters.name.value | Should -Not -Match 'copyIndex'
        $fixture.TestModule.properties.parameters.ContainsKey('nodeResourceGroup') | Should -BeFalse
        $fixture.TestModule.properties.template.parameters.nodeResourceGroup.defaultValue | Should -Match 'resourceGroup\(\)\.name'
    }

    It 'Preserves the caller resource-group override for every fixture module' {
        $overrideSource = Join-Path $TestDrive "$Scenario-override.bicepparam"
        $overrideOutput = Join-Path $TestDrive "$Scenario-override.json"
        @"
using './$Scenario.json'
param resourceGroupName = 'explicit-aks-test-rg'
"@ | Set-Content -LiteralPath $overrideSource
        $diagnostics = bicep build-params $overrideSource --no-restore --outfile $overrideOutput 2>&1
        if ($LASTEXITCODE -ne 0) { throw ($diagnostics | Out-String) }
        $override = Get-Content -LiteralPath $overrideOutput -Raw | ConvertFrom-Json -AsHashtable
        $override.parameters.resourceGroupName.value | Should -BeExactly 'explicit-aks-test-rg'
        $fixture.Template.parameters.resourceGroupName.type | Should -Be 'string'
        $fixture.Template.parameters.resourceGroupName.maxLength | Should -Be 90
        $groups = @($fixture.Resources | Where-Object type -EQ 'Microsoft.Resources/resourceGroups')
        $groups.Count | Should -Be 1
        $groups[0].name | Should -Be "[parameters('resourceGroupName')]"
        foreach ($module in @($fixture.Resources | Where-Object type -EQ 'Microsoft.Resources/deployments')) {
            $module.resourceGroup | Should -Be "[parameters('resourceGroupName')]"
        }
    }

    It 'Produces valid main and node resource-group names for CI and local prefixes' {
        foreach ($entry in $names.Values) {
            $entry.value.group | Should -Match '^[a-zA-Z0-9_.()-]{1,90}$'
            $entry.value.group | Should -Match '^dep-'
            $entry.value.nodeGroup | Should -Match '^[a-zA-Z0-9_.()-]{1,80}$'
        }
    }

    It 'Keeps all resource IDs subscription-scoped' {
        foreach ($property in @('groupId', 'clusterId', 'networkId', 'identityId', 'dnsId', 'nodeGroupId', 'networkRoleId', 'dnsRoleId')) {
            $names.names0.value[$property] | Should -Match '^/subscriptions/11111111-1111-1111-1111-111111111111/'
            $names.names6.value[$property] | Should -Match '^/subscriptions/22222222-2222-2222-2222-222222222222/'
            $names.names0.value[$property] | Should -Not -Be $names.names6.value[$property]
        }
    }
}

Describe 'Automatic fixture compatibility' {
    BeforeAll {
        $fixture = Get-AksFixture -Name 'automatic'
        $parameters = $fixture.TestModule.properties.parameters
    }

    It 'Leaves system node pools under AKS Automatic management' {
        $parameters.ContainsKey('primaryAgentPoolProfiles') | Should -BeTrue
        @($parameters.primaryAgentPoolProfiles.value).Count | Should -Be 0
        $parameters.ContainsKey('agentPools') | Should -BeFalse
    }

    It 'Keeps the Automatic SKU and automatic node provisioning' {
        $parameters.skuName.value | Should -Be 'Automatic'
        $parameters.nodeProvisioningProfile.value.mode | Should -Be 'Auto'
        $parameters.nodeResourceGroupProfile.value.restrictionLevel | Should -Be 'ReadOnly'
    }

    It 'Keeps managed identity and Entra access controls' {
        $parameters.managedIdentities.value.systemAssigned | Should -BeTrue
        $parameters.aadProfile.value.enableAzureRBAC | Should -BeTrue
        $parameters.aadProfile.value.managed | Should -BeTrue
        $parameters.disableLocalAccounts.value | Should -BeTrue
    }

    It 'Keeps both workload autoscalers' {
        $parameters.workloadAutoScalerProfile.value.keda.enabled | Should -BeTrue
        $parameters.workloadAutoScalerProfile.value.verticalPodAutoscaler.enabled | Should -BeTrue
    }

    It 'Lets CI choose the resource location' {
        $fixture.Template.parameters.resourceLocation.defaultValue | Should -Be '[deployment().location]'
        $parameters.ContainsKey('location') | Should -BeFalse
        $resourceGroups = @($fixture.Resources | Where-Object type -EQ 'Microsoft.Resources/resourceGroups')
        $resourceGroups.Count | Should -Be 1
        $resourceGroups[0].location | Should -Be "[parameters('resourceLocation')]"
    }

    It 'Keeps sequential initial and idempotency deployments' {
        $fixture.TestModule.copy.count | Should -Be "[length(createArray('init', 'idem'))]"
        $fixture.TestModule.copy.mode | Should -Be 'serial'
        $fixture.TestModule.copy.batchSize | Should -Be 1
    }
}
