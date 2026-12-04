param(
    [Parameter()]
    [string] $RepoRootPath = (Get-Item -LiteralPath $PSScriptRoot).Parent.Parent.Parent.FullName
)

Describe 'Module deployment workflow expansion' {
    It 'uses all four active Data Factory cases and the ignored cmk-hsm-uami case' {
        . (Join-Path $RepoRootPath 'utilities' 'pipelines' 'sharedScripts' 'Get-ModuleWorkflowMatrix.ps1')
        . (Join-Path $RepoRootPath 'utilities' 'pipelines' 'sharedScripts' 'Get-ModuleDeploymentMatrix.ps1')
        $modulePath = 'avm/res/data-factory/factory'
        $module = (Get-ModuleWorkflowMatrix -ModulePathInput $modulePath -RepoRoot $RepoRootPath).include[0]
        $testFiles = @(ConvertFrom-Json -InputObject $module.moduleTestFilePaths -AsHashtable)
        $selection = Get-ModuleDeploymentMatrix -ModulePath $modulePath -TestFilePaths $testFiles `
            -TestSubscriptionIds '[{"id":"11111111-1111-1111-1111-111111111111","name":"general"}]' `
            -RandomSeed 42 -RepoRoot $RepoRootPath

        @($selection.testCases | Where-Object { -not $_.e2eIgnore } | Sort-Object name | ForEach-Object name) |
            Should -Be @('defaults', 'git-config', 'max', 'waf-aligned')
        @($selection.testCases | Where-Object e2eIgnore | ForEach-Object name) | Should -Be @('cmk-hsm-uami')
        $selection.sharedScope | Should -BeTrue
    }
}
