[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'Key Vault mocks use synthetic test values, not credentials.')]
param(
    [Parameter()]
    [string] $repoRootPath = (Get-Item -Path $PSScriptRoot).Parent.Parent.Parent.FullName
)

Describe 'Test subscription workflow integration' {

    BeforeAll {
        . (Join-Path $repoRootPath 'utilities' 'pipelines' 'sharedScripts' 'Get-TestSubscriptionList.ps1')
        . (Join-Path $repoRootPath 'utilities' 'pipelines' 'sharedScripts' 'Get-CIParameterMap.ps1')

        $actionPath = Join-Path $repoRootPath '.github' 'actions' 'templates' 'avm-validateModuleDeployment' 'action.yml'
        $action = ConvertFrom-Yaml -Yaml (Get-Content -Path $actionPath -Raw)
        $selectionStep = $action.runs.steps | Where-Object { $_.id -eq 'get-test-subscription' }
        $matrixActionPath = Join-Path $repoRootPath '.github' 'actions' 'templates' 'avm-getModuleDeploymentMatrix' 'action.yml'
        $matrixAction = ConvertFrom-Yaml -Yaml (Get-Content -Path $matrixActionPath -Raw)
        $matrixStep = $matrixAction.runs.steps | Where-Object { $_.id -eq 'deployment-matrix' }
        $cleanupPath = Join-Path $repoRootPath '.github' 'workflows' 'platform.deployment.history.cleanup.yml'
        $cleanupWorkflow = ConvertFrom-Yaml -Yaml (Get-Content -Path $cleanupPath -Raw)
        $hciPreparationWorkflow = ConvertFrom-Yaml -Yaml (Get-Content -LiteralPath (Join-Path $repoRootPath '.github' 'workflows' 'platform.hci.prepare.yml') -Raw)
        $psrulePath = Join-Path $repoRootPath '.github' 'actions' 'templates' 'avm-validateModulePSRule' 'action.yml'
        $psrule = ConvertFrom-Yaml -Yaml (Get-Content -Path $psrulePath -Raw)
        $ast = [System.Management.Automation.Language.Parser]::ParseInput($psrule.runs.steps[0].with.inlineScript, [ref] $null, [ref] $null)
        $psruleSelection = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.IfStatementAst] -and $node.Extent.Text.StartsWith('if (-not [string]::IsNullOrEmpty($env:TEST_SUBSCRIPTION_IDS)') }, $true).Extent.Text
        $subscriptions = @(
            @{ id = '11111111-1111-1111-1111-111111111111'; name = 'test-one' }
            @{ id = '22222222-2222-2222-2222-222222222222'; name = 'test-two' }
            @{ id = '33333333-3333-3333-3333-333333333333'; name = 'test-three' }
        )
        $subscriptionJson = ConvertTo-Json -InputObject $subscriptions -Compress
        $environmentNames = @(
            'GITHUB_WORKSPACE', 'GITHUB_OUTPUT', 'TEST_SUBSCRIPTION_IDS', 'VALIDATE_SUBSCRIPTION_ID',
            'SUBSCRIPTION_SELECTION_SEED', 'SUBSCRIPTION_JOB_INDEX', 'SELECTED_SUBSCRIPTION_ID',
            'PRESELECTED_SUBSCRIPTION_INDEX', 'PRESELECTED_SUBSCRIPTION_KEY',
            'MODULE_PATH', 'MODULE_TEST_FILE_PATHS', 'DISPLAY_SUBSCRIPTION_NAMES',
            'EXPECTED_SUBSCRIPTION_TAG',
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
        $env:SUBSCRIPTION_SELECTION_SEED = '12345'
        $env:SUBSCRIPTION_JOB_INDEX = '0'
        $env:VALIDATE_CLIENT_ID = 'test-client'
        $env:VALIDATE_TENANT_ID = 'test-tenant'
        $env:MANAGEMENT_GROUP_ID = 'test-management-group'
        $env:SELECTED_SUBSCRIPTION_ID = $subscriptions[0].id
        $env:MODULE_PATH = 'avm/res/example/module'
        $env:EXPECTED_SUBSCRIPTION_TAG = 'General'
        $env:MODULE_TEST_FILE_PATHS = '[{"path":"tests/e2e/defaults/main.test.bicep","name":"defaults","e2eIgnore":false},{"path":"tests/e2e/max/main.test.bicep","name":"max","e2eIgnore":false}]'
        Mock Get-AzKeyVaultSecret { throw 'Unexpected Key Vault access.' }
        Mock Invoke-WebRequest { throw 'Unexpected network request.' }
        Mock Invoke-RestMethod { throw 'Unexpected network request.' }
        Mock bicep {
            $global:LASTEXITCODE = 0
            '{"$schema":"https://schema.management.azure.com/schemas/2018-05-01/subscriptionDeploymentTemplate.json#","resources":[]}'
        }
    }

    AfterEach {
        $global:LASTEXITCODE = $savedExitCode
        foreach ($environmentName in $environmentNames) {
            [Environment]::SetEnvironmentVariable($environmentName, $savedEnvironment[$environmentName])
        }
    }

    It 'Rejects a preselected subscription retagged out of its required pool without login output' -ForEach @(
        @{ modulePath = 'avm/res/azure-stack-hci/cluster'; oldTag = 'Azure Local'; newTag = 'General' }
        @{ modulePath = 'avm/res/example/module'; oldTag = 'General'; newTag = 'Azure Local' }
    ) {
        $env:MODULE_PATH = $modulePath
        $pool = @(
            @{ id = $subscriptions[0].id; name = 'stable'; tag = $oldTag }
            @{ id = $subscriptions[1].id; name = 'changed'; tag = $newTag }
        )
        $record = @(Get-TestSubscriptionList -TestSubscriptionIds $subscriptionJson)[1]
        $env:PRESELECTED_SUBSCRIPTION_INDEX = [string] $record.index
        $env:PRESELECTED_SUBSCRIPTION_KEY = $record.key
        $env:TEST_SUBSCRIPTION_IDS = ConvertTo-Json -InputObject $pool -Compress

        { . ([scriptblock]::Create($selectionStep.run)) } | Should -Throw '*invalid for the required subscription pool*'
        (Get-StepOutput).Count | Should -Be 0
    }

    It 'Fails reserved deployment and PSRule selection when the pool is absent or has no matching tag' -ForEach @(
        @{ pool = '' }
        @{ pool = '[]' }
        @{ pool = '[{"id":"11111111-1111-1111-1111-111111111111","name":"general"}]' }
    ) {
        $env:MODULE_PATH = 'avm/res/azure-stack-hci/cluster'
        $env:TEST_SUBSCRIPTION_IDS = $pool
        $ConvertTokensInputs = @{ Tokens = @{ subscriptionId = 'static-token' } }

        { . ([scriptblock]::Create($matrixStep.run)) } | Should -Throw
        { . ([scriptblock]::Create($selectionStep.run)) } | Should -Throw
        { . ([scriptblock]::Create($psruleSelection)) } | Should -Throw
        (Get-StepOutput).Count | Should -Be 0
        $ConvertTokensInputs.Tokens.subscriptionId | Should -Be 'static-token'
        Should -Invoke bicep -Times 0 -Exactly
    }

    It 'Rejects reordered or replaced preselected records without login outputs or reselection' -ForEach @(
        @{ mutation = 'reordered' }
        @{ mutation = 'replaced' }
    ) {
        $record = @(Get-TestSubscriptionList -TestSubscriptionIds $subscriptionJson)[1]
        $env:PRESELECTED_SUBSCRIPTION_INDEX = [string] $record.index
        $env:PRESELECTED_SUBSCRIPTION_KEY = $record.key
        $changed = @($subscriptions[1], $subscriptions[0], $subscriptions[2])
        if ($mutation -eq 'replaced') {
            $changed = @($subscriptions[0], $subscriptions[2])
        }
        $env:TEST_SUBSCRIPTION_IDS = ConvertTo-Json -InputObject $changed -Compress

        $errorRecord = { . ([scriptblock]::Create($selectionStep.run)) } | Should -Throw '*no longer matches the preselected subscription identity*' -PassThru

        (Get-StepOutput).Count | Should -Be 0
        $errorRecord.Exception.Message | Should -Not -Match $record.id
    }

    It 'Rejects incomplete or invalid preselection rather than falling back to random assignment' -ForEach @(
        @{ index = ''; key = 'expected'; errorMessage = '*preselected subscription index is invalid*' }
        @{ index = '0'; key = ''; errorMessage = '*preselected subscription identity*' }
        @{ index = '-1'; key = 'expected'; errorMessage = '*preselected subscription index is invalid*' }
        @{ index = '3'; key = 'expected'; errorMessage = '*preselected subscription index is invalid*' }
        @{ index = 'invalid'; key = 'expected'; errorMessage = '*preselected subscription index is invalid*' }
    ) {
        $env:PRESELECTED_SUBSCRIPTION_INDEX = $index
        $env:PRESELECTED_SUBSCRIPTION_KEY = $key

        { . ([scriptblock]::Create($selectionStep.run)) } | Should -Throw $errorMessage
        (Get-StepOutput).Count | Should -Be 0
    }

    It 'Assigns consecutive matrix jobs round-robin over the same shuffled pool' {
        $shuffled = @(Get-TestSubscriptionList -TestSubscriptionIds $subscriptionJson -RandomSeed 12345)
        $selectedIds = @(
            foreach ($index in 0..7) {
                Clear-Content -Path $env:GITHUB_OUTPUT
                $env:SUBSCRIPTION_JOB_INDEX = [string] $index
                . ([scriptblock]::Create($selectionStep.run))
                (Get-StepOutput).subscriptionId
            }
        )
        $expectedIds = @(0..7 | ForEach-Object { $shuffled[$_ % $shuffled.Count].id })

        $selectedIds | Should -Be $expectedIds
        @($selectedIds[0..2] | Sort-Object -Unique).Count | Should -Be 3
        $counts = $selectedIds | Group-Object | Select-Object -ExpandProperty Count | Measure-Object -Minimum -Maximum
        ($counts.Maximum - $counts.Minimum) | Should -BeLessOrEqual 1
    }

    It 'Keeps singleton selection unchanged for every matrix index' {
        $env:TEST_SUBSCRIPTION_IDS = ConvertTo-Json -InputObject @($subscriptions[0]) -Compress
        foreach ($index in @(0, 1, 99)) {
            Clear-Content -Path $env:GITHUB_OUTPUT
            $env:SUBSCRIPTION_JOB_INDEX = [string] $index

            . ([scriptblock]::Create($selectionStep.run))

            (Get-StepOutput).subscriptionId | Should -Be $subscriptions[0].id
        }
    }

    It 'Uses the legacy singleton when the variable is not configured' {
        $env:TEST_SUBSCRIPTION_IDS = ''
        $env:SUBSCRIPTION_JOB_INDEX = '5'

        . ([scriptblock]::Create($selectionStep.run))

        (Get-StepOutput).subscriptionId | Should -Be $env:VALIDATE_SUBSCRIPTION_ID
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

    It 'Does not require an unrelated management group or persistent subscription for OIDC selection' {
        $env:MANAGEMENT_GROUP_ID = ''
        . ([scriptblock]::Create($selectionStep.run))

        (Get-StepOutput).subscriptionId | Should -BeIn $subscriptions.id
    }

    It 'Resolves a PSRule pool or singleton without requiring authentication or a management group' {
        $ConvertTokensInputs = @{ Tokens = @{ subscriptionId = 'static-token'; managementGroupId = '' } }
        $env:VALIDATE_CLIENT_ID = ''
        $env:VALIDATE_TENANT_ID = ''
        . ([scriptblock]::Create($psruleSelection))
        $ConvertTokensInputs.Tokens.subscriptionId | Should -Be $subscriptions[0].id

        $env:TEST_SUBSCRIPTION_IDS = ''
        . ([scriptblock]::Create($psruleSelection))
        $ConvertTokensInputs.Tokens.subscriptionId | Should -Be $env:VALIDATE_SUBSCRIPTION_ID

        $env:VALIDATE_SUBSCRIPTION_ID = ''
        $ConvertTokensInputs.Tokens.subscriptionId = 'static-token'
        . ([scriptblock]::Create($psruleSelection))
        $ConvertTokensInputs.Tokens.subscriptionId | Should -Be 'static-token'
    }

    It 'Rejects a supplied invalid pool [<pool>] without falling back for deployment or PSRule' -ForEach @(
        @{ pool = ' ' }
        @{ pool = '[invalid' }
        @{ pool = '[]' }
        @{ pool = '{}' }
        @{ pool = '[{"id":"invalid","name":"test"}]' }
        @{ pool = '[{"id":"11111111-1111-4111-8111-111111111111","name":"offline-fixture","tga":"Azure Local"}]' }
        @{ pool = '[{"id":"11111111-1111-4111-8111-111111111111","name":"offline-fixture","tag":"General","unexpected":true}]' }
    ) {
        $env:TEST_SUBSCRIPTION_IDS = $pool
        $ConvertTokensInputs = @{ Tokens = @{ subscriptionId = 'static-token' } }

        { . ([scriptblock]::Create($selectionStep.run)) } | Should -Throw
        { . ([scriptblock]::Create($psruleSelection)) } | Should -Throw
        (Get-StepOutput).Count | Should -Be 0
        $ConvertTokensInputs.Tokens.subscriptionId | Should -Be 'static-token'
        $selectionStep.if | Should -Be "env.skip_deployment_ci == 'false'"
    }

    It 'Rejects an invalid matrix index' {
        $env:SUBSCRIPTION_JOB_INDEX = '-1'

        { . ([scriptblock]::Create($selectionStep.run)) } | Should -Throw '*must not be negative*'
        (Get-StepOutput).Count | Should -Be 0
    }

    It 'Reuses the selected subscription for both logins, token replacement, deployment and removal' {
        $defaultLogins = @($action.runs.steps | Where-Object { $_.name -eq 'Azure Login - Default' })
        $defaultLogins.Count | Should -Be 2
        foreach ($login in $defaultLogins) {
            $login.with.'subscription-id' | Should -Be '${{ steps.get-test-subscription.outputs.subscriptionId }}'
            $login.with.'client-id' | Should -Be '${{ env.VALIDATE_CLIENT_ID }}'
            $login.with.'tenant-id' | Should -Be '${{ env.VALIDATE_TENANT_ID }}'
            $login.if | Should -Match "env.skip_deployment_ci == 'false'"
        }
        $defaultLogins[1].if | Should -Match "failure\(\) && inputs.removeDeployment == 'true'"
        foreach ($stepName in @('Replace tokens in template file', 'Deploy template file', 'Remove deployed resources')) {
            $step = $action.runs.steps | Where-Object { $_.name -eq $stepName }
            $step.with.inlineScript | Should -Match ([regex]::Escape('${{ steps.get-test-subscription.outputs.subscriptionId }}'))
            $step.with.inlineScript | Should -Not -Match 'env\.VALIDATE_SUBSCRIPTION_ID'
        }
        foreach ($login in $defaultLogins) {
            [array]::IndexOf($action.runs.steps, $selectionStep) | Should -BeLessThan ([array]::IndexOf($action.runs.steps, $login))
        }
    }

    It 'Keeps the Key Vault warning and GitHub secret over variable over vault precedence' {
        $env:CI_KEY_VAULT_NAME = 'contributor-vault'
        $warningStep = $action.runs.steps | Where-Object { $_.name -eq 'Warn about CI Key Vault deprecation' }
        $messages = @(. ([scriptblock]::Create($warningStep.run)))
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

        $messages | Should -Match '^::warning'
        ($messages | Out-String) | Should -Not -Match 'contributor-vault|secret-value|variable-value|vault-value'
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
