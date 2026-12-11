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

    # Renders the rule collection group the child module would deploy for the given
    # rule collections (Bicep syntax), using a local deployment snapshot.
    function Get-RenderedRuleCollections {
        param (
            [Parameter(Mandatory)]
            [string] $RuleCollections
        )

        $workFolder = Join-Path $TestDrive ([guid]::NewGuid().Guid)
        $null = New-Item -Path $workFolder -ItemType Directory
        $relativeModulePath = [System.IO.Path]::GetRelativePath($workFolder, $childPath) -replace '\\', '/'
        $parameterFilePath = Join-Path $workFolder 'test.bicepparam'
        @(
            "using '$relativeModulePath'"
            "param firewallPolicyName = 'fwp-test'"
            "param name = 'rcg-test'"
            'param priority = 1000'
            'param enableTelemetry = false'
            "param ruleCollections = $RuleCollections"
        ) | Set-Content -Path $parameterFilePath

        $output = & bicep snapshot $parameterFilePath --mode overwrite --subscription-id '00000000-0000-0000-0000-000000000000' --resource-group 'rg-test' --location 'westeurope' 2>&1
        if ($LASTEXITCODE -ne 0) { throw "Bicep snapshot failed: $output" }

        $snapshot = Get-Content -Path (Join-Path $workFolder 'test.snapshot.json') -Raw | ConvertFrom-Json -AsHashtable
        $ruleCollectionGroup = $snapshot.predictedResources | Where-Object type -EQ 'Microsoft.Network/firewallPolicies/ruleCollectionGroups'
        return , $ruleCollectionGroup.properties.ruleCollections
    }
}

Describe 'Firewall policy rule collections' {

    Context 'Backward compatibility' {

        It 'keeps the parent ruleCollectionGroups parameter an optional untyped array' {
            $template = $parent.parameters.ruleCollectionGroups
            $template.type | Should -BeExactly 'array'
            $template.nullable | Should -BeTrue
            $template.ContainsKey('items') | Should -BeFalse
        }

        It 'keeps the child ruleCollections parameter an optional untyped array' {
            $template = $child.parameters.ruleCollections
            $template.type | Should -BeExactly 'array'
            $template.nullable | Should -BeTrue
            $template.ContainsKey('items') | Should -BeFalse
        }
    }

    Context 'Exported types' {

        It 'exports <typeName> from the child module' -TestCases @(
            @{ typeName = 'ruleCollectionType' }
            @{ typeName = 'ruleType' }
            @{ typeName = 'applicationRuleType' }
            @{ typeName = 'networkRuleType' }
            @{ typeName = 'natRuleType' }
            @{ typeName = 'applicationProtocolType' }
            @{ typeName = 'httpHeaderType' }
            @{ typeName = 'ipProtocolType' }
        ) {
            param ($typeName)

            $child.definitions.ContainsKey($typeName) | Should -BeTrue
            $child.definitions[$typeName].metadata.'__bicep_export!' | Should -BeTrue
        }

        It 'discriminates the rules on kind' {
            $ruleType = $child.definitions.ruleType
            $ruleType.discriminator.propertyName | Should -BeExactly 'kind'
            @($ruleType.discriminator.mapping.Keys | Sort-Object) -join ',' | Should -BeExactly 'ApplicationRule,NatRule,NetworkRule'
        }

        It 'limits the rule collection action to Allow, Deny and DNAT' {
            @($child.definitions.ruleCollectionType.properties.action.allowedValues | Sort-Object) -join ',' | Should -BeExactly 'Allow,Deny,DNAT'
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

    Context 'Simplified format' {

        It 'derives the rule collection type and action from the action' {
            $ruleCollections = Get-RenderedRuleCollections -RuleCollections @'
[
  { name: 'dnat', action: 'DNAT', rules: [ { kind: 'NatRule', name: 'rdp', destinationAddresses: ['198.51.100.10'], destinationPorts: ['3389'], translatedAddress: '10.0.0.4', translatedPort: '3389' } ] }
  { name: 'allow', action: 'Allow' }
  { name: 'deny', action: 'Deny' }
]
'@
            $ruleCollections[0].ruleCollectionType | Should -BeExactly 'FirewallPolicyNatRuleCollection'
            $ruleCollections[0].action.type | Should -BeExactly 'DNAT'
            $ruleCollections[1].ruleCollectionType | Should -BeExactly 'FirewallPolicyFilterRuleCollection'
            $ruleCollections[1].action.type | Should -BeExactly 'Allow'
            $ruleCollections[2].ruleCollectionType | Should -BeExactly 'FirewallPolicyFilterRuleCollection'
            $ruleCollections[2].action.type | Should -BeExactly 'Deny'
        }

        It 'numbers missing priorities from 100 by position and keeps given priorities' {
            $ruleCollections = Get-RenderedRuleCollections -RuleCollections @'
[
  { name: 'first', action: 'Allow' }
  { name: 'second', action: 'Allow', priority: 500 }
  { name: 'third', action: 'Deny' }
]
'@
            $ruleCollections[0].priority | Should -Be 100
            $ruleCollections[1].priority | Should -Be 500
            $ruleCollections[2].priority | Should -Be 102
            $ruleCollections[0].rules.Count | Should -Be 0
        }

        It 'defaults a network rule to any source, destination, port and protocol' {
            $rule = (Get-RenderedRuleCollections -RuleCollections "[ { name: 'c', action: 'Deny', rules: [ { kind: 'NetworkRule', name: 'deny-any' } ] } ]")[0].rules[0]
            $rule.ruleType | Should -BeExactly 'NetworkRule'
            $rule.sourceAddresses -join ',' | Should -BeExactly '*'
            $rule.destinationAddresses -join ',' | Should -BeExactly '*'
            $rule.destinationPorts -join ',' | Should -BeExactly '*'
            $rule.ipProtocols -join ',' | Should -BeExactly 'Any'
            $rule.terminateTLS | Should -BeNullOrEmpty
        }

        It 'does not add a wildcard source or destination when IP groups are given' {
            $rule = (Get-RenderedRuleCollections -RuleCollections "[ { name: 'c', action: 'Allow', rules: [ { kind: 'NetworkRule', name: 'r', sourceIpGroups: ['/ipg/source'], destinationIpGroups: ['/ipg/destination'], destinationPorts: ['1433'], ipProtocols: ['TCP'] } ] } ]")[0].rules[0]
            $rule.sourceAddresses.Count | Should -Be 0
            $rule.sourceIpGroups -join ',' | Should -BeExactly '/ipg/source'
            $rule.destinationAddresses.Count | Should -Be 0
            $rule.destinationIpGroups -join ',' | Should -BeExactly '/ipg/destination'
            $rule.destinationPorts -join ',' | Should -BeExactly '1433'
            $rule.ipProtocols -join ',' | Should -BeExactly 'TCP'
        }

        It 'defaults an application rule to no TLS termination without ports or IP protocols' {
            $rule = (Get-RenderedRuleCollections -RuleCollections "[ { name: 'c', action: 'Allow', rules: [ { kind: 'ApplicationRule', name: 'web', targetFqdns: ['learn.microsoft.com'], protocols: [ { port: 443, protocolType: 'Https' } ], httpHeaders: [ { headerName: 'x-test', headerValue: 'value' } ] } ] } ]")[0].rules[0]
            $rule.ruleType | Should -BeExactly 'ApplicationRule'
            $rule.sourceAddresses -join ',' | Should -BeExactly '*'
            $rule.destinationAddresses.Count | Should -Be 0
            $rule.targetFqdns -join ',' | Should -BeExactly 'learn.microsoft.com'
            $rule.protocols[0].port | Should -Be 443
            $rule.protocols[0].protocolType | Should -BeExactly 'Https'
            $rule.destinationPorts.Count | Should -Be 0
            $rule.ipProtocols.Count | Should -Be 0
            $rule.terminateTLS | Should -BeFalse
            $rule.httpHeadersToInsert[0].headerName | Should -BeExactly 'x-test'
        }

        It 'passes the translation of a NAT rule through and defaults its protocol to Any' {
            $rule = (Get-RenderedRuleCollections -RuleCollections "[ { name: 'c', action: 'DNAT', rules: [ { kind: 'NatRule', name: 'rdp', destinationAddresses: ['198.51.100.10'], destinationPorts: ['3389'], translatedAddress: '10.0.0.4', translatedPort: '3389' } ] } ]")[0].rules[0]
            $rule.ruleType | Should -BeExactly 'NatRule'
            $rule.sourceAddresses -join ',' | Should -BeExactly '*'
            $rule.destinationAddresses -join ',' | Should -BeExactly '198.51.100.10'
            $rule.ipProtocols -join ',' | Should -BeExactly 'Any'
            $rule.translatedAddress | Should -BeExactly '10.0.0.4'
            $rule.translatedPort | Should -BeExactly '3389'
        }
    }

    Context 'Resource provider format' {

        It 'passes a rule collection with a ruleCollectionType through unchanged' {
            $ruleCollection = (Get-RenderedRuleCollections -RuleCollections "[ { name: 'arm', priority: 300, ruleCollectionType: 'FirewallPolicyFilterRuleCollection', action: { type: 'Allow' }, rules: [ { ruleType: 'NetworkRule', name: 'r', sourceAddresses: ['10.0.0.0/8'], destinationAddresses: ['*'], destinationPorts: ['443'], ipProtocols: ['TCP'] } ] } ]")[0]
            $ruleCollection.priority | Should -Be 300
            $ruleCollection.action.type | Should -BeExactly 'Allow'
            @($ruleCollection.rules[0].Keys | Sort-Object) -join ',' | Should -BeExactly 'destinationAddresses,destinationPorts,ipProtocols,name,ruleType,sourceAddresses'
        }

        It 'passes a rule with a ruleType through unchanged inside a simplified rule collection' {
            $rules = (Get-RenderedRuleCollections -RuleCollections "[ { name: 'mixed', action: 'Allow', rules: [ { ruleType: 'NetworkRule', name: 'arm', sourceAddresses: ['10.0.0.0/8'], destinationAddresses: ['*'], destinationPorts: ['443'], ipProtocols: ['TCP'] }, { kind: 'NetworkRule', name: 'simple' } ] } ]")[0].rules
            @($rules[0].Keys | Sort-Object) -join ',' | Should -BeExactly 'destinationAddresses,destinationPorts,ipProtocols,name,ruleType,sourceAddresses'
            $rules[1].destinationPorts -join ',' | Should -BeExactly '*'
        }
    }
}
