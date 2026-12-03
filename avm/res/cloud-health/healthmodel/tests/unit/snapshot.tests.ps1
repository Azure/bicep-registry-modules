BeforeAll {
    $moduleRoot = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent

    function Get-HealthModelSnapshot {
        param([string] $Name, [string] $Configuration = '')

        $directory = New-Item -ItemType Directory -Path (Join-Path $TestDrive ([guid]::NewGuid().ToString()))
        $modulePath = [IO.Path]::GetRelativePath($directory.FullName, (Join-Path $moduleRoot 'main.bicep')).Replace('\', '/')
        $parameters = Join-Path $directory.FullName 'main.bicepparam'
        @"
using '$modulePath'
param name = '$Name'
param location = 'eastus'
param enableTelemetry = false
$Configuration
"@ | Set-Content -LiteralPath $parameters
        $diagnostics = (& bicep snapshot $parameters --mode Overwrite --subscription-id '00000000-0000-0000-0000-000000000001' --resource-group 'rg-health-tests' --location 'eastus' 2>&1 | Out-String)
        $exitCode = $LASTEXITCODE
        $snapshotPath = Join-Path $directory.FullName 'main.snapshot.json'
        [pscustomobject]@{
            ExitCode = $exitCode
            Diagnostics = $diagnostics
            Snapshot = if (Test-Path $snapshotPath) { Get-Content -Raw $snapshotPath | ConvertFrom-Json -Depth 100 } else { $null }
        }
    }

    function Get-ChildDeploymentNamesSnapshot {
        param([string] $DeploymentName)

        $directory = New-Item -ItemType Directory -Path (Join-Path $TestDrive ([guid]::NewGuid().ToString()))
        Copy-Item -LiteralPath (Join-Path $moduleRoot 'main.bicep') -Destination $directory.FullName
        Copy-Item -LiteralPath (Join-Path $moduleRoot 'metadata.json') -Destination $directory.FullName
        foreach ($childModule in @('authenticationsetting', 'discoveryrule', 'entity', 'relationship', 'signaldefinition')) {
            Copy-Item -Path (Join-Path $moduleRoot $childModule) -Destination $directory.FullName -Recurse
        }

        @'

output unitTestChildDeploymentNames object = {
  authenticationSetting: healthModel_authenticationSetting[0].name
  discoveryRule: healthModel_discoveryRule[0].name
  entity: healthModel_entity[0].name
  relationship: healthModel_relationship[0].name
  signalDefinition: healthModel_signalDefinition[0].name
}
'@ | Add-Content -LiteralPath (Join-Path $directory.FullName 'main.bicep')

        $parameters = Join-Path $directory.FullName 'main.bicepparam'
        @'
using './main.bicep'
param name = 'fixture-model'
param location = 'centralus'
param enableTelemetry = false
param authenticationSettings = [{ name: 'sharedauth', managedIdentityName: 'SystemAssigned' }]
param signalDefinitions = [{ name: 'heartbeat', properties: { signalKind: 'LogAnalyticsQuery', displayName: 'Heartbeat', queryText: 'Heartbeat | summarize count()', evaluationRules: { unhealthyRule: { operator: 'LessThan', threshold: 1 } } } }]
param discoveryRules = [{ name: 'resources', authenticationSettingName: 'sharedauth', specification: { kind: 'ResourceGraphQuery', resourceGraphQuery: 'Resources | project id | take 1' }, addRecommendedSignals: 'Disabled', addResourceHealthSignal: 'Disabled', discoverRelationships: 'Disabled' }]
param entities = [{ name: 'platformroot', displayName: 'Platform Root' }]
param relationships = [{ name: 'root-to-platform', parentEntityName: 'fixture-model', childType: 'Entity', childEntityName: 'platformroot' }]
'@ | Set-Content -LiteralPath $parameters

        $diagnostics = (& bicep snapshot $parameters --mode Overwrite --deployment-name $DeploymentName --subscription-id '00000000-0000-0000-0000-000000000001' --resource-group 'rg-health-tests' --location 'centralus' 2>&1 | Out-String)
        $exitCode = $LASTEXITCODE
        $snapshotPath = Join-Path $directory.FullName 'main.snapshot.json'
        [pscustomobject]@{
            ExitCode    = $exitCode
            Diagnostics = $diagnostics
            Snapshot    = if (Test-Path $snapshotPath) { Get-Content -Raw $snapshotPath | ConvertFrom-Json -Depth 100 } else { $null }
        }
    }

    $script:childNamesOuterA = Get-ChildDeploymentNamesSnapshot -DeploymentName 'outer-a'
    $script:childNamesOuterB = Get-ChildDeploymentNamesSnapshot -DeploymentName 'outer-b'
}

Describe 'Health Model native local deployment evaluation' {
    It 'rejects invalid model name <Name>' -TestCases @(
        @{ Name = '1invalid' }
        @{ Name = 'invalid_name' }
        @{ Name = 'invalid-' }
    ) {
        param($Name)
        $result = Get-HealthModelSnapshot -Name $Name
        $result.ExitCode | Should -Not -Be 0
        $result.Diagnostics | Should -Match 'name must'
    }

    It 'accepts valid provider name boundary <Name>' -TestCases @(
        @{ Name = 'Ab1' }
        @{ Name = 'a' + ('b' * 42) + '9' }
    ) {
        param($Name)
        $result = Get-HealthModelSnapshot -Name $Name
        $result.ExitCode | Should -Be 0 -Because $result.Diagnostics
        $result.Snapshot.diagnostics | Should -BeNullOrEmpty
        $model = @($result.Snapshot.predictedResources | Where-Object type -EQ 'Microsoft.CloudHealth/healthmodels')
        $model.Count | Should -Be 1
        $model[0].name | Should -BeExactly $Name
    }

    It 'resolves built-in monitoring role <RoleName>' -TestCases @(
        @{ RoleName = 'Monitoring Reader'; RoleDefinitionId = '43d0d8ad-25c7-4714-9337-8ba259a9fe05' }
        @{ RoleName = 'Monitoring Contributor'; RoleDefinitionId = '749f88d5-cbae-40b8-bcfc-e573ddc772fa' }
    ) {
        param($RoleName, $RoleDefinitionId)
        $configuration = @"
param roleAssignments = [
  { principalId: '00000000-0000-0000-0000-000000000001', roleDefinitionIdOrName: '$RoleName' }
]
"@
        $result = Get-HealthModelSnapshot -Name 'fixture-model' -Configuration $configuration
        $result.ExitCode | Should -Be 0 -Because $result.Diagnostics
        $assignment = @($result.Snapshot.predictedResources | Where-Object type -EQ 'Microsoft.Authorization/roleAssignments')
        $assignment.Count | Should -Be 1
        $assignment[0].properties.roleDefinitionId | Should -Match $RoleDefinitionId
    }

    It 'rejects an unknown role display name' {
        $result = Get-HealthModelSnapshot -Name 'fixture-model' -Configuration @'
param roleAssignments = [
  { principalId: '00000000-0000-0000-0000-000000000001', roleDefinitionIdOrName: 'Monitoring Wizard' }
]
'@
        $messages = $result.Diagnostics + ($result.Snapshot.diagnostics | ConvertTo-Json -Depth 20)
        $messages | Should -Match 'must be a built-in role name, a GUID, or a role definition resource ID'
    }

    It 'assigns unique names to multiple unnamed diagnostic settings' {
        $result = Get-HealthModelSnapshot -Name 'fixture-model' -Configuration @'
param diagnosticSettings = [
  { workspaceResourceId: '/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/fixture/providers/Microsoft.OperationalInsights/workspaces/first' }
  { workspaceResourceId: '/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/fixture/providers/Microsoft.OperationalInsights/workspaces/second' }
]
'@
        $result.ExitCode | Should -Be 0 -Because $result.Diagnostics
        $settings = @($result.Snapshot.predictedResources | Where-Object type -EQ 'Microsoft.Insights/diagnosticSettings')
        $settings.Count | Should -Be 2
        $settings.name | Should -Contain 'fixture-model-diagnosticSettings'
        $settings.name | Should -Contain 'fixture-model-diagnosticSettings-1'
    }

    It 'keeps the <Family> child deployment name stable across outer deployment names' -TestCases @(
        @{ Family = 'authenticationSetting'; Descriptor = 'HealthModel-AuthSetting' }
        @{ Family = 'discoveryRule'; Descriptor = 'HealthModel-DiscoveryRule' }
        @{ Family = 'entity'; Descriptor = 'HealthModel-Entity' }
        @{ Family = 'relationship'; Descriptor = 'HealthModel-Relationship' }
        @{ Family = 'signalDefinition'; Descriptor = 'HealthModel-SignalDefinition' }
    ) {
        param($Family, $Descriptor)

        $childNamesOuterA.ExitCode | Should -Be 0 -Because $childNamesOuterA.Diagnostics
        $childNamesOuterB.ExitCode | Should -Be 0 -Because $childNamesOuterB.Diagnostics
        $outerAName = $childNamesOuterA.Snapshot.outputs.unitTestChildDeploymentNames.$Family
        $outerBName = $childNamesOuterB.Snapshot.outputs.unitTestChildDeploymentNames.$Family

        $outerAName | Should -BeExactly $outerBName
        $outerAName | Should -Match "^[a-z0-9]+-$Descriptor-0$"
    }

    It 'reports an unknown discovery selector through the native ARM evaluator' {
        $result = Get-HealthModelSnapshot -Name 'fixture-model' -Configuration @'
param relationships = [
  { name: 'invalid-link', parentEntityName: 'fixture-model', childType: 'DiscoveryRule', childDiscoveryRuleName: 'missing-rule' }
]
'@
        $messages = $result.Diagnostics + ($result.Snapshot.diagnostics | ConvertTo-Json -Depth 20)
        $messages | Should -Match "childDiscoveryRuleName.*missing-rule.*does not match any discoveryRules"
    }
}
