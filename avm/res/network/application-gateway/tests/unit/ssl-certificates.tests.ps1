BeforeAll {
    $modulePath = Resolve-Path (Join-Path $PSScriptRoot '..' '..')
    $mainBicepPath = Join-Path $modulePath 'main.bicep'
    $compiledPath = Join-Path $TestDrive 'main.json'

    $diagnostics = bicep build $mainBicepPath --outfile $compiledPath 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw ($diagnostics | Out-String)
    }

    $template = Get-Content -LiteralPath $compiledPath -Raw | ConvertFrom-Json -AsHashtable -Depth 100
}

Describe 'Application Gateway SSL certificate schema' {
    It 'Marks inline PFX data and password as securestring while keeping keyVaultSecretId as string' {
        $sslParam = $template.parameters.sslCertificates
        $sslParam.type | Should -Be 'array'
        $sslParam.items.'$ref' | Should -Be '#/definitions/sslCertificateType'

        $certDef = $template.definitions.sslCertificateType
        $certDef.metadata.'__bicep_export!' | Should -BeTrue
        $certDef.properties.name.type | Should -Be 'string'
        $certDef.properties.name.nullable | Should -BeTrue
        $certDef.properties.id.type | Should -Be 'string'
        $certDef.properties.id.nullable | Should -BeTrue
        $certDef.properties.properties.type | Should -Be 'object'
        $certDef.properties.properties.nullable | Should -BeTrue
        $certDef.ContainsKey('additionalProperties') | Should -BeFalse

        $certProps = $certDef.properties.properties.properties
        $certProps.data.type | Should -Be 'securestring'
        $certProps.data.nullable | Should -BeTrue
        $certProps.password.type | Should -Be 'securestring'
        $certProps.password.nullable | Should -BeTrue
        $certProps.keyVaultSecretId.type | Should -Be 'string'
        $certProps.keyVaultSecretId.nullable | Should -BeTrue
    }

    It 'Keeps public certificate parameters non-secure' {
        foreach ($paramName in @('authenticationCertificates', 'trustedClientCertificates', 'trustedRootCertificates')) {
            $template.parameters[$paramName].type | Should -Be 'array'
            $template.parameters[$paramName].ContainsKey('items') | Should -BeFalse
        }
    }

    It 'Compiles callers passing inline secure PFX inputs, Key Vault secret IDs, and optional fields' {
        $callerPath = Join-Path $TestDrive 'caller.bicep'
        $callerOutput = Join-Path $TestDrive 'caller.json'
        $relativeMain = [System.IO.Path]::GetRelativePath($TestDrive, $mainBicepPath).Replace('\', '/')

        @"
@secure()
param pfxData string

@secure()
param pfxPassword string

param kvSecretId string = 'https://contoso.vault.azure.net/secrets/cert'

module appGw '$relativeMain' = {
  name: 'appgw-test'
  params: {
    name: 'appgw-test'
    sslCertificates: [
      {
        name: 'inline-pfx'
        properties: {
          data: pfxData
          password: pfxPassword
        }
      }
      {
        name: 'kv-ref'
        properties: {
          keyVaultSecretId: kvSecretId
        }
      }
      {
        name: 'name-only'
      }
      {
        properties: {
          keyVaultSecretId: kvSecretId
        }
      }
    ]
  }
}
"@ | Set-Content -LiteralPath $callerPath

        $callerDiagnostics = bicep build $callerPath --outfile $callerOutput 2>&1
        if ($LASTEXITCODE -ne 0) {
            throw ($callerDiagnostics | Out-String)
        }

        Test-Path -LiteralPath $callerOutput | Should -BeTrue
    }
}
