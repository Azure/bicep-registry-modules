param ([string] $RepoRootPath = (Get-Item -LiteralPath $PSScriptRoot).Parent.Parent.Parent.FullName)

Describe 'Isolated Pending catalog experiment' {
    BeforeAll {
        . (Join-Path $RepoRootPath 'utilities' 'pipelines' 'sharedScripts' 'HciTestEnvironment.ps1')
        . (Join-Path $RepoRootPath 'utilities' 'pipelines' 'sharedScripts' 'Invoke-HciPendingCatalogProbe.ps1')
        function New-AzResourceGroup { param ($Name, $Location, $Tag) }
        function Get-AzResource { param ($ResourceGroupName) }
        function Get-AzResourceGroupDeploymentWhatIfResult { param ($ResourceGroupName, $TemplateObject, $TemplateParameterObject) }
        function Invoke-AzRestMethod { param ($Method, $Path, $Payload) }
        function bicep { $global:LASTEXITCODE = 0; '{"resources":[]}' }
        function ssh-keygen {
            $global:LASTEXITCODE = 0
            $script:keyPath = $args[([array]::IndexOf($args, '-f') + 1)]
            Set-Content -LiteralPath $script:keyPath -Value 'offline-private-placeholder'
            Set-Content -LiteralPath "$script:keyPath.pub" -Value 'ssh-rsa AAAA offline-test'
        }
        $originalRepository = $env:GITHUB_REPOSITORY
        $originalRef = $env:GITHUB_REF
    }
    AfterAll {
        $env:GITHUB_REPOSITORY = $originalRepository
        $env:GITHUB_REF = $originalRef
    }
    BeforeEach {
        $env:GITHUB_REPOSITORY = 'Azure/bicep-registry-modules'
        $env:GITHUB_REF = 'refs/heads/users/chirag1603/hci-pending-catalog-probe'
        $generation = 'a' * 32
        $owner = 'b' * 64
        $context = @{
            RepoRootPath = $RepoRootPath
            SubscriptionId = '11111111-1111-1111-1111-111111111111'
            Owner = $owner
            Config = @{ location = 'australiaeast' }
        }
        $script:probeGroupId = "/subscriptions/$($context.SubscriptionId)/resourceGroups/rg-avm-ci-aks-pending-aaaaaaaaaaaa"
        $script:probeDeploymentId = "$script:probeGroupId/providers/Microsoft.Resources/deployments/pending-catalog-probe"
        $script:customLocation = '/subscriptions/11111111-1111-1111-1111-111111111111/resourceGroups/foundation/providers/Microsoft.ExtendedLocation/customLocations/test'
        $script:registry = @{ tags = @{
                'avm-generation' = $generation; 'avm-state' = 'Preparing'; 'avm-foundation-state' = 'Provisioned'
            } }
        $script:catalog = @{ properties = @{
                provisioningState = 'Pending'
                values = @(@{ version = '1.33'; isPreview = $false; patchVersions = @{
                            '1.33.5' = @{ readiness = @(@{ osType = 'Linux'; osSku = 'CBLMariner'; ready = $true }) }
                        } })
            } }
        $script:deploymentState = 'Succeeded'
        $script:instanceState = 'Succeeded'
        $script:groupExists = $false
        $script:instanceExists = $false
        $script:groupTags = @{ 'avm-owner' = $owner; 'avm-purpose' = 'pending-catalog-probe'; 'avm-generation' = $generation }
        $script:preview = @{ Error = $null; Changes = @(@{ FullyQualifiedResourceId = "$script:probeGroupId/providers/Microsoft.Kubernetes/connectedClusters/test"; ChangeType = 'Create' }) }
        $probeInput = @{ Context = $context; LeaseState = 'leased'; LeaseOwner = $owner; LeaseGeneration = $generation; MaxAttempts = 2; PollSeconds = 0 }
        Mock Get-HciEnvironmentRegistry { $script:registry }
        Mock Get-HciEnvironmentReadiness { @{ Foundation = @{ customLocationResourceId = $script:customLocation; logicalNetworkResourceId = '/offline-network' } } }
        Mock Register-HciLogMask {}
        Mock New-AzResourceGroup { $script:groupExists = $true }
        Mock Get-AzResource {}
        Mock Get-AzResourceGroupDeploymentWhatIfResult { $script:preview }
        Mock Invoke-AzRestMethod {
            if ($Method -ceq 'DELETE') {
                if ($Path -like '*/provisionedClusterInstances/default?*') { $script:instanceExists = $false }
                elseif ($Path -ceq "$script:probeGroupId`?api-version=2022-09-01") {
                    if ($script:instanceExists) { throw 'Instance must be deleted first.' }
                    $script:groupExists = $false
                } else { throw 'Unexpected cleanup target.' }
                return @{ StatusCode = 202 }
            }
            if ($Method -cne 'PUT' -or $Path -cne "$script:probeDeploymentId`?api-version=2022-09-01") {
                throw 'Unexpected write outside the isolated deployment.'
            }
            $script:instanceExists = $true
            @{ StatusCode = 201; Content = @{ id = $script:probeDeploymentId; properties = @{ correlationId = '22222222-2222-2222-2222-222222222222' } } | ConvertTo-Json }
        }
        Mock Get-HciArmResource {
            if ($ResourceId -eq $script:probeGroupId) {
                if ($script:groupExists) { return @{ id = $script:probeGroupId; location = 'australiaeast'; tags = $script:groupTags } }
                return $null
            }
            if ($ResourceId -eq $script:probeDeploymentId) {
                return @{ id = $script:probeDeploymentId; properties = @{ provisioningState = $script:deploymentState; correlationId = '22222222-2222-2222-2222-222222222222' } }
            }
            if ($ResourceId -like '*/kubernetesVersions/default') { return $script:catalog }
            if ($ResourceId -like '*/provisionedClusterInstances/default') {
                if (-not $script:instanceExists) { return $null }
                return @{ extendedLocation = @{ name = $script:customLocation }; properties = @{ provisioningState = $script:instanceState; kubernetesVersion = '1.33.5' } }
            }
            return @{ properties = @{ provisioningState = 'Succeeded'; connectivityStatus = 'Connected' } }
        }
        Mock Start-Sleep {}
        Mock Set-HciEnvironmentState { throw 'Probe must not change normal readiness.' }
    }

    It 'Deploys the pinned ready version once, verifies it and cleans up instance before group' {
        Set-StrictMode -Version 3.0
        $result = Invoke-HciPendingCatalogProbe @probeInput
        $result.ProbeDeploymentState | Should -Be 'Succeeded'
        $result.CatalogStateAtSubmission | Should -Be 'Pending'
        $result.CatalogStateAtCompletion | Should -Be 'Pending'
        $result.CleanupVerified | Should -BeTrue
        $script:groupExists | Should -BeFalse
        Should -Invoke Get-HciEnvironmentRegistry -Times 2 -Exactly -ParameterFilter { $RequireOwner }
        Should -Invoke Invoke-AzRestMethod -Times 1 -Exactly -ParameterFilter {
            $Method -ceq 'PUT' -and ($Payload | ConvertFrom-Json).properties.parameters.kubernetesVersion.value -ceq '1.33.5'
        }
        Should -Invoke Invoke-AzRestMethod -Times 2 -Exactly -ParameterFilter { $Method -ceq 'DELETE' }
        Should -Invoke Set-HciEnvironmentState -Times 0
        Test-Path -LiteralPath (Split-Path $script:keyPath) | Should -BeFalse
    }

    It 'Rejects an unapproved branch before Azure writes' {
        $env:GITHUB_REF = 'refs/heads/main'
        { Invoke-HciPendingCatalogProbe @probeInput } | Should -Throw '*approved validation branch*'
        Should -Invoke New-AzResourceGroup -Times 0
    }

    It 'Rejects lease <field> mismatch before deployment' -ForEach @(
        @{ field = 'LeaseState'; value = 'released' }
        @{ field = 'LeaseOwner'; value = ('c' * 64) }
        @{ field = 'LeaseGeneration'; value = ('d' * 32) }
    ) {
        $probeInput[$field] = $value
        { Invoke-HciPendingCatalogProbe @probeInput } | Should -Throw '*held lifecycle lease*'
        Should -Invoke New-AzResourceGroup -Times 0
    }

    It 'Rejects <case> before creating any resources' -ForEach @(
        @{ case = 'terminal catalog' }
        @{ case = 'preview version' }
        @{ case = 'missing pinned version' }
        @{ case = 'unready image' }
        @{ case = 'wrong OS' }
        @{ case = 'ambiguous image' }
    ) {
        $minor = $script:catalog.properties.values[0]
        switch ($case) {
            'terminal catalog' { $script:catalog.properties.provisioningState = 'Failed' }
            'preview version' { $minor.isPreview = $true }
            'missing pinned version' { $minor.patchVersions.Clear() }
            'unready image' { $minor.patchVersions['1.33.5'].readiness[0].ready = $false }
            'wrong OS' { $minor.patchVersions['1.33.5'].readiness[0].osSku = 'Ubuntu' }
            'ambiguous image' { $minor.patchVersions['1.33.5'].readiness += $minor.patchVersions['1.33.5'].readiness[0] }
        }
        { Invoke-HciPendingCatalogProbe @probeInput } | Should -Throw
        Should -Invoke New-AzResourceGroup -Times 0
    }

    It 'Refuses to resubmit into an existing group' {
        $script:groupExists = $true
        { Invoke-HciPendingCatalogProbe @probeInput } | Should -Throw '*already exists*'
        Should -Invoke Invoke-AzRestMethod -Times 0
    }

    It 'Rejects out-of-bound preview and cleans up only the empty probe group' {
        $script:preview.Changes[0].FullyQualifiedResourceId = "$script:customLocation/another-resource"
        { Invoke-HciPendingCatalogProbe @probeInput } | Should -Throw '*isolated probe group*'
        Should -Invoke Invoke-AzRestMethod -Times 0 -ParameterFilter { $Method -ceq 'PUT' }
        $script:groupExists | Should -BeFalse
    }

    It 'Cleans up a terminal deployment failure without reporting success' {
        $script:deploymentState = 'Failed'
        { Invoke-HciPendingCatalogProbe @probeInput } | Should -Throw '*entered *Failed*'
        $script:groupExists | Should -BeFalse
        Should -Invoke Invoke-AzRestMethod -Times 1 -ParameterFilter { $Method -ceq 'PUT' }
    }

    It 'Requires actual instance readiness after ARM success and still cleans up' {
        $script:instanceState = 'Failed'
        { Invoke-HciPendingCatalogProbe @probeInput } | Should -Throw '*not verified ready*'
        $script:groupExists | Should -BeFalse
    }

    It 'Retains an in-flight deployment on observation timeout' {
        $script:deploymentState = 'Running'
        { Invoke-HciPendingCatalogProbe @probeInput } | Should -Throw '*timed out*'
        $script:groupExists | Should -BeTrue
        Should -Invoke Invoke-AzRestMethod -Times 0 -ParameterFilter { $Method -ceq 'DELETE' }
        Test-Path -LiteralPath (Split-Path $script:keyPath) | Should -BeFalse
    }

    It 'Retains resources after an ambiguous submission failure' {
        Mock Invoke-AzRestMethod { throw 'Connection lost after request.' }
        { Invoke-HciPendingCatalogProbe @probeInput } | Should -Throw '*Connection lost*'
        $script:groupExists | Should -BeTrue
        Should -Invoke Invoke-AzRestMethod -Times 0 -ParameterFilter { $Method -ceq 'DELETE' }
    }

    It 'Allows cleanup-only for the exact terminal probe without another deployment' {
        $script:groupExists = $true
        $script:instanceExists = $true
        $result = Invoke-HciPendingCatalogProbe @probeInput -CleanupOnly
        $result.CleanupVerified | Should -BeTrue
        $script:groupExists | Should -BeFalse
        Should -Invoke Invoke-AzRestMethod -Times 0 -ParameterFilter { $Method -ceq 'PUT' }
    }

    It 'Refuses cleanup of an in-flight probe' {
        $script:groupExists = $true
        $script:deploymentState = 'Running'
        { Invoke-HciPendingCatalogProbe @probeInput -CleanupOnly } | Should -Throw '*terminal deployment*'
        Should -Invoke Invoke-AzRestMethod -Times 0
    }

    It 'Refuses cleanup if ownership changed' {
        $script:groupExists = $true
        $script:groupTags['avm-owner'] = 'another-owner'
        { Invoke-HciPendingCatalogProbe @probeInput -CleanupOnly } | Should -Throw '*ownership does not match*'
        Should -Invoke Invoke-AzRestMethod -Times 0
    }

    It 'Does not report cleanup success when deletion is not confirmed' {
        $script:groupExists = $true
        Mock Invoke-AzRestMethod { @{ StatusCode = 202 } }
        { Remove-HciPendingCatalogProbeGroup -Context $context -Generation $generation -MaxAttempts 2 -PollSeconds 0 } |
            Should -Throw '*deletion is not yet verified*'
    }

    It 'Keeps the workflow manual, branch-scoped and serialized without changing the generation or releasing the lease' {
        Import-Module powershell-yaml -ErrorAction Stop
        $workflow = Get-Content (Join-Path $RepoRootPath '.github' 'workflows' 'platform.hci.prepare.yml') -Raw | ConvertFrom-Yaml
        @($workflow.on.Keys) | Should -Be @('workflow_dispatch')
        $job = $workflow.jobs.job_pending_catalog_probe
        $job.if | Should -Match "github.repository == 'Azure/bicep-registry-modules'"
        $job.if | Should -Match "github.ref == 'refs/heads/users/chirag1603/hci-pending-catalog-probe'"
        $job.concurrency.group | Should -Be '${{ needs.job_select_subscription.outputs.environmentConcurrencyGroup }}'
        $job.concurrency.Contains('cancel-in-progress') | Should -BeFalse
        $job.environment | Should -Be 'avm-validation'
        ($job.steps | Where-Object id -EQ subscription).run | Should -Match "HCI_RESUME_RUN_ID -cne '48428489422'"
        $acquire = $job.steps | Where-Object name -EQ 'Acquire the shared environment lease'
        $acquire.with.refreshGeneration | Should -Match "HCI_STAGE != 'PendingCatalogProbe'"
        $acquire.with.refreshGeneration | Should -Match "HCI_STAGE != 'CleanupPendingCatalogProbe'"
        ($job.steps | Where-Object name -EQ 'Release the shared environment lease').if |
            Should -Be '${{ (env.HCI_STAGE == ''Ready'' || env.HCI_STAGE == ''Teardown'') && success() }}'
    }
}
