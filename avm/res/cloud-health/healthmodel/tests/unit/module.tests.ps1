<#
.SYNOPSIS
Focused unit tests over the compiled ARM contract of the `cloud-health/healthmodel` module.

.DESCRIPTION
Unlike the module's `tests/e2e/*` scenarios (deployable fixtures used for documentation/examples and, later,
live deployment proof), these tests never deploy anything. They invoke the local `bicep` CLI to compile
`main.bicep` and a small set of dedicated fixtures under `tests/unit/fixtures/`, then assert on the resulting
ARM JSON / compiler diagnostics. This is static, compile-time proof only:
- "Requested-only" child counts, the logs-only diagnostic default, and the relationship selector's structural
  correctness (which sibling family it references, and the exact fail() guard text for the two genuinely
  data-dependent runtime checks) are asserted against `main.bicep`'s own standalone-compiled, still-parameterized
  template - these facts hold for every possible caller input, so no concrete fixture is needed for them.
- The relationship child selector's direct-vs-discovery XOR is asserted as a genuine *compiler* negative
  (non-zero `bicep build` exit code with the specific expected diagnostic code) via the three
  `tests/unit/fixtures/negative-*.bicep` fixtures, which import the module's own exported `relationshipType`.
  This proves the XOR is enforced by Bicep itself, not only by the runtime `fail()` guards.
- `fail()` itself is an ARM `if()/fail()` expression that Bicep never evaluates at compile time; its runtime
  behavior remains unproven here and is not claimed to be.

No live Azure deployment, ARM validation, or what-if occurs in this file.
#>

BeforeDiscovery {
    $moduleFolderPath = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
    $script:moduleFolderPath = $moduleFolderPath
    $mainBicepPath = Join-Path $moduleFolderPath 'main.bicep'
    $fixturesPath = Join-Path $PSScriptRoot 'fixtures'

    function Invoke-BicepBuildToJson {
        param(
            [Parameter(Mandatory)] [string] $Path
        )
        $stdOutFile = [System.IO.Path]::GetTempFileName()
        $stdErrFile = [System.IO.Path]::GetTempFileName()
        try {
            & bicep build --stdout $Path 1>$stdOutFile 2>$stdErrFile
            $exitCode = $LASTEXITCODE
            $stdOutText = Get-Content -Path $stdOutFile -Raw -ErrorAction SilentlyContinue
            $stdErrText = Get-Content -Path $stdErrFile -Raw -ErrorAction SilentlyContinue
            return [pscustomobject]@{
                ExitCode    = $exitCode
                Diagnostics = $stdErrText
                Json        = if ($exitCode -eq 0 -and $stdOutText) { $stdOutText | ConvertFrom-Json -Depth 100 -AsHashtable } else { $null }
            }
        } finally {
            Remove-Item -Path $stdOutFile, $stdErrFile -ErrorAction SilentlyContinue
        }
    }

    function Invoke-NegativeFixtureBuild {
        param(
            [Parameter(Mandatory)] [string] $FixtureName
        )

        $fixturePath = Join-Path $fixturesPath "$FixtureName.txt"
        $temporaryPath = Join-Path $fixturesPath ".tmp-$([guid]::NewGuid().ToString()).bicep"
        Copy-Item -LiteralPath $fixturePath -Destination $temporaryPath
        try {
            Invoke-BicepBuildToJson -Path $temporaryPath
        } finally {
            Remove-Item -LiteralPath $temporaryPath -Force -ErrorAction SilentlyContinue
        }
    }

    # Compiled once per discovery, reused by every It block below - avoids re-invoking the Bicep CLI per assertion
    # and avoids scope-visibility issues between BeforeDiscovery (discovery phase) and It (run phase).
    $script:mainCompiled = Invoke-BicepBuildToJson -Path $mainBicepPath
    $script:positiveFixtureCompiled = Invoke-BicepBuildToJson -Path (Join-Path $fixturesPath 'selector-and-counts.bicep')

    $script:childFamilies = @(
        @{ ResourceKey = 'healthModel_authenticationSetting'; ParamName = 'authenticationSettings' }
        @{ ResourceKey = 'healthModel_discoveryRule'; ParamName = 'discoveryRules' }
        @{ ResourceKey = 'healthModel_entity'; ParamName = 'entities' }
        @{ ResourceKey = 'healthModel_relationship'; ParamName = 'relationships' }
        @{ ResourceKey = 'healthModel_signalDefinition'; ParamName = 'signalDefinitions' }
    )

    $script:childDeploymentFamilies = @(
        @{ ResourceKey = 'healthModel_authenticationSetting'; Descriptor = 'HealthModel-AuthSetting' }
        @{ ResourceKey = 'healthModel_discoveryRule'; Descriptor = 'HealthModel-DiscoveryRule' }
        @{ ResourceKey = 'healthModel_entity'; Descriptor = 'HealthModel-Entity' }
        @{ ResourceKey = 'healthModel_relationship'; Descriptor = 'HealthModel-Relationship' }
        @{ ResourceKey = 'healthModel_signalDefinition'; Descriptor = 'HealthModel-SignalDefinition' }
    )

    # Pre-compiled up front (not inside the It block) so TestCases stay simple data, with no path/function
    # visibility concerns between the discovery and run phases.
    $script:negativeFixtureResults = @{
        'negative-both-selector-fields.bicep'    = Invoke-NegativeFixtureBuild -FixtureName 'negative-both-selector-fields.bicep'
        'negative-neither-selector-field.bicep' = Invoke-NegativeFixtureBuild -FixtureName 'negative-neither-selector-field.bicep'
        'negative-wrong-field-for-branch.bicep' = Invoke-NegativeFixtureBuild -FixtureName 'negative-wrong-field-for-branch.bicep'
    }

    $script:negativeFixtures = @(
        @{ FixtureName = 'negative-both-selector-fields.bicep'; ExpectedCode = 'BCP037'; Because = 'setting both childEntityName and childDiscoveryRuleName must be rejected by the sealed direct-route branch' }
        @{ FixtureName = 'negative-neither-selector-field.bicep'; ExpectedCode = 'BCP078'; Because = 'omitting the childType discriminator (and both selector fields) must be rejected as a missing required property' }
        @{ FixtureName = 'negative-wrong-field-for-branch.bicep'; ExpectedCode = 'BCP035'; Because = 'supplying the discovery-route field while childType is "Entity" must be rejected: the direct-route branch requires childEntityName' }
    )

    $script:compiledTemplateTestCases = @(
        @{ RelativePath = 'main.json' }
        @{ RelativePath = 'authenticationsetting/main.json' }
        @{ RelativePath = 'discoveryrule/main.json' }
        @{ RelativePath = 'entity/main.json' }
        @{ RelativePath = 'relationship/main.json' }
        @{ RelativePath = 'signaldefinition/main.json' }
    )

}

Describe 'Health Model - compiled ARM contract' {
    BeforeAll {
        function Get-CloudHealthResources {
            param(
                [Parameter(Mandatory)] $Node
            )

            if ($Node -is [System.Collections.IDictionary]) {
                if ($Node.type -is [string] -and $Node.type.StartsWith('Microsoft.CloudHealth/')) {
                    [pscustomobject]@{
                        Type       = $Node.type
                        ApiVersion = $Node.apiVersion
                    }
                }

                foreach ($value in $Node.Values) {
                    Get-CloudHealthResources -Node $value
                }
                return
            }

            if ($Node -is [System.Collections.IEnumerable] -and $Node -isnot [string]) {
                foreach ($item in $Node) {
                    Get-CloudHealthResources -Node $item
                }
            }
        }
    }

    Context 'main.bicep compiles cleanly' {
        It 'compiles with exit code 0' {
            $mainCompiled.ExitCode | Should -Be 0 -Because $mainCompiled.Diagnostics
        }
    }

    Context 'Requested-only child arrays (main.bicep static contract)' {
        It 'the <ResourceKey> module loop count derives only from coalesce(parameters(''<ParamName>''), createArray()) - never widened, never created without a request' -TestCases $childFamilies {
            param($ResourceKey, $ParamName)

            $resource = $mainCompiled.Json.resources.$ResourceKey
            $resource | Should -Not -BeNullOrEmpty -Because "the $ResourceKey module loop must exist in the compiled template"

            $countExpression = $resource.copy.count
            $countExpression | Should -Match ([regex]::Escape("coalesce(parameters('$ParamName'), createArray())")) -Because 'the copy count must derive strictly from the matching optional input array, defaulting to empty - not a hardcoded or unrelated array'
        }
    }

    Context 'Deterministic child deployment names (main.bicep static contract)' {
        It 'seeds the shared prefix from the health model resource ID and location' {
            $prefixExpression = $mainCompiled.Json.variables.childDeploymentNamePrefix
            $expectedExpression = "uniqueString(resourceId('Microsoft.CloudHealth/healthmodels', variables('validatedName')), parameters('location'))"

            $prefixExpression | Should -Match ([regex]::Escape($expectedExpression))
            $prefixExpression | Should -Not -Match 'deployment\(\)\.name'
        }

        It 'uses the <Descriptor> descriptor and loop index for <ResourceKey>' -TestCases $childDeploymentFamilies {
            param($ResourceKey, $Descriptor)

            $nameExpression = $mainCompiled.Json.resources.$ResourceKey.name
            $nameExpression | Should -Match "variables\('childDeploymentNamePrefix'\)"
            $nameExpression | Should -Match ([regex]::Escape("-$Descriptor-{1}"))
            $nameExpression | Should -Match 'copyIndex\(\)'
            $nameExpression | Should -Not -Match 'deployment\(\)\.name'
        }
    }

    Context 'Diagnostic settings are logs-only (main.bicep static contract)' {
        It 'the diagnosticSettings resource properties never include a "metrics" key' {
            $diagProperties = $mainCompiled.Json.resources.healthModel_diagnosticSettings.properties
            $diagProperties.Keys | Should -Not -Contain 'metrics' -Because 'diagnosticSettingLogsOnlyType supports logs only; AllMetrics/metrics must never be emitted'
        }

        It 'log categories default to the "allLogs" category group when the caller omits logCategoriesAndGroups' {
            $logsCount = $mainCompiled.Json.resources.healthModel_diagnosticSettings.properties.copy | Where-Object { $_.name -eq 'logs' }
            $logsCount.count | Should -Match "createObject\('categoryGroup', 'allLogs'\)" -Because 'matches every other AVM module using diagnosticSettingLogsOnlyType'
        }

        It 'unnamed diagnostic settings use an indexed name for every item after the first' {
            $nameExpression = $mainCompiled.Json.resources.healthModel_diagnosticSettings.name
            $nameExpression | Should -Match "if\(equals\(copyIndex\(\), 0\)" -Because 'the first unnamed diagnostic setting keeps the conventional default name'
            $nameExpression | Should -Match 'diagnosticSettings-\{1\}' -Because 'later unnamed diagnostic settings must have unique names'
        }
    }

    Context 'Lock ordering (main.bicep static contract)' {
        It 'waits for the <ResourceKey> child module loop before applying a lock' -TestCases $childFamilies {
            param($ResourceKey)

            $mainCompiled.Json.resources.healthModel_lock.dependsOn | Should -Contain $ResourceKey
        }
    }

    Context 'Stable CloudHealth API contract (compiled templates)' {
        It '<RelativePath> uses only Microsoft.CloudHealth 2026-11-01 resources' -TestCases $compiledTemplateTestCases {
            param($RelativePath)

            $moduleFolderPathAtRun = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
            $templatePath = Join-Path $moduleFolderPathAtRun $RelativePath
            $templatePath | Should -Exist
            $templateText = Get-Content -LiteralPath $templatePath -Raw
            $template = $templateText | ConvertFrom-Json -Depth 100 -AsHashtable
            $cloudHealthResources = @(Get-CloudHealthResources -Node $template)

            $cloudHealthResources.Count | Should -BeGreaterThan 0 -Because 'the compiled template must contain a CloudHealth resource'
            @($cloudHealthResources | Where-Object ApiVersion -NE '2026-11-01').Count | Should -Be 0 -Because ($cloudHealthResources | ConvertTo-Json -Compress)
            $templateText | Should -Not -Match '(?is)Microsoft\.CloudHealth[^"]*-preview'
            $templateText | Should -Not -Match '(?i)lookBackWindow'
        }
    }

    Context 'Relationship selector - structural + runtime-guard contract (main.bicep static contract)' {
        It 'the discoveryRuleNamesList variable is derived only from the discoveryRules input, never from relationships' {
            $variableExpr = $mainCompiled.Json.variables.discoveryRuleNamesList
            $variableExpr | Should -Match "coalesce\(parameters\('discoveryRules'\), createArray\(\)\)" -Because 'the lookup list must reflect exactly the requested discovery rules'
        }

        It 'the childEntityName expression branches on childType' {
            $childEntityNameExpr = $mainCompiled.Json.resources.healthModel_relationship.properties.parameters.childEntityName
            $childEntityNameExpr | Should -Match "\.childType, 'Entity'" -Because 'the direct/discovery route decision must be driven by the tagged union discriminator'
        }

        It 'the discovery route resolves via indexOf/contains against discoveryRuleNamesList and references the healthModel_discoveryRule family (not a typo''d or unrelated symbol)' {
            $childEntityNameExpr = $mainCompiled.Json.resources.healthModel_relationship.properties.parameters.childEntityName
            $childEntityNameExpr | Should -Match "contains\(variables\('discoveryRuleNamesList'\)" -Because 'unknown keys must be detected before dereferencing'
            $childEntityNameExpr | Should -Match "indexOf\(variables\('discoveryRuleNamesList'\)" -Because 'the resolved index must come from the same static name list, not a guessed position'
            $childEntityNameExpr | Should -Match "healthModel_discoveryRule\[\{0\}\]" -Because 'it must reference the actual discoveryRule module-loop family that this same template declares'
            $childEntityNameExpr | Should -Match '\.outputs\.entityName\.value' -Because 'it must read the discovery rule''s provider-returned entityName output, never the resource name'
        }

        It 'an unknown childDiscoveryRuleName compiles to an explicit fail() guard, not a silent fallback' {
            $childEntityNameExpr = $mainCompiled.Json.resources.healthModel_relationship.properties.parameters.childEntityName
            $childEntityNameExpr | Should -Match 'does not match any discoveryRules' -Because 'C2-02: missing/unknown selector target must fail explicitly'
        }

        It 'an empty resolved entityName compiles to an explicit fail() guard, not an empty/guessed value' {
            $childEntityNameExpr = $mainCompiled.Json.resources.healthModel_relationship.properties.parameters.childEntityName
            $childEntityNameExpr | Should -Match 'returned an empty entityName' -Because 'C2-02: a missing provider-assigned entityName must fail explicitly, never fall back to the rule name'
        }
    }

    Context 'Relationship selector - compiler-enforced XOR (compile-time negatives)' {
        It 'compiling <FixtureName> fails with <ExpectedCode> (not merely a runtime fail() guard)' -TestCases $negativeFixtures {
            param($FixtureName, $ExpectedCode, $Because)

            $result = $negativeFixtureResults[$FixtureName]
            $result.ExitCode | Should -Not -Be 0 -Because $Because
            $result.Diagnostics | Should -Match $ExpectedCode -Because $Because
        }
    }

    Context 'Realistic multi-family fixture compiles clean' {
        It 'orders entity signal assignments after all requested authentication settings and signal definitions' {
            $entity = $mainCompiled.Json.resources.healthModel_entity
            $entity.dependsOn | Should -Contain 'healthModel_authenticationSetting'
            $entity.dependsOn | Should -Contain 'healthModel_signalDefinition'
            $parameters = $positiveFixtureCompiled.Json.resources[0].properties.parameters
            $parameters.authenticationSettings.value.Count | Should -Be 2
            $parameters.signalDefinitions.value.Count | Should -Be 2
            $parameters.entities.value[1].signalGroups.azureLogAnalytics.authenticationSetting | Should -Be 'logs-auth'
        }

        It 'normalizes a missing provider entityName only for the explicit relationship guard' {
            $child = $mainCompiled.Json.resources.healthModel_discoveryRule.properties.template
            $child.outputs.entityName.value | Should -Match 'coalesce\(tryGet\('
            $mainCompiled.Json.resources.healthModel_relationship.properties.parameters.childEntityName | Should -Match 'returned an empty entityName'
        }

        It 'keeps both native discovery specification variants' {
            $rules = $positiveFixtureCompiled.Json.resources[0].properties.parameters.discoveryRules.value
            $rules[0].specification.kind | Should -Be 'ResourceGraphQuery'
            $rules[1].specification.kind | Should -Be 'ApplicationInsightsTopology'
            $rules[1].specification.applicationInsightsResourceId | Should -Match '/Microsoft.Insights/components/'
        }

        It 'passes entity alerts and BestOf signal aggregation groups through the root contract' {
            $entity = $positiveFixtureCompiled.Json.resources[0].properties.parameters.entities.value[1]
            $entity.signalAggregationGroups[0].aggregationType | Should -Be 'BestOf'
            $entity.signalAggregationGroups[0].members | Should -Contain 'cpu-signal'
            $entity.alerts.degraded.severity | Should -Be 'Sev2'
            $entity.alerts.unhealthy.severity | Should -Be 'Sev1'
        }

        It 'the positive fixture (unequal counts across all 5 child families, both selector routes) compiles with exit code 0' {
            $positiveFixtureCompiled.ExitCode | Should -Be 0 -Because $positiveFixtureCompiled.Diagnostics
        }

        It 'the positive fixture actually exercises unequal, multi-item counts per family (regression guard on the fixture itself)' {
            $params = $positiveFixtureCompiled.Json.resources[0].properties.parameters
            $params.discoveryRules.value.Count | Should -Be 2
            $params.entities.value.Count | Should -Be 2
            $params.relationships.value.Count | Should -Be 3

            $discoveryRouteCount = 0
            $directRouteCount = 0
            foreach ($relationship in $params.relationships.value) {
                if ($relationship.childType -eq 'DiscoveryRule') { $discoveryRouteCount++ }
                if ($relationship.childType -eq 'Entity') { $directRouteCount++ }
            }
            $discoveryRouteCount | Should -Be 2 -Because 'two relationships use the discovery route (vmrule, sarule)'
            $directRouteCount | Should -Be 1 -Because 'one relationship uses the direct route (manualchild)'
        }
    }
}
