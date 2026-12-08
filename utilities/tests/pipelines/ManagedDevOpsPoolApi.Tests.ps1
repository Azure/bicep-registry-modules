param(
    [Parameter()]
    [string] $repoRootPath = (Get-Item -Path $PSScriptRoot).Parent.Parent.Parent.FullName
)

Describe 'Managed DevOps Pool API properties' {
    BeforeAll {
        $modulePath = Join-Path $repoRootPath 'avm' 'res' 'dev-ops-infrastructure' 'pool' 'main.bicep'
        $compiledPath = Join-Path $TestDrive 'pool.json'
        $diagnostics = bicep build $modulePath --outfile $compiledPath 2>&1
        if ($LASTEXITCODE -ne 0) { throw ($diagnostics | Out-String) }
        $template = Get-Content -LiteralPath $compiledPath -Raw | ConvertFrom-Json -AsHashtable
        $pool = $template.resources.managedDevOpsPool
        $relativeModulePath = [System.IO.Path]::GetRelativePath($TestDrive, $modulePath).Replace('\', '/')

        $commonParameters = @"
using '$relativeModulePath'
param name = 'example-pool'
param fabricProfileSkuName = 'Standard_D2_v2'
param concurrency = 1
param devCenterProjectResourceId = '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example/providers/Microsoft.DevCenter/projects/example'
param agentProfile = { kind: 'Stateless' }
"@
        $scenarios = @{
            defaults = @'
param images = [{ wellKnownImageName: 'ubuntu-24.04/latest' }]
param organizationProfile = {
  kind: 'AzureDevOps'
  organizations: [{ url: 'https://dev.azure.com/example' }]
}
'@
            configured = @'
param images = [
  {
    wellKnownImageName: 'ubuntu-24.04/latest'
    provisioningScriptEntryPoint: 'custom-scripts'
    provisioningScriptManagedIdentityClientId: '00000000-0000-0000-0000-000000000001'
    provisioningScriptShouldRestart: true
    provisioningScriptStorageAccountResourceId: '/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/example/providers/Microsoft.Storage/storageAccounts/example'
  }
  { wellKnownImageName: 'windows-2022/latest' }
]
param organizationProfile = {
  kind: 'AzureDevOps'
  description: 'Example description'
  updateDescription: true
  organizations: [{ url: 'https://dev.azure.com/example' }]
}
param fabricProfileSkuLinuxNvmePath = '/mnt/example'
param fabricProfileSkuWindowsNvmeDrive = 'N'
param fabricProfileSkuVmSizes = [{ name: 'Standard_D2_v2' }, { name: 'Standard_D4_v2' }]
'@
        }
        $parameters = @{}
        foreach ($scenario in $scenarios.Keys) {
            $parameterPath = Join-Path $TestDrive "$scenario.bicepparam"
            $parameterOutput = Join-Path $TestDrive "$scenario.parameters.json"
            "$commonParameters`n$($scenarios[$scenario])" | Set-Content -LiteralPath $parameterPath
            $diagnostics = bicep build-params $parameterPath --outfile $parameterOutput 2>&1
            if ($LASTEXITCODE -ne 0) { throw ($diagnostics | Out-String) }
            $parameters[$scenario] = (Get-Content -LiteralPath $parameterOutput -Raw | ConvertFrom-Json -AsHashtable).parameters
        }
    }

    It 'Uses the requested API and passes images and organization profiles through' {
        $pool.type | Should -Be 'Microsoft.DevOpsInfrastructure/pools'
        $pool.apiVersion | Should -Be '2026-06-02'
        $pool.properties.fabricProfile.images | Should -Be "[parameters('images')]"
        $pool.properties.organizationProfile | Should -Be "[parameters('organizationProfile')]"
        $template.parameters.organizationProfile.metadata.'__bicep_resource_derived_type!'.source | Should -Match '^Microsoft\.DevOpsInfrastructure/pools@2026-06-02#'
    }

    It 'Preserves per-image provisioning settings and their optional types' {
        $image = $parameters.configured.images.value[0]
        foreach ($property in @('provisioningScriptEntryPoint', 'provisioningScriptManagedIdentityClientId', 'provisioningScriptShouldRestart', 'provisioningScriptStorageAccountResourceId')) {
            $image.ContainsKey($property) | Should -BeTrue
            $template.definitions.imageType.properties[$property].nullable | Should -BeTrue
            $parameters.configured.images.value[1].ContainsKey($property) | Should -BeFalse
            $parameters.defaults.images.value[0].ContainsKey($property) | Should -BeFalse
        }
        $image.provisioningScriptShouldRestart | Should -BeTrue
        $template.definitions.imageType.properties.provisioningScriptShouldRestart.type | Should -Be 'bool'
    }

    It 'Accepts the new organization description settings' {
        $parameters.configured.organizationProfile.value.description | Should -Be 'Example description'
        $parameters.configured.organizationProfile.value.updateDescription | Should -BeTrue
        $parameters.defaults.organizationProfile.value.ContainsKey('description') | Should -BeFalse
        $parameters.defaults.organizationProfile.value.ContainsKey('updateDescription') | Should -BeFalse
    }

    It 'Passes optional SKU settings to the resource without requiring them in existing deployments' {
        foreach ($property in @('linuxNvmePath', 'vmSizes', 'windowsNvmeDrive')) {
            $parameter = "fabricProfileSku$($property.Substring(0, 1).ToUpperInvariant())$($property.Substring(1))"
            $pool.properties.fabricProfile.sku[$property] | Should -Be "[parameters('$parameter')]"
            $template.parameters[$parameter].nullable | Should -BeTrue
            $parameters.defaults.ContainsKey($parameter) | Should -BeFalse
        }
        $parameters.configured.fabricProfileSkuLinuxNvmePath.value | Should -Be '/mnt/example'
        $parameters.configured.fabricProfileSkuWindowsNvmeDrive.value | Should -Be 'N'
        $parameters.configured.fabricProfileSkuVmSizes.value.Count | Should -Be 2
        $parameters.configured.fabricProfileSkuVmSizes.value[1].name | Should -Be 'Standard_D4_v2'
    }
}
