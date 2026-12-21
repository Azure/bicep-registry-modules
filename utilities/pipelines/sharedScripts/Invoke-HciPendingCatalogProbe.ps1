function Remove-HciPendingCatalogProbeGroup {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [ValidatePattern('^[a-f0-9]{32}$')] [string] $Generation,
        [ValidateRange(1, 180)] [int] $MaxAttempts = 120,
        [ValidateRange(0, 60)] [int] $PollSeconds = 15
    )

    $registry = Get-HciEnvironmentRegistry -Context $Context -RequireOwner
    if ($registry.tags['avm-generation'] -cne $Generation -or $registry.tags['avm-state'] -cne 'Preparing') {
        throw 'Probe cleanup refused: preparation ownership or generation changed.'
    }
    $groupId = "/subscriptions/$($Context.SubscriptionId)/resourceGroups/rg-avm-ci-aks-pending-$($Generation.Substring(0, 12))"
    $group = Get-HciArmResource -ResourceId $groupId -ApiVersion '2022-09-01' -AllowNotFound
    if (-not $group) { return }
    if ($group.id -ine $groupId -or $group.location -ine $Context.Config.location -or
        $group.tags['avm-owner'] -cne $Context.Owner -or
        $group.tags['avm-purpose'] -cne 'pending-catalog-probe' -or
        $group.tags['avm-generation'] -cne $Generation) {
        throw 'Probe cleanup refused: exact resource group ownership does not match.'
    }
    $instanceId = "$groupId/providers/Microsoft.Kubernetes/connectedClusters/avm-pending-$($Generation.Substring(0, 12))/providers/Microsoft.HybridContainerService/provisionedClusterInstances/default"
    if (Get-HciArmResource -ResourceId $instanceId -ApiVersion '2024-01-01' -AllowNotFound) {
        $response = Invoke-AzRestMethod -Method DELETE -Path "${instanceId}?api-version=2024-01-01" -ErrorAction Stop
        if ($response.StatusCode -notin @(200, 202, 204)) {
            throw "Probe AKS instance cleanup returned HTTP [$($response.StatusCode)]."
        }
        $deleted = $false
        for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
            if (-not (Get-HciArmResource -ResourceId $instanceId -ApiVersion '2024-01-01' -AllowNotFound)) {
                $deleted = $true
                break
            }
            if ($attempt -lt $MaxAttempts) { Start-Sleep -Seconds $PollSeconds }
        }
        if (-not $deleted) { throw 'Probe AKS instance deletion is not verified; resource group retained.' }
    }
    $response = Invoke-AzRestMethod -Method DELETE -Path "${groupId}?api-version=2022-09-01" -ErrorAction Stop
    if ($response.StatusCode -notin @(200, 202, 204)) {
        throw "Probe cleanup returned HTTP [$($response.StatusCode)]."
    }
    for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
        if (-not (Get-HciArmResource -ResourceId $groupId -ApiVersion '2022-09-01' -AllowNotFound)) {
            Write-Information 'Isolated probe resource group deletion verified.' -InformationAction Continue
            return
        }
        if ($attempt -lt $MaxAttempts) { Start-Sleep -Seconds $PollSeconds }
    }
    throw 'Probe resource group deletion is not yet verified. Do not start another deployment.'
}

function Invoke-HciPendingCatalogProbe {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [string] $LeaseState,
        [Parameter(Mandatory)] [string] $LeaseOwner,
        [Parameter(Mandatory)] [string] $LeaseGeneration,
        [switch] $CleanupOnly,
        [ValidateRange(1, 180)] [int] $MaxAttempts = 120,
        [ValidateRange(0, 60)] [int] $PollSeconds = 30
    )

    if ($env:GITHUB_REPOSITORY -cne 'Azure/bicep-registry-modules' -or
        $env:GITHUB_REF -cne 'refs/heads/users/chirag1603/hci-pending-catalog-probe') {
        throw 'Pending catalog probes are restricted to the approved validation branch.'
    }
    $registry = Get-HciEnvironmentRegistry -Context $Context -RequireOwner
    $generation = [string] $registry.tags['avm-generation']
    if ($registry.tags['avm-state'] -cne 'Preparing' -or
        $registry.tags['avm-foundation-state'] -cne 'Provisioned' -or
        $generation -cnotmatch '^[a-f0-9]{32}$' -or
        $LeaseState -cne 'leased' -or $LeaseOwner -cne $Context.Owner -or $LeaseGeneration -cne $generation) {
        throw 'The probe requires the unchanged preparation owner, generation, and held lifecycle lease.'
    }
    $groupName = "rg-avm-ci-aks-pending-$($generation.Substring(0, 12))"
    $groupId = "/subscriptions/$($Context.SubscriptionId)/resourceGroups/$groupName"
    $deploymentId = "$groupId/providers/Microsoft.Resources/deployments/pending-catalog-probe"
    $existingGroup = Get-HciArmResource -ResourceId $groupId -ApiVersion '2022-09-01' -AllowNotFound
    if ($CleanupOnly) {
        if ($existingGroup) {
            $deployment = Get-HciArmResource -ResourceId $deploymentId -ApiVersion '2022-09-01' -AllowNotFound
            if ($deployment -and $deployment.properties.provisioningState -cnotin @('Succeeded', 'Failed', 'Canceled', 'Cancelled')) {
                throw 'Cleanup requires a terminal deployment; its operation may still be running.'
            }
            if (-not $deployment -and @(Get-AzResource -ResourceGroupName $groupName -ErrorAction Stop).Count -gt 0) {
                throw 'Resources exist without the recorded probe deployment; cleanup requires investigation.'
            }
        }
        Remove-HciPendingCatalogProbeGroup -Context $Context -Generation $generation
        return @{ CleanupVerified = $true; NormalReadinessUnchanged = $true; Generation = $generation }
    }
    if ($existingGroup) {
        throw 'The isolated probe group already exists. Inspect or clean up the recorded operation; do not resubmit.'
    }
    $readiness = Get-HciEnvironmentReadiness -Context $Context -Capabilities @('Image', 'Foundation')
    $catalogId = "$($readiness.Foundation.customLocationResourceId)/providers/Microsoft.HybridContainerService/kubernetesVersions/default"
    $catalog = Get-HciArmResource -ResourceId $catalogId -ApiVersion '2024-01-01'
    if ($catalog.properties.provisioningState -cne 'Pending') {
        throw 'This experiment requires a Pending catalog; use normal reuse validation for a terminal catalog.'
    }
    # This experiment pins the version proven by the fork; it does not change normal readiness policy.
    $version = '1.33.5'
    $minor = @($catalog.properties.values | Where-Object { $_.version -ceq '1.33' })
    if ($minor.Count -ne 1 -or $minor[0].isPreview -isnot [bool] -or $minor[0].isPreview -ne $false -or
        $minor[0].patchVersions -isnot [System.Collections.IDictionary] -or
        -not $minor[0].patchVersions.Contains($version)) {
        throw 'The fork-tested stable version is not unambiguously supported by this catalog.'
    }
    $images = @($minor[0].patchVersions[$version].readiness | Where-Object {
            $_.osType -ceq 'Linux' -and $_.osSku -ceq 'CBLMariner'
        })
    if ($images.Count -ne 1 -or $images[0].ready -isnot [bool] -or $images[0].ready -ne $true) {
        throw 'The pinned Linux/CBLMariner node image is not reported ready.'
    }
    $templatePath = Join-Path $Context.RepoRootPath 'avm' 'res' 'hybrid-container-service' 'provisioned-cluster-instance' 'main.bicep'
    $compiled = bicep build $templatePath --stdout
    if ($LASTEXITCODE -ne 0) { throw 'Cannot compile the combined-branch AKS Arc module.' }
    $template = $compiled | Out-String | ConvertFrom-Json -AsHashtable
    $keyDirectory = Join-Path ([IO.Path]::GetTempPath()) "avm-pending-probe-$([guid]::NewGuid().ToString('N'))"
    $null = New-Item -ItemType Directory -Path $keyDirectory -ErrorAction Stop
    $keyPath = Join-Path $keyDirectory 'id_rsa'
    $cleanupAllowed = $false
    try {
        & ssh-keygen -q -t rsa -b 3072 -N '' -f $keyPath
        if ($LASTEXITCODE -ne 0) { throw 'Cannot generate the temporary probe SSH key.' }
        $publicKey = (Get-Content -LiteralPath "$keyPath.pub" -Raw -ErrorAction Stop).Trim()
        if ($publicKey -cnotmatch '^ssh-rsa [A-Za-z0-9+/=]+(?: .*)?$') {
            throw 'The generated probe public key is malformed.'
        }
        $tags = @{
            'avm-owner' = $Context.Owner
            'avm-purpose' = 'pending-catalog-probe'
            'avm-generation' = $generation
        }
        $parameters = @{
            name = "avm-pending-$($generation.Substring(0, 12))"
            location = $Context.Config.location
            kubernetesVersion = $version
            customLocationResourceId = $readiness.Foundation.customLocationResourceId
            linuxProfile = @{ ssh = @{ publicKeys = @(@{ keyData = $publicKey }) } }
            cloudProviderProfile = @{
                infraNetworkProfile = @{ vnetSubnetIds = @($readiness.Foundation.logicalNetworkResourceId) }
            }
            tags = $tags
            connectClustersTags = $tags
        }
        $null = Register-HciLogMask -Value @($Context.SubscriptionId, $groupId, $groupName, $parameters.name, $publicKey,
            $readiness.Foundation.customLocationResourceId, $readiness.Foundation.logicalNetworkResourceId)
        $null = New-AzResourceGroup -Name $groupName -Location $Context.Config.location -Tag $tags -ErrorAction Stop
        $cleanupAllowed = $true
        $preview = Get-AzResourceGroupDeploymentWhatIfResult -ResourceGroupName $groupName `
            -TemplateObject $template -TemplateParameterObject $parameters -ErrorAction Stop
        if ($preview.Error -or @($preview.Changes).Count -eq 0) {
            throw 'The probe deployment preview failed or returned no changes.'
        }
        foreach ($change in $preview.Changes) {
            if (-not ([string] $change.FullyQualifiedResourceId).StartsWith("$groupId/", [StringComparison]::OrdinalIgnoreCase) -or
                [string] $change.ChangeType -cnotin @('Create', 'NoChange', 'Ignore')) {
                throw 'The probe preview would modify existing resources or leave the isolated probe group.'
            }
        }
        $armParameters = @{}
        foreach ($entry in $parameters.GetEnumerator()) { $armParameters[$entry.Key] = @{ value = $entry.Value } }
        $payload = @{ properties = @{ mode = 'Incremental'; template = $template; parameters = $armParameters } } |
            ConvertTo-Json -Depth 100 -Compress
        # Once PUT is attempted, only a verified terminal deployment permits cleanup.
        $cleanupAllowed = $false
        $submitted = Invoke-AzRestMethod -Method PUT -Path "${deploymentId}?api-version=2022-09-01" -Payload $payload -ErrorAction Stop
        if ($submitted.StatusCode -notin @(200, 201, 202)) {
            throw "Probe submission returned HTTP [$($submitted.StatusCode)]. Inspect the operation before retry or cleanup."
        }
        $operation = ConvertFrom-Json -InputObject $submitted.Content -AsHashtable -ErrorAction Stop
        $correlationId = [string] $operation.properties.correlationId
        if ($operation.id -ine $deploymentId -or $correlationId -notmatch '^[0-9a-fA-F-]{36}$') {
            throw 'Probe submission returned no verifiable deployment identity; do not resubmit.'
        }
        for ($attempt = 1; $attempt -le $MaxAttempts; $attempt++) {
            $deployment = Get-HciArmResource -ResourceId $deploymentId -ApiVersion '2022-09-01'
            if ($deployment.id -ine $deploymentId -or $deployment.properties.correlationId -ine $correlationId) {
                throw 'The probe deployment identity changed; observation stopped.'
            }
            $state = [string] $deployment.properties.provisioningState
            Write-Information "Pending catalog probe [$attempt/$MaxAttempts]: [$state]." -InformationAction Continue
            if ($state -cin @('Succeeded', 'Failed', 'Canceled', 'Cancelled')) { $cleanupAllowed = $true }
            if ($state -ceq 'Succeeded') {
                $clusterId = "$groupId/providers/Microsoft.Kubernetes/connectedClusters/$($parameters.name)"
                $instance = Get-HciArmResource -ResourceId "$clusterId/providers/Microsoft.HybridContainerService/provisionedClusterInstances/default" -ApiVersion '2024-01-01'
                $cluster = Get-HciArmResource -ResourceId $clusterId -ApiVersion '2026-05-01'
                if ($instance.properties.provisioningState -cne 'Succeeded' -or
                    $instance.properties.kubernetesVersion -cne $version -or
                    $instance.extendedLocation.name -ine $readiness.Foundation.customLocationResourceId -or
                    $cluster.properties.provisioningState -cne 'Succeeded' -or
                    $cluster.properties.connectivityStatus -cne 'Connected') {
                    throw 'ARM completed but the pinned AKS instance and connected cluster are not verified ready.'
                }
                $finalCatalog = Get-HciArmResource -ResourceId $catalogId -ApiVersion '2024-01-01'
                $cleanupAllowed = $false
                Remove-HciPendingCatalogProbeGroup -Context $Context -Generation $generation
                return @{
                    ProbeDeploymentState = $state
                    KubernetesVersion = $version
                    CatalogStateAtSubmission = 'Pending'
                    CatalogStateAtCompletion = $finalCatalog.properties.provisioningState
                    NormalReadinessUnchanged = $true
                    Generation = $generation
                    CleanupVerified = $true
                }
            }
            if ($cleanupAllowed) {
                throw "Probe deployment entered [$state]: $($deployment.properties['error'] | ConvertTo-Json -Depth 20 -Compress)."
            }
            if ($state -cnotin @('Accepted', 'Running', 'Creating', 'Updating')) {
                throw "Unknown probe deployment state [$state]; do not resubmit."
            }
            if ($attempt -lt $MaxAttempts) { Start-Sleep -Seconds $PollSeconds }
        }
        throw 'Probe observation timed out. Operation may still be running; resources and lease retained. Do not resubmit.'
    } finally {
        try {
            if ($cleanupAllowed) { Remove-HciPendingCatalogProbeGroup -Context $Context -Generation $generation }
        } finally {
            foreach ($path in @($keyPath, "$keyPath.pub")) {
                if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force -ErrorAction Stop }
            }
            Remove-Item -LiteralPath $keyDirectory -ErrorAction Stop
        }
    }
}
