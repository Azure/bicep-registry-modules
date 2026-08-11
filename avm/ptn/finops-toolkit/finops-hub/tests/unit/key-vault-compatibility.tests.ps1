param (
    [string] $RepoRootPath = (Resolve-Path (Join-Path $PSScriptRoot '..' '..' '..' '..' '..' '..')).Path
)

Describe 'FinOps Key Vault module compatibility' {
    BeforeAll {
        function Get-TemplateResources($Template) {
            if ($Template.resources -is [System.Collections.IDictionary]) {
                $Template.resources.Values
            } else {
                $Template.resources
            }
        }

        $modulePath = Join-Path $PSScriptRoot '..' '..' 'main.bicep'
        $compiledPath = Join-Path $TestDrive 'finops-hub.json'
        $diagnostics = bicep build $modulePath --no-restore --outfile $compiledPath 2>&1
        if ($LASTEXITCODE -ne 0) { throw ($diagnostics | Out-String) }
        $template = Get-Content -LiteralPath $compiledPath -Raw | ConvertFrom-Json -AsHashtable -Depth 100
        $hub = (Get-TemplateResources $template | Where-Object { $_.properties.parameters.hubName }).properties.template
        $remote = Get-TemplateResources $hub | Where-Object name -EQ 'Microsoft.FinOpsHubs.RemoteHub'
        $remoteResources = Get-TemplateResources $remote.properties.template
        $registration = $remoteResources | Where-Object name -EQ 'Microsoft.FinOpsHubs.RemoteHub_Register'
        $vault = Get-TemplateResources $registration.properties.template | Where-Object type -EQ 'Microsoft.KeyVault/vaults'
        $secretCall = $remoteResources | Where-Object name -EQ 'keyVault_secret'
        $secretTemplate = $secretCall.properties.template
    }

    It 'Passes the remote storage key through secure parameters to the vault secret' {
        $template.parameters.remoteHubStorageKey.type | Should -Be 'securestring'
        $hub.parameters.remoteHubStorageKey.type | Should -Be 'securestring'
        $remote.properties.template.parameters.remoteStorageKey.type | Should -Be 'securestring'
        $remote.properties.parameters.remoteStorageKey.value | Should -BeExactly "[parameters('remoteHubStorageKey')]"
        $secretCall.properties.parameters.secretValue.value | Should -BeExactly "[parameters('remoteStorageKey')]"
        $secretTemplate.parameters.secretValue.type | Should -Be 'securestring'
        $secretTemplate.parameters.secretValue.Contains('defaultValue') | Should -BeFalse
    }

    It 'Preserves access-policy authorization and vault protection with the 2026 API' {
        $vault.apiVersion | Should -BeExactly '2026-02-01'
        $vault.properties.enableRbacAuthorization | Should -BeFalse
        $vault.properties.accessPolicies | Should -HaveCount 1
        $vault.properties.accessPolicies[0].permissions.secrets | Should -Be @('get')
        $vault.properties.enableSoftDelete | Should -BeTrue
        $vault.properties.softDeleteRetentionInDays | Should -Be 90
        $vault.properties.enablePurgeProtection | Should -Match '\.keyVaultEnablePurgeProtection\b'
        $vault.properties.sku.name | Should -Match "'china'\), 'standard'"

        $secret = Get-TemplateResources $secretTemplate | Where-Object type -EQ 'Microsoft.KeyVault/vaults/secrets'
        $secret.apiVersion | Should -BeExactly '2026-02-01'
        $secret.properties.value | Should -BeExactly "[parameters('secretValue')]"
    }

    It 'Expands a remote secret with its validity attributes and requires a key' {
        . (Join-Path $RepoRootPath 'utilities' 'tests' 'helper' 'Initialize-PSRuleTest.ps1')
        Initialize-PSRuleTest -RepoRootPath $RepoRootPath

        $secretPath = Join-Path $TestDrive 'remote-secret.json'
        $parameterPath = Join-Path $TestDrive 'remote-secret.parameters.json'
        $secretTemplate | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $secretPath
        $parameters = @{
            '$schema' = 'https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#'
            contentVersion = '1.0.0.0'
            parameters = @{
                vaultName = @{ value = 'finops-expansion-test' }
                secretName = @{ value = 'remote-storage-key' }
                secretValue = @{ value = 'synthetic-test-value' }
                secretExpirationInSeconds = $secretCall.properties.parameters.secretExpirationInSeconds
                secretNotBeforeInSeconds = $secretCall.properties.parameters.secretNotBeforeInSeconds
            }
        }
        $parameters | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $parameterPath

        $expanded = @(Export-AzRuleTemplateData -TemplateFile $secretPath -ParameterFile $parameterPath -PassThru -ErrorAction Stop)
        $secrets = @($expanded | Where-Object type -EQ 'Microsoft.KeyVault/vaults/secrets')
        $secrets | Should -HaveCount 1
        $secrets[0].name | Should -BeExactly 'finops-expansion-test/remote-storage-key'
        $secrets[0].properties.attributes.exp | Should -Be 1702648632
        $secrets[0].properties.attributes.nbf | Should -Be 10000

        $parameters.parameters.Remove('secretValue')
        $parameters | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $parameterPath
        { Export-AzRuleTemplateData -TemplateFile $secretPath -ParameterFile $parameterPath -PassThru -ErrorAction Stop } |
            Should -Throw "*parameter named 'secretValue' was not set*"
    }

    It 'Keeps hubName required and retains existing public outputs' {
        $template.parameters.hubName.Contains('defaultValue') | Should -BeFalse
        $template.parameters.hubName.nullable | Should -Not -BeTrue
        $template.parameters.hubName.metadata.description | Should -BeExactly 'Required. Name of the hub. Used to ensure unique resource names.'
        foreach ($name in @('dataFactoryName', 'location', 'name', 'resourceGroupName', 'storageAccountId', 'storageAccountName', 'storageUrlForPowerBi')) {
            $template.outputs.Keys | Should -Contain $name
        }
    }
}
