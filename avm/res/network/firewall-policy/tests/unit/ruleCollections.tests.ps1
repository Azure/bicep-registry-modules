param (
    [array] $moduleFolderPaths = @((Get-Item $PSScriptRoot).Parent.Parent.FullName),

    [string] $repoRootPath = (Get-Item $PSScriptRoot).Parent.Parent.Parent.Parent.Parent.Parent.FullName
)

BeforeAll {
    $moduleRoot = $moduleFolderPaths | Sort-Object | Select-Object -First 1
    $parentPath = Join-Path $moduleRoot 'main.bicep'
    $childPath = Join-Path $moduleRoot 'rule-collection-group' 'main.bicep'

    $parentCompiled = & bicep build $parentPath --stdout
    if ($LASTEXITCODE -ne 0) { throw "Bicep compilation failed for $parentPath" }
    $parent = $parentCompiled | ConvertFrom-Json -AsHashtable

    $childCompiled = & bicep build $childPath --stdout
    if ($LASTEXITCODE -ne 0) { throw "Bicep compilation failed for $childPath" }
    $child = $childCompiled | ConvertFrom-Json -AsHashtable

    # Builds a local deployment snapshot of the given module with the given parameters
    # (Bicep syntax). Returns the bicep output and whether the snapshot succeeded.
    function Invoke-Snapshot {
        param (
            [Parameter(Mandatory)]
            [string] $ModulePath,

            [Parameter(Mandatory)]
            [string[]] $Parameters
        )

        $workFolder = Join-Path $TestDrive ([guid]::NewGuid().Guid)
        $null = New-Item -Path $workFolder -ItemType Directory
        $relativeModulePath = [System.IO.Path]::GetRelativePath($workFolder, $ModulePath) -replace '\\', '/'
        $parameterFilePath = Join-Path $workFolder 'test.bicepparam'
        @("using '$relativeModulePath'") + $Parameters | Set-Content -Path $parameterFilePath

        $output = & bicep snapshot $parameterFilePath --mode overwrite --subscription-id '00000000-0000-0000-0000-000000000000' --resource-group 'rg-test' --location 'westeurope' 2>&1
        return @{
            Succeeded    = $LASTEXITCODE -eq 0
            Output       = $output -join [System.Environment]::NewLine
            SnapshotPath = Join-Path $workFolder 'test.snapshot.json'
        }
    }

    # Returns the rule collections of the rule collection group in a snapshot.
    function Get-SnapshotRuleCollections {
        param (
            [Parameter(Mandatory)]
            [hashtable] $Result
        )

        if (-not $Result.Succeeded) { throw "Bicep snapshot failed: $($Result.Output)" }
        $snapshot = Get-Content -Path $Result.SnapshotPath -Raw | ConvertFrom-Json -AsHashtable
        $ruleCollectionGroup = $snapshot.predictedResources | Where-Object type -EQ 'Microsoft.Network/firewallPolicies/ruleCollectionGroups'
        $ruleCollectionGroup | Should -HaveCount 1
        return , $ruleCollectionGroup.properties.ruleCollections
    }

    # Renders the rule collection group the child module would deploy for the given
    # rule collections (Bicep syntax).
    function Get-RenderedRuleCollections {
        param (
            [Parameter(Mandatory)]
            [string] $RuleCollections
        )

        $result = Invoke-Snapshot -ModulePath $childPath -Parameters @(
            "param firewallPolicyName = 'fwp-test'"
            "param name = 'rcg-test'"
            'param priority = 1000'
            'param enableTelemetry = false'
            "param ruleCollections = $RuleCollections"
        )
        return , (Get-SnapshotRuleCollections -Result $result)
    }

    # Snapshots the parent module with a single rule collection group (Bicep syntax).
    function Invoke-ParentSnapshot {
        param (
            [Parameter(Mandatory)]
            [string] $RuleCollectionGroup
        )

        return Invoke-Snapshot -ModulePath $parentPath -Parameters @(
            "param name = 'fwp-test'"
            'param enableTelemetry = false'
            "param ruleCollectionGroups = [ $RuleCollectionGroup ]"
        )
    }
}

Describe 'Firewall policy rule collections' {

    Context 'Typed parameters' {

        It 'types the parent ruleCollectionGroups parameter with ruleCollectionGroupType' {
            $template = $parent.parameters.ruleCollectionGroups
            $template.type | Should -BeExactly 'array'
            $template.nullable | Should -BeTrue
            $template.items.'$ref' | Should -BeExactly '#/definitions/ruleCollectionGroupType'
        }

        It 'types the child ruleCollections parameter with ruleCollectionType' {
            $template = $child.parameters.ruleCollections
            $template.type | Should -BeExactly 'array'
            $template.nullable | Should -BeTrue
            $template.items.'$ref' | Should -BeExactly '#/definitions/ruleCollectionType'
        }
    }

    Context 'Exported types' {

        It 'exports ruleCollectionType from the child module, derived from the resource provider schema' {
            $ruleCollectionType = $child.definitions.ruleCollectionType
            $ruleCollectionType.metadata.'__bicep_export!' | Should -BeTrue
            $ruleCollectionType.metadata.'__bicep_resource_derived_type!'.source | Should -BeLike 'Microsoft.Network/firewallPolicies/ruleCollectionGroups@*#properties/properties/properties/ruleCollections/items'
        }

        It 'exports ruleCollectionGroupType from the parent module with typed rule collections' {
            $groupType = $parent.definitions.ruleCollectionGroupType
            $groupType.metadata.'__bicep_export!' | Should -BeTrue
            foreach ($property in 'name', 'priority', 'ruleCollections') {
                $groupType.properties[$property].nullable | Should -Not -BeTrue
            }
            $groupType.properties.ruleCollections.items.'$ref' | Should -BeExactly '#/definitions/ruleCollectionType'
        }
    }

    Context 'Resource provider format' {

        It 'passes the rule collections through unchanged' {
            $ruleCollections = Get-RenderedRuleCollections -RuleCollections @'
[
  {
    name: 'dnat'
    priority: 100
    ruleCollectionType: 'FirewallPolicyNatRuleCollection'
    action: { type: 'DNAT' }
    rules: [ { ruleType: 'NatRule', name: 'rdp', description: 'RDP to the jump host.', sourceAddresses: ['203.0.113.0/24'], destinationAddresses: ['198.51.100.10'], destinationPorts: ['3389'], ipProtocols: ['TCP'], translatedAddress: '10.0.0.4', translatedPort: '3389' } ]
  }
  {
    name: 'allow'
    priority: 500
    ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
    action: { type: 'Allow' }
    rules: [ { ruleType: 'NetworkRule', name: 'dns', description: 'DNS.', sourceAddresses: ['10.0.0.0/16'], destinationAddresses: ['10.0.1.4'], destinationPorts: ['53'], ipProtocols: ['UDP'] } ]
  }
]
'@
            $ruleCollections -is [array] | Should -BeTrue
            $ruleCollections.Count | Should -Be 2

            $ruleCollections[0].priority | Should -Be 100
            $ruleCollections[0].ruleCollectionType | Should -BeExactly 'FirewallPolicyNatRuleCollection'
            $ruleCollections[0].action.type | Should -BeExactly 'DNAT'
            $ruleCollections[0].rules[0].description | Should -BeExactly 'RDP to the jump host.'
            $ruleCollections[0].rules[0].translatedAddress | Should -BeExactly '10.0.0.4'

            $ruleCollections[1].priority | Should -Be 500
            $ruleCollections[1].action.type | Should -BeExactly 'Allow'
            $rule = $ruleCollections[1].rules[0]
            $rule.ruleType | Should -BeExactly 'NetworkRule'
            $rule.description | Should -BeExactly 'DNS.'
            $rule.sourceAddresses -join ',' | Should -BeExactly '10.0.0.0/16'
            $rule.destinationPorts -join ',' | Should -BeExactly '53'
            $rule.ipProtocols -join ',' | Should -BeExactly 'UDP'
            $rule.Keys | Sort-Object | Should -Be @('description', 'destinationAddresses', 'destinationPorts', 'ipProtocols', 'name', 'ruleType', 'sourceAddresses')
        }

        It 'deploys an empty group when no rule collections are given' {
            $ruleCollections = Get-RenderedRuleCollections -RuleCollections '[]'
            # $null.Count is also 0, so make sure the snapshot holds an actual (empty) array
            $ruleCollections -is [array] | Should -BeTrue
            $ruleCollections.Count | Should -Be 0
        }
    }

    Context 'Rule collection groups of the parent' {

        It 'rejects a group without ruleCollections, so an existing group is not cleared by accident' {
            $result = Invoke-ParentSnapshot -RuleCollectionGroup "{ name: 'rcg-test', priority: 1000 }"
            $result.Succeeded | Should -BeFalse
            $result.Output | Should -Match 'ruleCollections'
        }

        It 'rejects a group with ruleCollections set to null' {
            $result = Invoke-ParentSnapshot -RuleCollectionGroup "{ name: 'rcg-test', priority: 1000, ruleCollections: null }"
            $result.Succeeded | Should -BeFalse
            $result.Output | Should -Match '"ruleCollections" expected a value of type .* but the provided value is of type "null"'
        }

        It 'deploys an empty group when ruleCollections is an empty array' {
            $result = Invoke-ParentSnapshot -RuleCollectionGroup "{ name: 'rcg-test', priority: 1000, ruleCollections: [] }"
            $ruleCollections = Get-SnapshotRuleCollections -Result $result
            # $null.Count is also 0, so make sure the snapshot holds an actual (empty) array
            $ruleCollections -is [array] | Should -BeTrue
            $ruleCollections.Count | Should -Be 0
        }
    }
}
