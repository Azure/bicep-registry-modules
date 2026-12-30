BeforeAll {
    $moduleRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path
    $sourcePath = Join-Path $moduleRoot 'main.bicep'
    $source = Get-Content $sourcePath -Raw

    $compiledPath = Join-Path $TestDrive 'main.json'

    $diagnostics = bicep build $sourcePath --no-restore --outfile $compiledPath 2>&1

    if ($LASTEXITCODE -ne 0) {
        throw ($diagnostics -join "`n")
    }

    $compiled = Get-Content $compiledPath -Raw |
        ConvertFrom-Json -AsHashtable -Depth 100

    $defaults = $compiled.parameters.resourceProviders.defaultValue

    $start = $source.IndexOf('var resourceProviderEntries =')
    $end = $source.IndexOf("@sys.description('Optional. The number of blank ARM deployments", $start)

    if ($start -lt 0 -or $end -le $start) {
        throw 'Actual merge logic was not found'
    }

    $logic = $source.Substring($start, $end - $start)

    function Get-MergedProviders {
        param ($Base, $Additional)

        $baseJson = ConvertTo-Json -InputObject $Base -Depth 20 -Compress
        $additionalJson = ConvertTo-Json -InputObject $Additional -Depth 20 -Compress

        $lines = @(
            'using none'
            "var resourceProviders = json('$baseJson')"
            "var additionalResourceProviders = json('$additionalJson')"
            $logic
            'param effectiveProviders = effectiveResourceProviders'
        )

        $path = Join-Path $TestDrive 'providers.bicepparam'
        $out = Join-Path $TestDrive 'providers.json'

        $lines | Set-Content -Path $path -Encoding utf8

        $messages = bicep build-params $path --no-restore --outfile $out 2>&1

        if ($LASTEXITCODE -ne 0) {
            throw ($messages -join "`n")
        }

        $result = Get-Content $out -Raw | ConvertFrom-Json -AsHashtable
        return ,$result.parameters.effectiveProviders.value
    }

    function Get-ProviderSignature {
        param ($Providers)

        foreach ($entry in ($Providers.GetEnumerator() | Sort-Object Key)) {
            $features = ConvertTo-Json -InputObject @(
                $entry.Value | Sort-Object -CaseSensitive
            ) -Compress

            "$($entry.Key.ToLowerInvariant())=$features"
        }
    }

    function Assert-ProviderMap {
        param ($Actual, $Expected)

        $Actual.Count | Should -Be $Expected.Count

        $actualJson = ConvertTo-Json -InputObject @(
            Get-ProviderSignature $Actual
        ) -Compress

        $expectedJson = ConvertTo-Json -InputObject @(
            Get-ProviderSignature $Expected
        ) -Compress

        $actualJson | Should -BeExactly $expectedJson
    }
}

Describe 'Sub-vending additional resource providers' {

    It 'Exposes an optional object parameter with an empty default' {
        $compiled.parameters.additionalResourceProviders.type |
            Should -BeExactly 'object'

        $compiled.parameters.additionalResourceProviders.defaultValue.Count |
            Should -Be 0
    }

    It 'Forwards the effective object to the subscription resources module' {
        $source | Should -Match 'resourceProviders: effectiveResourceProviders'
    }

    It 'Uses the effective object for both registration failure outputs' {
        $source | Should -Match 'output failedResourceProviders string = !empty\(effectiveResourceProviders\)'

        $source | Should -Match 'output failedResourceProvidersFeatures string = !empty\(effectiveResourceProviders\)'
    }

    It 'Preserves the original defaults when additions are empty' {
        $actual = Get-MergedProviders $defaults @{}

        Assert-ProviderMap $actual $defaults

        ($actual.Keys | Sort-Object -CaseSensitive) -join ',' |
            Should -BeExactly (($defaults.Keys | Sort-Object -CaseSensitive) -join ',')
    }

    It 'Extends the default list with a new provider' {
        $expected = @{}

        foreach ($key in $defaults.Keys) {
            $expected[$key] = $defaults[$key]
        }

        $expected['Microsoft.HybridCompute'] = @()

        $actual = Get-MergedProviders $defaults @{
            'Microsoft.HybridCompute' = @()
        }

        Assert-ProviderMap $actual $expected
    }

    It 'Evaluates actual merge expressions for <case>' -ForEach @(
        @{
            case = 'explicit override'
            base = @{ 'Microsoft.Network' = @() }
            additional = @{}
            expected = @{ 'Microsoft.Network' = @() }
        }
        @{
            case = 'override plus additions'
            base = @{ 'Microsoft.Network' = @() }
            additional = @{ 'Microsoft.Storage' = @() }
            expected = @{
                'Microsoft.Network' = @()
                'Microsoft.Storage' = @()
            }
        }
        @{
            case = 'overlapping provider'
            base = @{ 'Microsoft.Network' = @() }
            additional = @{ 'Microsoft.Network' = @() }
            expected = @{ 'Microsoft.Network' = @() }
        }
        @{
            case = 'different features'
            base = @{ 'Microsoft.AVS' = @('FeatureA') }
            additional = @{ 'Microsoft.AVS' = @('FeatureB') }
            expected = @{ 'Microsoft.AVS' = @('FeatureA','FeatureB') }
        }
        @{
            case = 'duplicate features'
            base = @{ 'Microsoft.AVS' = @('FeatureA','FeatureB') }
            additional = @{ 'Microsoft.AVS' = @('FeatureB','FeatureC') }
            expected = @{ 'Microsoft.AVS' = @('FeatureA','FeatureB','FeatureC') }
        }
        @{
            case = 'registration disabled'
            base = @{}
            additional = @{}
            expected = @{}
        }
        @{
            case = 'empty override with additions'
            base = @{}
            additional = @{ 'Microsoft.HybridCompute' = @() }
            expected = @{ 'Microsoft.HybridCompute' = @() }
        }
        @{
            case = 'empty additional features'
            base = @{ 'Microsoft.AVS' = @('FeatureA') }
            additional = @{ 'Microsoft.AVS' = @() }
            expected = @{ 'Microsoft.AVS' = @('FeatureA') }
        }
        @{
            case = 'mixed-case namespaces'
            base = @{ 'microsoft.insights' = @('FeatureA') }
            additional = @{ 'Microsoft.Insights' = @('FeatureB') }
            expected = @{ 'microsoft.insights' = @('FeatureA','FeatureB') }
        }
        @{
            case = 'mixed-case duplicate features'
            base = @{ 'microsoft.insights' = @('FeatureA','FeatureB') }
            additional = @{ 'Microsoft.Insights' = @('FeatureB','FeatureC') }
            expected = @{ 'microsoft.insights' = @('FeatureA','FeatureB','FeatureC') }
        }
    ) {
        $actual = Get-MergedProviders $base $additional

        Assert-ProviderMap $actual $expected
    }

    It 'Preserves the default list when adding features with different namespace casing' {
        $expected = @{}

        foreach ($key in $defaults.Keys) {
            $expected[$key] = $defaults[$key]
        }

        $expected['microsoft.insights'] = @('FeatureA','FeatureB')

        $actual = Get-MergedProviders $defaults @{
            'Microsoft.Insights' = @('FeatureA','FeatureB')
        }

        Assert-ProviderMap $actual $expected
    }

    It 'Produces consistent results for repeated merge evaluation' {
        $base = @{ 'Microsoft.AVS' = @('FeatureA','FeatureB') }
        $additional = @{ 'Microsoft.AVS' = @('FeatureB','FeatureC') }

        $first = Get-MergedProviders $base $additional
        $second = Get-MergedProviders $base $additional

        Assert-ProviderMap $first $second
    }
}
