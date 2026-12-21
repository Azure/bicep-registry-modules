param ([string] $RepoRootPath = (Get-Item -LiteralPath $PSScriptRoot).Parent.Parent.Parent.FullName)

Describe 'Authoritative final deployment cleanup' {
    BeforeAll {
        . (Join-Path $RepoRootPath 'utilities' 'pipelines' 'e2eValidation' 'resourceRemoval' 'helper' 'Remove-Deployment.ps1')
        . (Join-Path $RepoRootPath 'utilities' 'pipelines' 'e2eValidation' 'resourceRemoval' 'helper' 'Get-DeploymentTargetResourceList.ps1')
        function Get-AzContext {}
        function Get-AzDeployment { param ($Name, $DefaultProfile) }
        function Invoke-AzRestMethod { param ($Method, $Path) }
    }

    BeforeEach {
        $subscriptionId = '11111111-1111-1111-1111-111111111111'
        $script:contextSubscriptionId = $subscriptionId
        $deploymentId = "/subscriptions/$subscriptionId/providers/Microsoft.Resources/deployments/neutral-fixture"
        $templatePath = Join-Path $TestDrive 'main.test.json'
        '{"$schema":"https://schema.management.azure.com/schemas/2018-05-01/subscriptionDeploymentTemplate.json#","resources":[]}' |
            Set-Content -LiteralPath $templatePath
        $script:rootState = 'Succeeded'
        $script:recordRemoved = $false
        Mock Get-AzContext { @{ Subscription = @{ Id = $script:contextSubscriptionId } } }
        Mock Get-AzDeployment { @{ DeploymentName = 'neutral-fixture'; ProvisioningState = $script:rootState } }
        Mock Invoke-AzRestMethod {
            if ($Method -eq 'GET' -and $Path -eq "$deploymentId/operations?api-version=2025-04-01") {
                return @{ StatusCode = 200; Content = '{"value":[]}' }
            }
            if ($Method -eq 'DELETE' -and $Path -eq "${deploymentId}?api-version=2021-04-01") {
                $script:recordRemoved = $true
                return @{ StatusCode = 202; Content = '' }
            }
            if ($Method -eq 'GET' -and $Path -eq "${deploymentId}?api-version=2021-04-01" -and $script:recordRemoved) {
                return @{ StatusCode = 404; Content = '{"error":{"code":"DeploymentNotFound"}}' }
            }
            throw "Unexpected offline cleanup request [$Method $Path]."
        }
    }

    It 'Confirms complete final teardown of a successful root through the real cleanup helpers' {
        $result = Remove-Deployment -TemplateFilePath $templatePath -DeploymentNames 'neutral-fixture' `
            -RequireCompleteRemoval -FinalCleanup

        $result.RemovedDeploymentNames | Should -Be @('neutral-fixture')
        $script:recordRemoved | Should -BeTrue
    }

    It 'Keeps successful roots ineligible for failed-attempt retry cleanup' {
        { Remove-Deployment -TemplateFilePath $templatePath -DeploymentNames 'neutral-fixture' `
                -RequireCompleteRemoval } |
            Should -Throw '*Succeeded*cleanup cannot authorize regional relocation*'
        $script:recordRemoved | Should -BeFalse
    }

    It 'Allows failed terminal roots in <kind> cleanup' -ForEach @(
        @{ kind = 'final'; final = $true }
        @{ kind = 'retry'; final = $false }
    ) {
        $script:rootState = 'Failed'
        $result = Remove-Deployment -TemplateFilePath $templatePath -DeploymentNames 'neutral-fixture' `
            -RequireCompleteRemoval -FinalCleanup:$final
        $result.RemovedDeploymentNames | Should -Be @('neutral-fixture')
        $script:recordRemoved | Should -BeTrue
    }

    It 'Rejects final teardown of a <state> root without deleting evidence' -ForEach @(
        @{ state = 'Running' }, @{ state = 'Accepted' }, @{ state = 'Deleting' }
        @{ state = 'Canceled' }, @{ state = 'Unknown' }, @{ state = '' }
    ) {
        $script:rootState = $state
        { Remove-Deployment -TemplateFilePath $templatePath -DeploymentNames 'neutral-fixture' `
                -RequireCompleteRemoval -FinalCleanup } | Should -Throw
        $script:recordRemoved | Should -BeFalse
    }

    It 'Requires complete removal when final confirmation is selected' {
        { Remove-Deployment -TemplateFilePath $templatePath -DeploymentNames 'neutral-fixture' -FinalCleanup } |
            Should -Throw '*requires complete discovery and removal*'
        Should -Invoke Invoke-AzRestMethod -Times 0 -Exactly
    }

    It 'Confirms an exact pending final deletion without rediscovering or deleting its resources again' {
        $script:recordRemoved = $true
        $result = Remove-Deployment -TemplateFilePath $templatePath -DeploymentNames 'neutral-fixture' `
            -PendingDeletionDeploymentIds $deploymentId -RequireCompleteRemoval -FinalCleanup

        $result.RemovedDeploymentNames | Should -Be @('neutral-fixture')
        Should -Invoke Get-AzDeployment -Times 0 -Exactly
        Should -Invoke Invoke-AzRestMethod -Times 0 -Exactly -ParameterFilter { $Method -eq 'DELETE' }
    }

    It 'Keeps pending final history deletion unconfirmed while its record remains visible' {
        Mock Start-Sleep {}
        Mock Invoke-AzRestMethod {
            @{ StatusCode = 200; Content = (@{ id = $deploymentId; properties = @{ provisioningState = 'Deleting' } } | ConvertTo-Json -Compress) }
        } -ParameterFilter { $Method -eq 'GET' -and $Path -eq "${deploymentId}?api-version=2021-04-01" }

        $failure = $null
        try {
            Remove-Deployment -TemplateFilePath $templatePath -DeploymentNames 'neutral-fixture' `
                -PendingDeletionDeploymentIds $deploymentId -RequireCompleteRemoval -FinalCleanup
        } catch {
            $failure = $_
        }
        $failure | Should -Not -BeNullOrEmpty
        $failure.Exception.Message | Should -Match 'still exists after cleanup'
        $failure.Exception.Data['PendingDeletionDeploymentIds'] | Should -Be @($deploymentId)
        Should -Invoke Invoke-AzRestMethod -Times 0 -Exactly -ParameterFilter { $Method -eq 'DELETE' }
    }

    It 'Rejects pending metadata for another subscription during complete final cleanup' {
        $otherId = $deploymentId.Replace($subscriptionId, '22222222-2222-2222-2222-222222222222')
        { Remove-Deployment -TemplateFilePath $templatePath -DeploymentNames 'neutral-fixture' `
                -PendingDeletionDeploymentIds $otherId -RequireCompleteRemoval -FinalCleanup } |
            Should -Throw '*original scope*'
        Should -Invoke Invoke-AzRestMethod -Times 0 -Exactly
    }

    It 'Keeps retry cleanup from accepting pending-deletion metadata' {
        { Remove-Deployment -TemplateFilePath $templatePath -DeploymentNames 'neutral-fixture' `
                -PendingDeletionDeploymentIds $deploymentId -RequireCompleteRemoval } |
            Should -Throw '*only valid for final cleanup*'
        Should -Invoke Invoke-AzRestMethod -Times 0 -Exactly
    }

    It 'Protects explicitly retained records during successful final teardown' {
        { Remove-Deployment -TemplateFilePath $templatePath -DeploymentNames 'neutral-fixture' `
                -ProtectedResourceIds $deploymentId -RequireCompleteRemoval -FinalCleanup } |
            Should -Throw '*protected persistent resource*'
        $script:recordRemoved | Should -BeFalse
    }
}

Describe 'Neutral module deployment data' {
    BeforeAll {
        . (Join-Path $RepoRootPath 'utilities' 'pipelines' 'sharedScripts' 'Get-ModuleDeploymentData.ps1')
        $parameters = @{
            name = @{ type = 'string' }
            retryCount = @{ type = 'int' }
            enabled = @{ type = 'bool' }
            settings = @{ type = 'object' }
            password = @{ type = 'secureString' }
        }
    }

    BeforeEach {
        $dataPath = Join-Path $TestDrive 'deployment-data.json'
        $protectedId = '/subscriptions/11111111-1111-1111-1111-111111111111/resourceGroups/shared-neutral-fixture'
    }

    It 'Adds nothing for ordinary callers without optional data' {
        $result = Get-ModuleDeploymentData
        $result.ParameterOverrides.Count | Should -Be 0
        $result.ProtectedResourceIds.Count | Should -Be 0
        $resolved = Resolve-ModuleDeploymentParameterOverride -ParameterOverrides @{} -TemplateParameters @{}
        $resolved.Count | Should -Be 0
    }

    It 'Resolves a non-HCI fixture through ordinary ARM types without logging its secret' {
        @{
            parameterOverrides = @{
                name = 'neutral-widget'
                retryCount = '3'
                enabled = 'true'
                settings = '{"mode":"existing"}'
                password = 'neutral-override-secret'
            }
            protectedResourceIds = @($protectedId)
        } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $dataPath

        $messages = @(. {
                $data = Get-ModuleDeploymentData -FilePath $dataPath
                $resolved = Resolve-ModuleDeploymentParameterOverride -ParameterOverrides $data.ParameterOverrides -TemplateParameters $parameters
                $resolved.name | Should -Be 'neutral-widget'
                $resolved.retryCount | Should -BeOfType ([long])
                $resolved.retryCount | Should -Be 3
                $resolved.enabled | Should -BeTrue
                $resolved.settings.mode | Should -Be 'existing'
                $resolved.password | Should -BeOfType ([securestring])
                ConvertFrom-SecureString $resolved.password -AsPlainText | Should -Be 'neutral-override-secret'
                $data.ProtectedResourceIds | Should -Be @($protectedId)
            } 4>&1)
        ($messages | Out-String) | Should -Not -Match 'neutral-override-secret'
    }

    It 'Rejects <kind> data' -ForEach @(
        @{ kind = 'malformed JSON'; json = '{"password":"do-not-print-this-secret"' }
        @{ kind = 'non-object'; json = '[]' }
        @{ kind = 'unknown fields'; json = '{"contextFile":"opaque-context.json"}' }
        @{ kind = 'duplicate fields'; json = '{"parameterOverrides":{},"parameterOverrides":{}}' }
        @{ kind = 'non-object parameters'; json = '{"parameterOverrides":[]}' }
        @{ kind = 'duplicate parameter names'; json = '{"parameterOverrides":{"name":"one","NAME":"two"}}' }
        @{ kind = 'non-string parameter values'; json = '{"parameterOverrides":{"retryCount":3}}' }
        @{ kind = 'non-array protection'; json = '{"protectedResourceIds":"not-an-array"}' }
        @{ kind = 'invalid resource identity'; json = '{"protectedResourceIds":["/subscriptions/not-a-guid/resourceGroups/shared"]}' }
        @{ kind = 'empty subscription identity'; json = '{"protectedResourceIds":["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/shared"]}' }
        @{ kind = 'relative resource identity'; json = '{"protectedResourceIds":["resourceGroups/shared"]}' }
        @{ kind = 'incomplete provider identity'; json = '{"protectedResourceIds":["/subscriptions/11111111-1111-1111-1111-111111111111/resourceGroups/shared/providers/Microsoft.Compute"]}' }
        @{ kind = 'missing provider prefix'; json = '{"protectedResourceIds":["/subscriptions/11111111-1111-1111-1111-111111111111/resourceGroups/shared/virtualMachines/host"]}' }
        @{ kind = 'ambiguous resource identity'; json = '{"protectedResourceIds":["/subscriptions/11111111-1111-1111-1111-111111111111/resourceGroups/../shared"]}' }
    ) {
        $json | Set-Content -LiteralPath $dataPath
        $failure = $null
        try { Get-ModuleDeploymentData -FilePath $dataPath } catch { $failure = $_ }
        $failure | Should -Not -BeNullOrEmpty
        $failure.Exception.Message | Should -Not -Match 'do-not-print-this-secret'
    }

    It 'Rejects an undeclared parameter rather than silently dropping an override' {
        { Resolve-ModuleDeploymentParameterOverride -ParameterOverrides @{ missing = 'value' } -TemplateParameters $parameters } |
            Should -Throw '*undeclared template parameter*'
    }

    It 'Rejects invalid parameter types using the existing conversion rules' {
        { Resolve-ModuleDeploymentParameterOverride -ParameterOverrides @{ retryCount = 'not-an-integer' } -TemplateParameters $parameters } |
            Should -Throw '*type*int*'
    }
}
