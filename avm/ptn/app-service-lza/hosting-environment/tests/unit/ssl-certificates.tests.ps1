BeforeAll {
    $modulePath = Resolve-Path (Join-Path $PSScriptRoot '..' '..')
    $compiledPath = Join-Path $TestDrive 'main.json'

    $diagnostics = bicep build (Join-Path $modulePath 'main.bicep') --outfile $compiledPath 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw ($diagnostics | Out-String)
    }

    $template = Get-Content -LiteralPath $compiledPath -Raw | ConvertFrom-Json -AsHashtable -Depth 100
    $wrapper = $template.resources.appGw.properties.template
}

Describe 'Hosting Environment Application Gateway SSL certificate schema' {
    It 'Marks only inline PFX fields as secure strings at the <boundary> boundary' -ForEach @(
        @{ boundary = 'pattern' }
        @{ boundary = 'wrapper' }
    ) {
        if ($boundary -eq 'pattern') {
            $definitions = $template.definitions
            $configRef = $template.parameters.appGatewayConfig.'$ref' -replace '^#/definitions/'
            $sslCertificates = $definitions[$configRef].properties.sslCertificates
        } else {
            $definitions = $wrapper.definitions
            $sslCertificates = $wrapper.parameters.sslCertificates
        }

        $sslCertificates.type | Should -Be 'array'
        $sslCertificates.nullable | Should -BeTrue
        $sslCertificates.items.'$ref' | Should -Match '^#/definitions/'

        $certRef = $sslCertificates.items.'$ref' -replace '^#/definitions/'
        $properties = $definitions[$certRef].properties.properties.properties
        $properties.data.type | Should -Be 'securestring'
        $properties.password.type | Should -Be 'securestring'
        $properties.keyVaultSecretId.type | Should -Be 'string'
    }
}
