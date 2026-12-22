BeforeAll {
    $modulePath = Join-Path $PSScriptRoot '..' '..'
    $fixturePath = Join-Path $modulePath 'tests' 'e2e' 'data-authorization' 'main.test.bicep'
    $fixtureOutput = Join-Path $TestDrive 'data-authorization.json'
    $diagnostics = bicep build $fixturePath --no-restore --outfile $fixtureOutput 2>&1
    if ($LASTEXITCODE -ne 0) { throw ($diagnostics | Out-String) }
    $fixture = Get-Content -LiteralPath $fixtureOutput -Raw | ConvertFrom-Json -AsHashtable -Depth 100
    $resources = $fixture.resources -is [System.Collections.IDictionary] ? @($fixture.resources.Values) : @($fixture.resources)
    $deployment = @($resources | Where-Object { $_.type -eq 'Microsoft.Resources/deployments' })[0]
    $script:template = $deployment.properties.template

    $source = Get-Content -LiteralPath (Join-Path $modulePath 'main.bicep') -Raw
    $expression = [regex]::Match($source, '(?m)^\s+dataAuthorizationMode: (?<expression>features\.\?dataAuthorizationMode)\s*$')
    if (-not $expression.Success) { throw 'Missing workspace data authorization feature expression.' }
    $parameters = @('using none')
    foreach ($case in @(
            @{ name = 'enabled'; value = '{ dataAuthorizationMode: true }' }
            @{ name = 'disabled'; value = '{ dataAuthorizationMode: false }' }
            @{ name = 'otherFeatures'; value = '{ disableLocalAuth: true }' }
            @{ name = 'omitted'; value = 'null' }
        )) {
        $parameters += "var features_$($case.name) = $($case.value)"
        $parameters += "param $($case.name) = $($expression.Groups['expression'].Value.Replace('features.', "features_$($case.name)."))"
    }
    $parameterPath = Join-Path $TestDrive 'data-authorization.bicepparam'
    $parameterOutput = Join-Path $TestDrive 'data-authorization-parameters.json'
    $parameters -join "`n" | Set-Content -LiteralPath $parameterPath
    $diagnostics = bicep build-params $parameterPath --no-restore --outfile $parameterOutput 2>&1
    if ($LASTEXITCODE -ne 0) { throw ($diagnostics | Out-String) }
    $script:values = (Get-Content -LiteralPath $parameterOutput -Raw | ConvertFrom-Json -AsHashtable).parameters
}

Describe 'Workspace data authorization mode' {
    It 'Uses the latest workspace API and passes the optional feature through' {
        $workspace = $script:template.resources.logAnalyticsWorkspace
        $workspace.apiVersion | Should -BeExactly '2026-03-01'
        $workspace.properties.features.dataAuthorizationMode |
            Should -BeExactly "[tryGet(parameters('features'), 'dataAuthorizationMode')]"
        $script:template.parameters.features.nullable | Should -BeTrue
        $script:template.definitions.workspaceFeaturesType.properties.dataAuthorizationMode.type | Should -BeExactly 'bool'
    }

    It 'Preserves true, false, and unspecified feature values' {
        $script:values.enabled.value | Should -BeTrue
        $script:values.disabled.value | Should -BeFalse
        $script:values.otherFeatures.value | Should -BeNullOrEmpty
        $script:values.omitted.value | Should -BeNullOrEmpty
    }

    It 'Exercises the enabled setting across initial and idempotent deployments' {
        $deployment.properties.parameters.features.value.dataAuthorizationMode | Should -BeTrue
        $deployment.copy.count | Should -BeExactly "[length(createArray('init', 'idem'))]"
        $deployment.copy.mode | Should -BeExactly 'serial'
        $deployment.copy.batchSize | Should -Be 1
    }
}
