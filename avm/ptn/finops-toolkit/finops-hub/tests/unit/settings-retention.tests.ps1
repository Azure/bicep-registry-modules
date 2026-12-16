Describe 'FinOps Toolkit v15 settings retention' {
    BeforeAll {
        $settingsScript = Join-Path $PSScriptRoot '..' '..' 'modules' 'Microsoft.FinOpsHubs' 'Core' 'Copy-FileToAzureBlob.ps1'

        function New-AzStorageContext { }
        function Get-AzStorageBlobContent { }
        function Set-AzStorageBlobContent { }

        function Invoke-SettingsUpload {
            . $settingsScript | Out-Null
            $DeploymentScriptOutputs
        }
    }

    BeforeEach {
        $settingsEnvironment = @{
            storageAccountName = 'finopsteststorage'
            containerName = 'config'
            ftkVersion = '15.0'
            scopes = ''
            msexportRetentionInDays = $null
            ingestionRetentionInMonths = $null
            rawRetentionInDays = $null
            finalRetentionInMonths = $null
        }
        $originalEnvironment = @{}
        foreach ($name in $settingsEnvironment.Keys) {
            $originalEnvironment[$name] = [Environment]::GetEnvironmentVariable($name)
            [Environment]::SetEnvironmentVariable($name, $settingsEnvironment[$name])
        }

        Push-Location $TestDrive
        Mock New-AzStorageContext { 'test-context' }
        Mock Set-AzStorageBlobContent { }
    }

    AfterEach {
        Pop-Location
        foreach ($name in $originalEnvironment.Keys) {
            [Environment]::SetEnvironmentVariable($name, $originalEnvironment[$name])
        }
    }

    It 'applies new-hub defaults when all retention settings are omitted' {
        Mock Get-AzStorageBlobContent { }

        $outputs = Invoke-SettingsUpload
        $settings = Get-Content -LiteralPath 'settings.json' -Raw | ConvertFrom-Json

        $settings.version | Should -Be '15.0'
        $settings.retention.msexports.days | Should -Be 0
        $settings.retention.ingestion.months | Should -Be 13
        $settings.retention.final.months | Should -Be 13
        $outputs.rawRetentionInDays | Should -Be 0
    }

    It 'keeps omitted retention values on redeploy and applies an explicit zero' {
        Mock Get-AzStorageBlobContent {
            '{"version":"14.0","scopes":[],"retention":{"msexports":{"days":30},"ingestion":{"months":7},"raw":{"days":3},"final":{"months":19}}}' |
                Set-Content -LiteralPath 'settings.json'
            $true
        }
        $env:msexportRetentionInDays = '0'

        $outputs = Invoke-SettingsUpload
        $settings = Get-Content -LiteralPath 'settings.json' -Raw | ConvertFrom-Json

        $settings.retention.msexports.days | Should -Be 0
        $settings.retention.ingestion.months | Should -Be 7
        $settings.retention.final.months | Should -Be 19
        $outputs.rawRetentionInDays | Should -Be 3
    }
}
