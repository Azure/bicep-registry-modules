[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'Key Vault mocks use synthetic test values, not credentials.')]
param(
    [Parameter()]
    [string] $repoRootPath = (Get-Item -Path $PSScriptRoot).Parent.Parent.Parent.FullName
)

Describe 'Test subscription workflow integration' {

    BeforeAll {
        . (Join-Path $repoRootPath 'utilities' 'pipelines' 'sharedScripts' 'Get-TestSubscriptionList.ps1')
        . (Join-Path $repoRootPath 'utilities' 'pipelines' 'sharedScripts' 'Get-CIParameterMap.ps1')

        $cleanupPath = Join-Path $repoRootPath '.github' 'workflows' 'platform.deployment.history.cleanup.yml'
        $cleanupWorkflow = ConvertFrom-Yaml -Yaml (Get-Content -Path $cleanupPath -Raw)
        $hciPreparationWorkflow = ConvertFrom-Yaml -Yaml (Get-Content -LiteralPath (Join-Path $repoRootPath '.github' 'workflows' 'platform.hci.prepare.yml') -Raw)
        $subscriptions = @(
            @{ id = '11111111-1111-1111-1111-111111111111'; name = 'test-one' }
            @{ id = '22222222-2222-2222-2222-222222222222'; name = 'test-two' }
            @{ id = '33333333-3333-3333-3333-333333333333'; name = 'test-three' }
        )
        $subscriptionJson = ConvertTo-Json -InputObject $subscriptions -Compress
        $environmentNames = @(
            'GITHUB_WORKSPACE', 'GITHUB_OUTPUT', 'TEST_SUBSCRIPTION_IDS', 'VALIDATE_SUBSCRIPTION_ID',
            'TEST_SUBSCRIPTIONS', 'AVM_TEST_TENANT',
            'VALIDATE_CLIENT_ID', 'VALIDATE_TENANT_ID', 'MANAGEMENT_GROUP_ID', 'CI_KEY_VAULT_NAME'
        )

        $poolExpression = '${{ vars.VALIDATE_SUBSCRIPTION_IDS || vars.TEST_SUBSCRIPTION_IDS || secrets.VALIDATE_SUBSCRIPTION_IDS || secrets.TEST_SUBSCRIPTION_IDS }}'
        $managementGroupExpression = '${{ vars.VALIDATE_MANAGEMENT_GROUP_ID || vars.ARM_MGMTGROUP_ID || secrets.VALIDATE_MANAGEMENT_GROUP_ID || secrets.ARM_MGMTGROUP_ID }}'

        function Get-AzKeyVaultSecret {
            [CmdletBinding()]
            param([string] $VaultName, [string] $Name)
            throw 'Unexpected Key Vault access.'
        }

        function Get-StepOutput {
            $outputs = @{}
            foreach ($line in (Get-Content -Path $env:GITHUB_OUTPUT)) {
                if (-not [string]::IsNullOrWhiteSpace($line)) {
                    $name, $value = $line.Split('=', 2)
                    $outputs[$name] = $value
                }
            }
            return $outputs
        }
    }

    BeforeEach {
        $savedExitCode = $global:LASTEXITCODE
        $savedEnvironment = @{}
        foreach ($environmentName in $environmentNames) {
            $savedEnvironment[$environmentName] = [Environment]::GetEnvironmentVariable($environmentName)
            [Environment]::SetEnvironmentVariable($environmentName, $null)
        }
        $env:GITHUB_WORKSPACE = $repoRootPath
        $env:GITHUB_OUTPUT = Join-Path $TestDrive ("output-{0}.txt" -f [guid]::NewGuid())
        $null = New-Item -Path $env:GITHUB_OUTPUT -ItemType File
        $env:TEST_SUBSCRIPTION_IDS = $subscriptionJson
        $env:VALIDATE_SUBSCRIPTION_ID = '44444444-4444-4444-4444-444444444444'
        $env:VALIDATE_CLIENT_ID = 'test-client'
        $env:VALIDATE_TENANT_ID = 'test-tenant'
        $env:MANAGEMENT_GROUP_ID = 'test-management-group'
        Mock Get-AzKeyVaultSecret { throw 'Unexpected Key Vault access.' }
        Mock Invoke-WebRequest { throw 'Unexpected network request.' }
        Mock Invoke-RestMethod { throw 'Unexpected network request.' }
    }

    AfterEach {
        $global:LASTEXITCODE = $savedExitCode
        foreach ($environmentName in $environmentNames) {
            [Environment]::SetEnvironmentVariable($environmentName, $savedEnvironment[$environmentName])
        }
    }

    It 'Keeps lifecycle and history settings on the agreed precedence' {
        $poolBindings = 0
        $groupBindings = 0
        foreach ($file in @(
                'platform.hci.prepare.yml', 'platform.deployment.history.cleanup.yml'
            )) {
            $source = Get-Content -LiteralPath (Join-Path $repoRootPath '.github' 'workflows' $file) -Raw
            foreach ($binding in [regex]::Matches($source, '\$\{\{ vars\.VALIDATE_SUBSCRIPTION_IDS \|\|[^}]+\}\}')) {
                $binding.Value | Should -Be $poolExpression
                $poolBindings++
            }
            foreach ($binding in [regex]::Matches($source, '\$\{\{ vars\.VALIDATE_MANAGEMENT_GROUP_ID \|\|[^}]+\}\}')) {
                $binding.Value | Should -Be $managementGroupExpression
                $groupBindings++
            }
        }
        $poolBindings | Should -BeGreaterThan 0
        $groupBindings | Should -BeGreaterThan 0
    }

    It 'Keeps GitHub secret over variable over vault precedence' {
        $env:CI_KEY_VAULT_NAME = 'contributor-vault'
        Mock Get-AzKeyVaultSecret {
            if (-not $Name) {
                return @(@{ Name = 'CI-adminSecret' }, @{ Name = 'CI-region' }, @{ Name = 'CI-vaultOnly' })
            }
            return @{ SecretValue = ConvertTo-SecureString -String 'vault-value' -AsPlainText -Force }
        }
        $parameters = Get-CIParameterMap -TemplateParameters @{
            adminSecret = @{ type = 'secureString' }
            region      = @{ type = 'string' }
            vaultOnly   = @{ type = 'secureString' }
        } -GitHubVariables '{"CI_ADMIN_SECRET":"variable-value","CI_REGION":"eastus"}' `
            -GitHubSecrets '{"CI_ADMINSECRET":"secret-value"}' -KeyVaultName $env:CI_KEY_VAULT_NAME

        ConvertFrom-SecureString -SecureString $parameters.adminSecret -AsPlainText | Should -Be 'secret-value'
        $parameters.region | Should -Be 'eastus'
        ConvertFrom-SecureString -SecureString $parameters.vaultOnly -AsPlainText | Should -Be 'vault-value'
        Should -Invoke Get-AzKeyVaultSecret -Times 1 -Exactly -ParameterFilter { $VaultName -eq 'contributor-vault' -and -not $Name }
        Should -Invoke Get-AzKeyVaultSecret -Times 1 -Exactly -ParameterFilter { $VaultName -eq 'contributor-vault' -and $Name -eq 'CI-vaultOnly' }
        Should -Invoke Get-AzKeyVaultSecret -Times 0 -Exactly -ParameterFilter { $Name -eq 'CI-adminSecret' -or $Name -eq 'CI-region' }
    }

    It 'Selects the only Azure Local subscription and preserves its original index and key' {
        $pool = @(
            @{ id = $subscriptions[0].id; name = 'general' }
            @{ id = $subscriptions[1].id; name = 'reserved'; tag = 'Azure Local' }
            @{ id = $subscriptions[2].id; name = 'general-two' }
        )
        $env:TEST_SUBSCRIPTION_IDS = ConvertTo-Json -InputObject $pool -Compress
        $select = $hciPreparationWorkflow.jobs.job_select_subscription.steps | Where-Object id -EQ select
        . ([scriptblock]::Create($select.run))

        $outputs = Get-StepOutput
        $testCase = $outputs.testCase | ConvertFrom-Json
        $expected = @(Get-TestSubscriptionList -TestSubscriptionIds $env:TEST_SUBSCRIPTION_IDS)[1]
        $testCase.subscriptionIndex | Should -Be 1
        $testCase.subscriptionKey | Should -BeExactly $expected.key
        $testCase.environmentConcurrencyGroup | Should -BeExactly "avm-hci-$($expected.key)"
        $outputs.environmentConcurrencyGroup | Should -BeExactly $testCase.environmentConcurrencyGroup
    }

    It 'Rejects a pool with <count> Azure Local subscriptions before emitting lock or identity outputs' -ForEach @(
        @{ count = 0 }
        @{ count = 2 }
    ) {
        $pool = @(
            for ($index = 0; $index -lt $subscriptions.Count; $index++) {
                @{ id = $subscriptions[$index].id; name = $subscriptions[$index].name; tag = ($index -lt $count ? 'Azure Local' : 'General') }
            }
        )
        $env:TEST_SUBSCRIPTION_IDS = ConvertTo-Json -InputObject $pool -Compress
        $select = $hciPreparationWorkflow.jobs.job_select_subscription.steps | Where-Object id -EQ select

        { . ([scriptblock]::Create($select.run)) } | Should -Throw "*require exactly one subscription tagged*found $count*"
        (Get-StepOutput).Count | Should -Be 0
    }

    It 'Uses the configured pool for both history cleanup logins' {
        foreach ($jobName in @('job_cleanup_subscription_deployments', 'job_cleanup_managementGroup_deployments')) {
            Clear-Content -Path $env:GITHUB_OUTPUT
            $job = $cleanupWorkflow.jobs[$jobName]
            $poolStep = $job.steps | Where-Object { $_.id -eq 'get-test-subscriptions' }
            $login = $job.steps | Where-Object { $_.name -eq 'Azure Login' }

            . ([scriptblock]::Create($poolStep.run))

            $poolStep.env.TEST_SUBSCRIPTION_IDS | Should -Be $poolExpression
            $login.with.'subscription-id' | Should -Be '${{ steps.get-test-subscriptions.outputs.subscriptionId }}'
            (Get-StepOutput).subscriptionId | Should -Be $subscriptions[0].id
        }
    }

    It 'Visits every configured subscription during history cleanup' {
        $job = $cleanupWorkflow.jobs.job_cleanup_subscription_deployments
        $poolStep = $job.steps | Where-Object { $_.id -eq 'get-test-subscriptions' }
        $removalStep = $job.steps | Where-Object { $_.name -eq 'Remove deployments' }
        . ([scriptblock]::Create($poolStep.run))
        $env:TEST_SUBSCRIPTIONS = (Get-StepOutput).subscriptions

        $removalStep.env.TEST_SUBSCRIPTIONS | Should -Be '${{ steps.get-test-subscriptions.outputs.subscriptions }}'
        $ast = [System.Management.Automation.Language.Parser]::ParseInput($removalStep.with.inlineScript, [ref] $null, [ref] $null)
        $loop = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.ForEachStatementAst] }, $true)
        $script = $loop.Extent.Text.Replace('${{ (fromJson(needs.job_initialize_pipeline.outputs.workflowInput)).maxDeploymentRetentionInDays }}', '14')

        function Clear-SubscriptionDeploymentHistory {
            param([string] $SubscriptionId, [int] $maxDeploymentRetentionInDays)
            [pscustomobject]@{ id = $SubscriptionId; retention = $maxDeploymentRetentionInDays }
        }

        $visited = @(. ([scriptblock]::Create($script)))

        $visited.id | Should -Be $subscriptions.id
        $visited.retention | Should -Be @(14, 14, 14)
    }
}
