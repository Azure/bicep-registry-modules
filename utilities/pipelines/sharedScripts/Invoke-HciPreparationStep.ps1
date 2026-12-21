function Invoke-HciPreparationStep {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [ValidateSet('Status', 'Diagnose', 'DiagnoseNode', 'DiagnoseCatalog', 'PendingCatalogProbe', 'CleanupPendingCatalogProbe', 'RecoverCatalogReceipt', 'RecoverLease', 'Bootstrap', 'Begin', 'ImageObserve', 'FoundationStart', 'FoundationObserve', 'RefreshCatalog', 'Ready', 'Teardown')] [string] $Stage,
        [Parameter(Mandatory)] [string] $RepoRootPath,
        [Parameter(Mandatory)] [string] $ModulePath,
        [Parameter(Mandatory)] [hashtable] $TestCase,
        [Parameter(Mandatory)] [string] $TestSubscriptionIds,
        [Parameter(Mandatory)] [guid] $TenantId,
        [guid] $ClientId = [guid]::Empty,
        [Parameter(Mandatory)] [string] $RunIdentity,
        [Parameter(Mandatory)] [string] $SourceCommit,
        [string] $GitHubVariables = '{}',
        [string] $GitHubSecrets = '{}',
        [string] $KeyVaultName,
        [string] $ReceiptStorageAccountName,
        [string] $ExpectedCatalogReceiptETag,
        [string] $RecoveryRunIdentity,
        [ValidateSet('Refresh', 'UseExistingReadyVersion', 'NotRequired')] [string] $CatalogMode = 'Refresh',
        [switch] $ResumePreparation,
        [bool] $Recreate = $false,
        [bool] $AllowOwnerRecovery = $false,
        [bool] $Maintenance = $false
    )

    if (-not $Maintenance) {
        throw 'Shared Azure Local preparation is available only through the dedicated setup workflow [platform.hci.prepare.yml].'
    }
    if ($ResumePreparation -and $Stage -cne 'Ready') {
        throw 'Preparation completion can resume only the Ready stage.'
    }

    . (Join-Path $PSScriptRoot 'HciTestEnvironment.ps1')
    $subscription = Get-HciTestSubscription -ModulePath $ModulePath -TestSubscriptionIds $TestSubscriptionIds `
        -SubscriptionIndex $TestCase.subscriptionIndex -SubscriptionKey $TestCase.subscriptionKey -RepoRootPath $RepoRootPath
    if ($TestCase.environmentConcurrencyGroup -cne "avm-hci-$($subscription.key)") {
        throw 'The preparation caller did not select the canonical shared-environment lock.'
    }
    $parameters = Get-HciEnvironmentParameterMap -GitHubVariables $GitHubVariables `
        -GitHubSecrets $GitHubSecrets -KeyVaultName $KeyVaultName
    $externalImageId = $parameters.hciHostImageReferenceId
    if ($externalImageId -is [securestring]) {
        $externalImageId = ([pscredential]::new('ci', $externalImageId)).GetNetworkCredential().Password
    }
    $context = Get-HciEnvironmentContext -RepoRootPath $RepoRootPath -SubscriptionId $subscription.id -TenantId $TenantId `
        -Owner (Get-HciEnvironmentKey -Value "$RunIdentity|$ModulePath|$($TestCase.path)") -HciHostImageReferenceId $externalImageId
    if ($Stage -eq 'Begin') {
        if (-not $parameters.ContainsKey('arbLocalAdminAndDeploymentUserPass') -or $parameters['arbLocalAdminAndDeploymentUserPass'].Length -eq 0) {
            throw 'Required existing CI credential [arbLocalAdminAndDeploymentUserPass] is missing; preparation has not started.'
        }
        $null = Get-HciArbServicePrincipalParameterName -Parameters $parameters
    }
    if ($Stage -cin @('Bootstrap', 'Begin')) {
        $registration = Register-AvmProvider -Path $RepoRootPath -ModulePath $ModulePath `
            -SubscriptionId $subscription.id -SkipModuleVersionCheck -Confirm:$false
        $providers = @($registration.RegisteredProviders) + @($registration.AlreadyRegisteredProviders) |
            Select-Object -Unique
        if ($registration.Status -cne 'pass' -or $providers.Count -eq 0 -or
            $providers.Count -ne $registration.ProvidersTotal) {
            throw "Required Azure Local resource providers were not completely registered for exact module path [$ModulePath]."
        }
        $maximumProviderReadbacks = 12
        $providerReadbackIntervalSeconds = 10
        foreach ($provider in $providers) {
            $registered = $false
            $record = @()
            for ($attempt = 1; $attempt -le $maximumProviderReadbacks; $attempt++) {
                $record = @(Get-AzResourceProvider -ProviderNamespace $provider -ErrorAction Stop)
                if ($record.Count -eq 0 -or @($record | Where-Object {
                            $_.ProviderNamespace -isnot [string] -or
                            $_.ProviderNamespace -ine $provider
                        }).Count -gt 0) {
                    throw "Required provider [$provider] returned an unexpected identity during registration preflight."
                }
                $states = @($record | ForEach-Object RegistrationState)
                if ($states.Count -ne $record.Count -or @($states | Where-Object {
                            $_ -isnot [string] -or [string]::IsNullOrWhiteSpace($_)
                        }).Count -gt 0 -or @($states | Where-Object {
                            $_ -cnotin @('Registered', 'Registering', 'NotRegistered', 'Unregistered')
                        }).Count -gt 0) {
                    throw "Required provider [$provider] returned an invalid registration state during preflight."
                }
                if (@($states | Where-Object { $_ -cne 'Registered' }).Count -eq 0) {
                    $registered = $true
                    break
                }
                if ($attempt -lt $maximumProviderReadbacks) {
                    Start-Sleep -Seconds $providerReadbackIntervalSeconds
                }
            }
            if (-not $registered) {
                $lastStates = @($record | ForEach-Object { "$($_.ProviderNamespace):$($_.RegistrationState)" }) -join ', '
                throw "Required provider [$provider] did not reach Registered after $maximumProviderReadbacks exact readback checks. Last state: [$lastStates]."
            }
        }
    }
    switch ($Stage) {
        'Status' {
            return Get-HciEnvironmentStatus -Context $context -IncludeReadinessDiagnostics
        }
        'Diagnose' {
            $status = Get-HciEnvironmentStatus -Context $context
            $failure = Get-HciFoundationFailureSummary -Context $context
            $status.FoundationDiagnostic = $failure
            return $status
        }
        'DiagnoseNode' {
            if ($ClientId -eq [guid]::Empty) {
                throw 'Node diagnostics require the exact configured workflow client ID.'
            }
            return Test-HciNodeSupportDiagnostics -Context $context -ClientId $ClientId
        }
        'DiagnoseCatalog' {
            return Get-HciCatalogRefreshDiagnostic -Context $context `
                -RunIdentity $RunIdentity -StorageAccountName $ReceiptStorageAccountName
        }
        { $_ -cin @('PendingCatalogProbe', 'CleanupPendingCatalogProbe') } {
            . (Join-Path $PSScriptRoot 'Invoke-HciPendingCatalogProbe.ps1')
            return Invoke-HciPendingCatalogProbe -Context $context -LeaseState $env:HCI_LEASE_STATE `
                -LeaseOwner $env:HCI_LEASE_OWNER_HASH -LeaseGeneration $env:HCI_LEASE_GENERATION `
                -CleanupOnly:($Stage -ceq 'CleanupPendingCatalogProbe')
        }
        'RecoverCatalogReceipt' {
            return Repair-HciCatalogRefreshReceipt -Context $context -RunIdentity $RunIdentity `
                -StorageAccountName $ReceiptStorageAccountName -ExpectedETag $ExpectedCatalogReceiptETag `
                -RecoveryRunIdentity $RecoveryRunIdentity
        }
        'RecoverLease' {
            $registry = Get-HciEnvironmentRegistry -Context $context
            $oldOwner = [string] $registry.tags['avm-active-owner']
            if ($registry.tags['avm-state'] -cne 'Preparing' -or
                $oldOwner -cnotmatch '^[a-f0-9]{64}$' -or
                $registry.tags['avm-image-state'] -cne 'Ready' -or
                $registry.tags['avm-foundation-state'] -cnotin @('Running', 'Provisioned')) {
                throw 'Lease recovery requires the exact Preparing environment with Ready image and an abandoned terminal foundation or catalog state.'
            }
            $deployment = Get-HciArmResource -ResourceId $context.DeploymentResourceId -ApiVersion '2022-09-01'
            $operation = [string] $registry.tags['avm-foundation-operation']
            if ($operation -cnotmatch '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' -or
                $deployment.properties.correlationId -ine $operation) {
                throw 'Lease recovery requires the exact recorded foundation operation identity.'
            }
            $status = Get-HciEnvironmentStatus -Context $context
            if ($registry.tags['avm-foundation-state'] -ceq 'Running') {
                if ($deployment.properties.provisioningState -cne 'Failed') {
                    throw 'Lease recovery requires the recorded Running foundation deployment in terminal Failed state.'
                }
                $status.RecoveryOperation = $operation
            } else {
                if ($deployment.properties.provisioningState -cne 'Succeeded') {
                    throw 'Catalog failure recovery requires the exact foundation deployment in Succeeded state.'
                }
                $oldContext = $context.Clone()
                $oldContext.Owner = $oldOwner
                $readiness = Get-HciEnvironmentReadiness -Context $oldContext -SkipKubernetes
                $catalogResourceId = "$($readiness.Foundation.customLocationResourceId)/providers/Microsoft.HybridContainerService/kubernetesVersions/default"
                $catalog = Get-HciArmResource -ResourceId $catalogResourceId -ApiVersion '2024-01-01'
                if ($catalog.properties.provisioningState -cne 'Failed') {
                    throw 'Catalog lease recovery requires the exact current-facility Kubernetes catalog in terminal Failed state.'
                }
                $status.RecoveryOperation = $operation
                $status.RecoveryCatalogResourceId = $catalogResourceId
            }
            return $status
        }
        'Bootstrap' {
            if ($ClientId -eq [guid]::Empty) {
                throw 'Bootstrap requires the exact configured workflow client ID.'
            }
            return Initialize-HciEnvironmentBootstrap -Context $context -ClientId $ClientId `
                -StorageAccountName $ReceiptStorageAccountName -Recreate:$Recreate -Maintenance:$Maintenance
        }
        'Begin' {
            Start-HciEnvironmentPreparation -Context $context -SourceCommit $SourceCommit -RunIdentity $RunIdentity `
                -ReceiptStorageAccountName $ReceiptStorageAccountName -Recreate:$Recreate `
                -AllowOwnerRecovery:$AllowOwnerRecovery -Maintenance:$Maintenance
            return Get-HciEnvironmentStatus -Context $context
        }
        'ImageObserve' {
            Wait-HciEnvironmentImage -Context $context -SourceCommit $SourceCommit -RunIdentity $RunIdentity -ReceiptStorageAccountName $ReceiptStorageAccountName
            return Get-HciEnvironmentStatus -Context $context
        }
        'FoundationStart' {
            if (-not $parameters.builtInServicePrincipalObjectId) {
                $servicePrincipals = @(Get-AzADServicePrincipal -ApplicationId '1412d89f-b8a8-4111-b4fd-e82905cbd85d' -ErrorAction Stop)
                if ($servicePrincipals.Count -ne 1 -or -not $servicePrincipals[0].Id) {
                    throw 'The existing Azure Stack HCI resource-provider service principal could not be resolved.'
                }
                $parameters.builtInServicePrincipalObjectId = $servicePrincipals[0].Id
            }
            Start-HciEnvironmentFoundation -Context $context -Parameters $parameters
            return Get-HciEnvironmentStatus -Context $context
        }
        'FoundationObserve' {
            Wait-HciEnvironmentFoundation -Context $context
            return Get-HciEnvironmentStatus -Context $context
        }
        'RefreshCatalog' {
            return Refresh-HciEnvironmentKubernetesCatalog -Context $context `
                -RunIdentity $RunIdentity -StorageAccountName $ReceiptStorageAccountName
        }
        'Ready' {
            $registry = Get-HciEnvironmentRegistry -Context $context
            if ($ResumePreparation -and
                ($env:HCI_LEASE_STATE -cne 'leased' -or
                 $env:HCI_LEASE_OWNER_HASH -cne $context.Owner -or
                 $env:HCI_LEASE_GENERATION -cne $registry.tags['avm-generation'])) {
                throw 'Resuming readiness requires the unchanged preparation owner, generation, and held lifecycle lease.'
            }
            if ($registry.tags['avm-state'] -ceq 'Idle' -and
                [string]::IsNullOrEmpty([string] $registry.tags['avm-active-owner']) -and
                $registry.tags['avm-foundation-state'] -ceq 'Ready') {
                $capabilities = @('Image', 'Foundation')
                if ($registry.tags['avm-kubernetes-version']) { $capabilities += 'KubernetesVersion' }
                $result = Get-HciEnvironmentReadiness -Context $context -Capabilities $capabilities
            } else {
                $result = Complete-HciEnvironmentReadiness -Context $context -CatalogMode $CatalogMode
                Remove-HciClusterDeploymentAccess -Context $context
                Exit-HciEnvironment -Context $context -Maintenance:$true
            }
            $status = Get-HciEnvironmentStatus -Context $context
            $result.State = $status.State
            $result.Generation = $status.Generation
            $result.ActiveOwner = $status.ActiveOwner
            $result.ImageState = $status.ImageState
            $result.FoundationState = $status.FoundationState
            return $result
        }
        'Teardown' {
            return Stop-HciEnvironment -Context $context -Maintenance:$Maintenance
        }
    }
}
