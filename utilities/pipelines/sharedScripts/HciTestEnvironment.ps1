. (Join-Path $PSScriptRoot 'HciImageReceipt.ps1')

function Get-HciEnvironmentKey {
    [CmdletBinding()]
    param ([Parameter(Mandatory)] [string] $Value)

    [Convert]::ToHexString([System.Security.Cryptography.SHA256]::HashData(
            [System.Text.Encoding]::UTF8.GetBytes($Value)
        )).ToLowerInvariant()
}

function Get-HciEnvironmentParameterMap {
    [CmdletBinding()]
    param (
        [string] $GitHubVariables = '{}',
        [string] $GitHubSecrets = '{}',
        [string] $KeyVaultName
    )

    . (Join-Path $PSScriptRoot 'Get-CIParameterMap.ps1')
    $definitions = @{
        arbLocalAdminAndDeploymentUserPass   = @{ type = 'secureString' }
        arbDeploymentAppId                  = @{ type = 'secureString' }
        arbDeploymentSPObjectId              = @{ type = 'secureString' }
        arbDeploymentServicePrincipalSecret = @{ type = 'secureString' }
        hciHostImageReferenceId              = @{ type = 'secureString' }
        builtInServicePrincipalObjectId     = @{ type = 'string' }
    }
    Get-CIParameterMap -TemplateParameters $definitions -GitHubVariables $GitHubVariables -GitHubSecrets $GitHubSecrets -KeyVaultName $KeyVaultName
}

function Get-HciArbServicePrincipalParameterName {
    # Azure Local 2411.3 and earlier need all three resource-bridge service principal values; later releases need none.
    [CmdletBinding()]
    param ([Parameter(Mandatory)] [hashtable] $Parameters)

    $names = @('arbDeploymentAppId', 'arbDeploymentSPObjectId', 'arbDeploymentServicePrincipalSecret')
    $supplied = @($names | Where-Object { $Parameters.ContainsKey($_) -and $null -ne $Parameters[$_] -and $Parameters[$_].Length -gt 0 })
    if ($supplied.Count -notin @(0, $names.Count)) {
        throw "Supply all three resource-bridge service principal parameters [$($names -join ', ')] or none of them. Nothing was started or submitted."
    }
    return $supplied
}

function Register-HciLogMask {
    # GitHub masks a secret only as its whole value, so each identifier inside a secret is registered on its own.
    [CmdletBinding()]
    param (
        [string[]] $Value = @(),
        [string] $AdditionalMasks
    )

    $entries = @($Value) + @(([string] $AdditionalMasks) -split '[\r\n;]')
    foreach ($entry in $entries) {
        if ([string]::IsNullOrWhiteSpace($entry)) { continue }
        $text = $entry.Trim()
        if ($text.Length -lt 4) {
            throw 'Every log mask entry must have at least 4 characters; shorter entries would hide unrelated log text.'
        }
        @($text, $text.ToLowerInvariant(), $text.ToUpperInvariant()) | Select-Object -Unique |
            ForEach-Object { Write-Output "::add-mask::$_" }
    }
}

function Get-HciTestSubscription {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [string] $ModulePath,
        [Parameter(Mandatory)] [string] $TestSubscriptionIds,
        [Parameter(Mandatory)] [int] $SubscriptionIndex,
        [Parameter(Mandatory)] [string] $SubscriptionKey,
        [Parameter(Mandatory)] [string] $RepoRootPath
    )

    . (Join-Path $PSScriptRoot 'Get-TestSubscriptionList.ps1')
    $selected = @(Get-TestSubscriptionList -TestSubscriptionIds $TestSubscriptionIds -ModulePath $ModulePath -RepoRootPath $RepoRootPath |
        Where-Object { $_.index -eq $SubscriptionIndex })
    if ($selected.Count -ne 1 -or $selected[0].key -cne $SubscriptionKey -or $selected[0].tag -cne 'Azure Local') {
        throw 'The pinned Azure Local subscription no longer belongs to the required reserved pool.'
    }
    return $selected[0]
}

function Get-HciEnvironmentContext {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [string] $RepoRootPath,
        [Parameter(Mandatory)] [guid] $SubscriptionId,
        [Parameter(Mandatory)] [guid] $TenantId,
        [Parameter(Mandatory)] [ValidatePattern('^[a-f0-9]{64}$')] [string] $Owner,
        [string] $HciHostImageReferenceId
    )

    if ($SubscriptionId -eq [guid]::Empty -or $TenantId -eq [guid]::Empty) {
        throw 'Explicit nonempty tenant and reserved subscription identities are required.'
    }
    $azureContext = Get-AzContext -ErrorAction Stop
    if ($null -eq $azureContext -or [guid] $azureContext.Subscription.Id -ne $SubscriptionId -or
        [guid] $azureContext.Tenant.Id -ne $TenantId -or $azureContext.Environment.Name -cne 'AzureCloud') {
        throw 'The authenticated Azure context does not match the reserved environment tenant, subscription and cloud.'
    }
    $assetRoot = Join-Path $RepoRootPath 'utilities' 'e2e-template-assets' 'module-specific' 'azure-stack-hci'
    $configText = Get-Content -LiteralPath (Join-Path $assetRoot 'environment.json') -Raw -ErrorAction Stop
    $config = ConvertFrom-Json -InputObject $configText -AsHashtable -ErrorAction Stop
    if ($config.version -cne '1' -or $config.location -cne 'australiaeast' -or
        $config.imageVersion -cnotmatch '^\d+\.\d+\.\d+$' -or
        $config.imageTimeoutMinutes -ne 570 -or $config.foundationTimeoutMinutes -ne 660) {
        throw 'Unsupported Azure Local environment contract.'
    }
    $payloadUri = $null
    if ($config.hciVhdxDownloadUri -isnot [string] -or
        -not [uri]::TryCreate($config.hciVhdxDownloadUri, [UriKind]::Absolute, [ref] $payloadUri) -or
        $payloadUri.Scheme -cne 'https' -or $payloadUri.UserInfo -or $payloadUri.Query -or $payloadUri.Fragment -or
        $config.hciVhdxSha256 -isnot [string] -or $config.hciVhdxSha256 -cnotmatch '\A[0-9a-fA-F]{64}\z') {
        throw 'The Azure Local payload contract requires a public HTTPS URI and a pinned SHA256 digest.'
    }
    $groupNames = @($config.controlResourceGroupName, $config.foundationResourceGroupName, $config.imageResourceGroupName, $config.stagingResourceGroupName)
    if (($groupNames | Sort-Object -Unique).Count -ne 4 -or
        @($groupNames | Where-Object { $_ -isnot [string] -or $_ -cnotmatch '^rg-avm-ci-azure-local-[a-z-]+$' }).Count -gt 0) {
        throw 'The environment must have four distinct, explicitly named CI-owned resource groups.'
    }
    foreach ($name in @('galleryName', 'imageDefinitionName', 'imageTemplateName', 'imageBuilderIdentityName', 'clusterName', 'customLocationName', 'logicalNetworkName', 'deploymentName')) {
        if ($config[$name] -isnot [string] -or $config[$name] -cnotmatch '^[a-z][a-z0-9-]{0,63}$') {
            throw "Invalid explicit environment name [$name]."
        }
    }
    # Azure Local registers the cluster under its Active Directory name, so the Azure resource must use that same name.
    if ($config.clusterName.Length -gt 15) {
        throw 'The cluster name must be at most 15 characters: Azure Local registers the cluster under its Active Directory name.'
    }
    $subscriptionRoot = "/subscriptions/$($SubscriptionId.ToString('D'))"
    $groupIds = @{}
    foreach ($kind in @('control', 'foundation', 'image', 'staging')) {
        $name = $kind -eq 'staging' ? $config.stagingResourceGroupName : $config["${kind}ResourceGroupName"]
        $groupIds[$kind] = "$subscriptionRoot/resourceGroups/$name"
    }
    $ownedImageId = "$($groupIds.image)/providers/Microsoft.Compute/galleries/$($config.galleryName)/images/$($config.imageDefinitionName)/versions/$($config.imageVersion)"
    $externalImage = -not [string]::IsNullOrEmpty($HciHostImageReferenceId)
    $imageId = $externalImage ? $HciHostImageReferenceId : $ownedImageId
    if ($imageId -notmatch '^/subscriptions/[0-9a-f-]{36}/resourceGroups/[a-z0-9_.()-]+/providers/Microsoft\.Compute/galleries/[a-z0-9_.-]+/images/[a-z0-9_.-]+/versions/\d+\.\d+\.\d+$') {
        throw 'The host image must be an immutable Azure Compute Gallery image-version resource ID.'
    }
    $imageSubscriptionId = [guid]::Empty
    if (-not [guid]::TryParse(($imageId -split '/')[2], [ref] $imageSubscriptionId) -or $imageSubscriptionId -eq [guid]::Empty) {
        throw 'The host image resource ID must contain a valid, nonempty subscription identity.'
    }
    if ($externalImage -and @(@($groupIds.control, $groupIds.foundation) | Where-Object {
                $imageId.StartsWith("$_/", [StringComparison]::OrdinalIgnoreCase)
            }).Count -gt 0) {
        throw 'An external read-only image cannot be inside the control or foundation resource group registered for environment recreation.'
    }
    $ownedKinds = $externalImage ? @('foundation') : @('foundation', 'image', 'staging')
    $ownedNames = @($ownedKinds | ForEach-Object { ($groupIds[$_] -split '/')[-1] })
    $tags = @{
        lifecycle           = 'tenant-persistent'
        'avm-owner'         = 'Azure/bicep-registry-modules'
        'avm-environment'   = 'azure-local'
        'avm-version'       = $config.version
        'avm-contract'      = Get-HciEnvironmentKey -Value ($config | ConvertTo-Json -Depth 5 -Compress)
        'avm-tenant'        = $TenantId.ToString('D')
        'avm-subscription'  = $SubscriptionId.ToString('D')
        'avm-owned-groups'  = $ownedNames -join ';'
        'avm-image-key'     = Get-HciEnvironmentKey -Value $imageId.ToLowerInvariant()
        'avm-image-external' = $externalImage.ToString()
    }
    return @{
        Config                  = $config
        AssetRoot               = $assetRoot
        RepoRootPath            = $RepoRootPath
        SubscriptionId          = $SubscriptionId.ToString('D')
        TenantId                = $TenantId.ToString('D')
        Owner                   = $Owner
        Tags                    = $tags
        GroupIds                = $groupIds
        OwnedGroupIds           = @($ownedKinds | ForEach-Object { $groupIds[$_] })
        ExternalImage           = $externalImage
        ImageVersionResourceId  = $imageId
        ImageTemplateResourceId = "$($groupIds.image)/providers/Microsoft.VirtualMachineImages/imageTemplates/$($config.imageTemplateName)"
        DeploymentResourceId    = "$($groupIds.foundation)/providers/Microsoft.Resources/deployments/$($config.deploymentName)"
    }
}

function Get-HciArmResource {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [string] $ResourceId,
        [Parameter(Mandatory)] [string] $ApiVersion,
        [string] $Expand,
        [switch] $AllowNotFound
    )

    $path = "${ResourceId}?api-version=$ApiVersion"
    if ($Expand) { $path += "&`$expand=$Expand" }
    $response = Invoke-AzRestMethod -Method GET -Path $path -ErrorAction Stop
    $content = ConvertFrom-Json -InputObject $response.Content -AsHashtable -NoEnumerate -ErrorAction Stop
    if ($response.StatusCode -is [array] -or $content -isnot [System.Collections.IDictionary]) {
        throw "Cannot verify Azure Local resource [$ResourceId]: malformed ARM response."
    }
    if ($content['tags'] -is [System.Collections.IDictionary]) {
        foreach ($name in @($content.tags.Keys)) {
            if ($content.tags[$name] -is [datetime] -or $content.tags[$name] -is [datetimeoffset]) {
                $content.tags[$name] = ([datetimeoffset] $content.tags[$name]).ToUniversalTime().ToString('o')
            }
        }
    }
    $notFoundCodes = if ($ResourceId -match '/resourceGroups/[^/]+$') {
        @('ResourceGroupNotFound')
    } elseif ($ResourceId -match '/providers/Microsoft\.Resources/deployments/[^/]+$') {
        @('DeploymentNotFound', 'ResourceGroupNotFound')
    } else {
        @('ResourceNotFound', 'ResourceGroupNotFound')
    }
    $armError = $content['error']
    $errorTarget = $armError -is [System.Collections.IDictionary] ? $armError['target'] : $null
    if ($AllowNotFound -and $response.StatusCode -eq 404 -and
        $armError -is [System.Collections.IDictionary] -and $armError['code'] -in $notFoundCodes -and
        ($null -eq $errorTarget -or ($errorTarget -is [string] -and ($errorTarget -eq '' -or $errorTarget -ieq $ResourceId)))) {
        return $null
    }
    if ($response.StatusCode -ne 200 -or
        $armError -or $content['id'] -isnot [string] -or $content['id'] -ine $ResourceId) {
        throw "Cannot verify Azure Local resource [$ResourceId]: HTTP [$($response.StatusCode)]."
    }
    return $content
}

function Get-HciOwnedGroup {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [string] $ResourceId,
        [switch] $AllowNotFound,
        [switch] $AllowStaleContract
    )

    if ($ResourceId -notin @($Context.GroupIds.control) + $Context.OwnedGroupIds) {
        throw 'The resource group is not in the exact environment ownership registry.'
    }
    $group = Get-HciArmResource -ResourceId $ResourceId -ApiVersion '2024-03-01' -AllowNotFound:$AllowNotFound
    if ($null -eq $group) { return $null }
    foreach ($tag in $Context.Tags.GetEnumerator()) {
        if ($AllowStaleContract -and $tag.Key -in @('avm-contract', 'avm-image-key')) {
            continue
        }
        if ($group.tags[$tag.Key] -cne $tag.Value) {
            throw "Resource group [$ResourceId] has missing or mismatched ownership/version tag [$($tag.Key)]. It will not be adopted."
        }
    }
    if ($group.location -cne $Context.Config.location -or $group.properties.provisioningState -cne 'Succeeded') {
        throw "Owned resource group [$ResourceId] is not provisioned in the registered location."
    }
    return $group
}

function Get-HciEnvironmentRegistry {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [switch] $RequireOwner,
        [switch] $AllowNotFound,
        [switch] $AllowStaleContract
    )

    $azureContext = Get-AzContext -ErrorAction Stop
    if ($null -eq $azureContext -or [guid] $azureContext.Subscription.Id -ne [guid] $Context.SubscriptionId -or
        [guid] $azureContext.Tenant.Id -ne [guid] $Context.TenantId -or $azureContext.Environment.Name -cne 'AzureCloud') {
        throw 'The Azure context changed; environment ownership cannot be used in another tenant, subscription or cloud.'
    }
    $registry = Get-HciOwnedGroup -Context $Context -ResourceId $Context.GroupIds.control `
        -AllowNotFound:$AllowNotFound -AllowStaleContract:$AllowStaleContract
    if ($null -ne $registry -and $RequireOwner -and
        ($registry.tags['avm-active-owner'] -cne $Context.Owner -or
            $registry.tags['avm-state'] -cnotin @('Preparing', 'InUse', 'Recreating', 'TearingDown'))) {
        throw 'The environment is owned by another operation or is blocked pending operator investigation.'
    }
    return $registry
}

function Set-HciEnvironmentState {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [hashtable] $Values,
        [switch] $Acquire,
        [switch] $AllowStaleContract,
        [switch] $AllowRecoveredOwner
    )

    $registry = Get-HciEnvironmentRegistry -Context $Context -RequireOwner:(-not $Acquire) `
        -AllowStaleContract:$AllowStaleContract
    if ($Acquire -and ($registry.tags['avm-state'] -cnotin @('Idle', 'Down') -or $registry.tags['avm-active-owner'])) {
        $sameDesiredOwner = $registry.tags['avm-state'] -ceq 'InUse' -and
            $Values['avm-state'] -ceq 'InUse' -and
            $registry.tags['avm-active-owner'] -ceq $Context.Owner -and
            $Values['avm-active-owner'] -ceq $Context.Owner
        if ($sameDesiredOwner) {
            foreach ($entry in $Values.GetEnumerator()) {
                if ($registry.tags[$entry.Key] -cne [string] $entry.Value) {
                    throw 'Environment ownership retry does not match the exact committed state.'
                }
            }
            return
        }
        $recoveredOwner = $AllowRecoveredOwner -and
            $registry.tags['avm-state'] -cin @('Preparing', 'Recreating', 'TearingDown') -and
            $Values['avm-state'] -ceq 'Recreating' -and
            $Values['avm-active-owner'] -ceq $Context.Owner
        if (-not $recoveredOwner) {
            throw 'The environment is not idle or down. Unfinished tests, preparation or uncertain cleanup block reuse and recreation.'
        }
    }
    if (-not $PSCmdlet.ShouldProcess($Context.GroupIds.control, 'Update the environment ownership record')) {
        throw 'The environment ownership update was not performed.'
    }
    $updatedValues = $AllowStaleContract ? $Context.Tags.Clone() : @{}
    foreach ($entry in $Values.GetEnumerator()) { $updatedValues[$entry.Key] = $entry.Value }
    $null = Update-AzTag -ResourceId $Context.GroupIds.control -Operation Merge -Tag $updatedValues -ErrorAction Stop
    $updated = Get-HciEnvironmentRegistry -Context $Context
    foreach ($entry in $updatedValues.GetEnumerator()) {
        if ($updated.tags[$entry.Key] -cne [string] $entry.Value) {
            throw 'The environment ownership record changed concurrently; no further action is safe.'
        }
    }
}

function Assert-HciImageReady {
    [CmdletBinding()]
    param ([Parameter(Mandatory)] [hashtable] $Context)

    . (Join-Path $Context.AssetRoot 'Get-HciImageVersionAvailability.ps1')
    $image = Get-HciArmResource -ResourceId $Context.ImageVersionResourceId -ApiVersion '2024-03-03' -Expand 'ReplicationStatus'
    $availability = Get-HciImageVersionAvailability -ImageVersionResource ([pscustomobject] $image) -RequiredRegions @($Context.Config.location)
    if (-not $availability.Ready) {
        throw "The immutable host image is not usable in the reserved region. $($availability.Details)"
    }
}

function Initialize-HciEnvironmentBootstrap {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [guid] $ClientId,
        [Parameter(Mandatory)] [string] $StorageAccountName,
        [bool] $Recreate = $false,
        [bool] $Maintenance = $false
    )

    if (-not $Maintenance) {
        throw 'Shared Azure Local bootstrap is available only through the dedicated setup workflow [platform.hci.prepare.yml].'
    }
    . (Join-Path $PSScriptRoot 'HciImageReceipt.ps1')
    $identity = Get-HciWorkflowIdentity -TenantId $Context.TenantId -ClientId $ClientId
    $registry = Get-HciEnvironmentRegistry -Context $Context -AllowNotFound -AllowStaleContract:$Recreate
    if ($null -eq $registry) {
        foreach ($id in $Context.OwnedGroupIds) {
            if ($null -ne (Get-HciArmResource -ResourceId $id -ApiVersion '2024-03-01' -AllowNotFound)) {
                throw "Unregistered resource group [$id] already exists. Bootstrap will not adopt it."
            }
        }
        $tags = $Context.Tags.Clone()
        $tags += @{
            'avm-active-owner' = ''
            'avm-state' = 'Down'
            'avm-generation' = [guid]::NewGuid().ToString('N')
            'avm-image-state' = 'None'
            'avm-foundation-state' = 'None'
        }
        if (-not $PSCmdlet.ShouldProcess($Context.GroupIds.control, 'Create the exact persistent Azure Local control group')) {
            throw 'The persistent control group was not created.'
        }
        $null = New-AzResourceGroup -Name $Context.Config.controlResourceGroupName `
            -Location $Context.Config.location -Tag $tags -ErrorAction Stop
    } elseif (($registry.tags['avm-state'] -cnotin @('Idle', 'Down') -or $registry.tags['avm-active-owner']) -and
        -not ($registry.tags['avm-active-owner'] -ceq $Context.Owner -and
            $registry.tags['avm-state'] -cin @('Preparing', 'Recreating', 'TearingDown')) -and
        -not ($Recreate -and $registry.tags['avm-state'] -cin @('Preparing', 'Recreating', 'TearingDown'))) {
        throw 'Bootstrap requires an idle/down environment, the exact same run resuming, or an explicit Re-create of abandoned lifecycle state.'
    }

    $store = Get-HciImageReceiptStore -Context $Context -StorageAccountName $StorageAccountName `
        -ExpectedClientId $ClientId -ExpectedPrincipalId $identity.PrincipalId -AllowNotFound -AllowIncomplete
    $deploymentName = 'avm-ci-azure-local-control-store-v1'
    $existing = @(Get-AzResourceGroupDeployment -ResourceGroupName $Context.Config.controlResourceGroupName `
            -Name $deploymentName -ErrorAction SilentlyContinue)
    if ($existing.Count -gt 1 -or ($existing.Count -eq 1 -and
            $existing[0].ProvisioningState -cnotin @('Succeeded', 'Failed', 'Canceled'))) {
        throw 'The persistent store deployment is in progress or uncertain; bootstrap will not submit another deployment.'
    }
    $compiled = bicep build (Join-Path $Context.AssetRoot 'hciImageReceiptStore.bicep') --stdout
    if ($LASTEXITCODE -ne 0) { throw 'The persistent HCI store template did not compile.' }
    $template = $compiled -join [Environment]::NewLine | ConvertFrom-Json -AsHashtable
    $parameters = @{
        storageAccountName = $StorageAccountName
        principalId = $identity.PrincipalId
        clientId = $ClientId.ToString('D')
    }
    if (-not $PSCmdlet.ShouldProcess($Context.GroupIds.control, 'Create or reconcile the exact persistent HCI receipt and lock store')) {
        throw 'The persistent HCI store was not deployed.'
    }
    $deployment = New-AzResourceGroupDeployment -ResourceGroupName $Context.Config.controlResourceGroupName `
        -Name $deploymentName -Mode Incremental -TemplateObject $template -TemplateParameterObject $parameters `
        -ErrorAction Stop
    if ($deployment.ProvisioningState -cne 'Succeeded') {
        throw 'The persistent HCI store deployment did not succeed; fixture provisioning is blocked.'
    }
    $store = Get-HciImageReceiptStore -Context $Context -StorageAccountName $StorageAccountName `
        -ExpectedClientId $ClientId -ExpectedPrincipalId $identity.PrincipalId
    if (-not $store.Complete) { throw 'The persistent HCI store remains incomplete after its exact deployment succeeded.' }
    $roleAssignmentId = $deployment.Outputs.roleAssignmentResourceId.Value
    if ($roleAssignmentId -isnot [string] -or
        $roleAssignmentId -notmatch "^$([regex]::Escape($store.ContainerResourceId))/providers/Microsoft\.Authorization/roleAssignments/[^/]+$") {
        throw 'The persistent HCI store deployment returned no verifiable container role assignment.'
    }
    $roleAssignment = Get-HciArmResource -ResourceId $roleAssignmentId -ApiVersion '2022-04-01'
    $blobContributorRoleId = "/subscriptions/$($Context.SubscriptionId)/providers/Microsoft.Authorization/roleDefinitions/ba92f5b4-2d11-453d-a403-e96b0029c9fe"
    if ($roleAssignment.properties.scope -ine $store.ContainerResourceId -or
        $roleAssignment.properties.principalId -ine $identity.PrincipalId -or
        $roleAssignment.properties.roleDefinitionId -ine $blobContributorRoleId) {
        throw 'The persistent HCI store role assignment does not grant the exact container access to the workflow identity.'
    }
    $readerRoleAssignmentId = $deployment.Outputs.readerRoleAssignmentResourceId.Value
    if ($readerRoleAssignmentId -isnot [string] -or
        $readerRoleAssignmentId -notmatch "^$([regex]::Escape($Context.GroupIds.control))/providers/Microsoft\.Authorization/roleAssignments/[^/]+$") {
        throw 'The persistent HCI store deployment returned no verifiable control-group Reader assignment.'
    }
    $readerRoleAssignment = Get-HciArmResource -ResourceId $readerRoleAssignmentId -ApiVersion '2022-04-01'
    $readerRoleId = "/subscriptions/$($Context.SubscriptionId)/providers/Microsoft.Authorization/roleDefinitions/acdd72a7-3385-48ef-bd42-f606fba81ae7"
    if ($readerRoleAssignment.properties.scope -ine $Context.GroupIds.control -or
        $readerRoleAssignment.properties.principalId -ine $identity.PrincipalId -or
        $readerRoleAssignment.properties.roleDefinitionId -ine $readerRoleId) {
        throw 'The persistent HCI store Reader assignment does not grant the exact control-group access to the workflow identity.'
    }
    $result = Get-HciEnvironmentStatus -Context $Context -AllowStaleContract:$Recreate
    $result.StorageAccountResourceId = $store.AccountResourceId
    $result.StorageContainerResourceId = $store.ContainerResourceId
    return $result
}

function Remove-HciOwnedResourceGroup {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [switch] $AllowStaleContract,
        [switch] $AllowMissing
    )

    $registry = Get-HciEnvironmentRegistry -Context $Context -RequireOwner `
        -AllowStaleContract:$AllowStaleContract
    if ($registry.tags['avm-state'] -cnotin @('Recreating', 'TearingDown') -or
        $registry.tags['avm-image-state'] -cnotin @('None', 'Ready') -or
        $registry.tags['avm-foundation-state'] -cnotin @('None', 'Provisioned', 'Ready')) {
        throw 'Unfinished or uncertain preparation blocks recreation or teardown.'
    }
    foreach ($id in $Context.OwnedGroupIds) {
        $group = Get-HciOwnedGroup -Context $Context -ResourceId $id `
            -AllowNotFound:$AllowMissing -AllowStaleContract:$AllowStaleContract
        if ($null -eq $group) { continue }
        foreach ($deployment in @(Get-AzResourceGroupDeployment -ResourceGroupName ($id -split '/')[-1] -ErrorAction Stop)) {
            if ($deployment.ProvisioningState -cnotin @('Succeeded', 'Failed', 'Canceled')) {
                throw "Resource group [$id] has an unfinished deployment; recreation is blocked."
            }
        }
    }
    if (-not $Context.ExternalImage) {
        $template = Get-HciArmResource -ResourceId $Context.ImageTemplateResourceId -ApiVersion '2025-10-01' -AllowNotFound
        $durablyUnstarted = $registry.tags['avm-image-state'] -ceq 'None' -and
            $registry.tags['avm-image-submission-state'] -ceq 'NotStarted' -and
            -not $template.properties.lastRunStatus.runState
        if ($template -and -not $durablyUnstarted -and
            $template.properties.lastRunStatus.runState -cnotin @('Succeeded', 'Failed', 'Canceled', 'Cancelled')) {
            throw 'An unfinished or unknown image build blocks recreation.'
        }
    }
    $deadline = (Get-Date).ToUniversalTime().AddMinutes(120)
    if (-not $PSCmdlet.ShouldProcess(($Context.OwnedGroupIds -join ', '), 'Remove only the registered owned environment groups')) {
        throw 'Registered environment group removal was not performed.'
    }
    foreach ($id in $Context.OwnedGroupIds) {
        if ($null -eq (Get-HciOwnedGroup -Context $Context -ResourceId $id -AllowNotFound `
                    -AllowStaleContract:$AllowStaleContract)) {
            continue
        }
        $response = Invoke-AzRestMethod -Method DELETE -Path "${id}?api-version=2024-03-01" -ErrorAction Stop
        if ($response.StatusCode -notin @(200, 202, 204)) {
            throw "Deletion of the exact registered group [$id] was not accepted."
        }
        while ($null -ne (Get-HciArmResource -ResourceId $id -ApiVersion '2024-03-01' -AllowNotFound)) {
            if ((Get-Date).ToUniversalTime() -ge $deadline) {
                throw 'Owned-group deletion is not confirmed. The environment remains blocked; no replacement was submitted.'
            }
            Start-Sleep -Seconds 30
        }
    }
}

function Resolve-HciAbandonedPreparation {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [hashtable] $Registry,
        [switch] $AllowStaleContract
    )

    $oldOwner = [string] $Registry.tags['avm-active-owner']
    if ($oldOwner -cnotmatch '^[a-f0-9]{64}$' -or $Context.Owner -ceq $oldOwner) {
        throw 'The abandoned Azure Local lifecycle owner cannot be reconciled safely.'
    }
    $staleContract = $Registry.tags['avm-contract'] -cne $Context.Tags['avm-contract'] -or
        $Registry.tags['avm-image-key'] -cne $Context.Tags['avm-image-key']
    if ($staleContract -and (
            $Registry.tags['avm-image-state'] -cnotin @('None', 'Ready') -or
            $Registry.tags['avm-foundation-state'] -cnotin @('None', 'Provisioned', 'Ready')
        )) {
        throw 'A stale contract cannot reconcile unfinished image or foundation work using new resource identities.'
    }
    $oldContext = $Context.Clone()
    $oldContext.Owner = $oldOwner

    if ($Registry.tags['avm-image-state'] -cin @('Submitting', 'Running')) {
        if ($Context.ExternalImage) {
            Assert-HciImageReady -Context $oldContext
            Set-HciEnvironmentState -Context $oldContext -Values @{
                'avm-image-state' = 'Ready'
                'avm-image-submission-state' = 'NotRequired'
            } -AllowStaleContract:$AllowStaleContract
        } else {
            $image = Get-HciArmResource -ResourceId $Context.ImageVersionResourceId -ApiVersion '2024-03-03' -AllowNotFound
            if ($null -ne $image) {
                Assert-HciImageReady -Context $oldContext
                Set-HciEnvironmentState -Context $oldContext -Values @{
                    'avm-image-state' = 'Ready'
                    'avm-image-submission-state' = 'Submitted'
                } -AllowStaleContract:$AllowStaleContract
            } else {
                $template = Get-HciArmResource -ResourceId $Context.ImageTemplateResourceId `
                    -ApiVersion '2025-10-01' -AllowNotFound
                if ($Registry.tags['avm-image-submission-state'] -ceq 'NotStarted') {
                    $runState = [string] $template.properties.lastRunStatus.runState
                    if ($runState -and $runState -cnotin @('Succeeded', 'Failed', 'Canceled', 'Cancelled')) {
                        throw 'The abandoned image operation contradicts its durable pre-submission evidence; no reconciliation was performed.'
                    }
                    Set-HciEnvironmentState -Context $oldContext -Values @{
                        'avm-image-state' = 'None'
                    } -AllowStaleContract:$AllowStaleContract
                } elseif ($null -eq $template) {
                    throw 'The abandoned image operation lacks durable pre-submission evidence; absence cannot prove that no build is in flight.'
                } else {
                    $runState = [string] $template.properties.lastRunStatus.runState
                    if ($runState -cin @('Failed', 'Canceled', 'Cancelled')) {
                        Set-HciEnvironmentState -Context $oldContext -Values @{
                            'avm-image-state' = 'None'
                        } -AllowStaleContract:$AllowStaleContract
                    } elseif ($runState -ceq 'Running') {
                        throw 'The abandoned image operation is still running; no owner takeover was performed.'
                    } elseif ($runState -ceq 'Succeeded') {
                        throw 'The abandoned image operation succeeded but its immutable version is not yet observable; retry later.'
                    } else {
                        throw 'The abandoned image operation cannot be reconciled from verified ARM state.'
                    }
                }
            }
        }
    }

    $Registry = Get-HciEnvironmentRegistry -Context $oldContext -RequireOwner `
        -AllowStaleContract:$AllowStaleContract
    if ($Registry.tags['avm-foundation-state'] -cin @('Submitting', 'Running')) {
        $deployment = Get-HciArmResource -ResourceId $Context.DeploymentResourceId `
            -ApiVersion '2022-09-01' -AllowNotFound
        if ($null -eq $deployment) {
            if ($Registry.tags['avm-foundation-state'] -ceq 'Submitting') {
                Set-HciEnvironmentState -Context $oldContext -Values @{
                    'avm-foundation-state' = 'None'
                } -AllowStaleContract:$AllowStaleContract
            } else {
                throw 'The recorded abandoned foundation operation no longer exists and cannot be reconciled.'
            }
        } else {
            $correlationId = [guid]::Empty
            $provisioningState = [string] $deployment.properties.provisioningState
            if (-not [guid]::TryParse([string] $deployment.properties.correlationId, [ref] $correlationId) -or
                $correlationId -eq [guid]::Empty) {
                throw 'The abandoned foundation deployment has no verifiable operation identity.'
            }
            $recordedOperation = [string] $Registry.tags['avm-foundation-operation']
            if ($Registry.tags['avm-foundation-state'] -ceq 'Running' -and
                (-not $recordedOperation -or $recordedOperation -ine $correlationId.ToString('D'))) {
                throw 'The abandoned foundation deployment does not match the recorded operation.'
            }
            if ($provisioningState -ceq 'Succeeded') {
                Set-HciEnvironmentState -Context $oldContext -Values @{
                    'avm-foundation-state' = 'Provisioned'
                    'avm-foundation-operation' = $correlationId.ToString('D')
                } -AllowStaleContract:$AllowStaleContract
            } elseif ($provisioningState -cin @('Failed', 'Canceled', 'Cancelled')) {
                Set-HciEnvironmentState -Context $oldContext -Values @{
                    'avm-foundation-state' = 'None'
                } -AllowStaleContract:$AllowStaleContract
            } else {
                Set-HciEnvironmentState -Context $oldContext -Values @{
                    'avm-foundation-state' = 'Running'
                    'avm-foundation-operation' = $correlationId.ToString('D')
                } -AllowStaleContract:$AllowStaleContract
                throw 'The abandoned foundation operation is still nonterminal; no owner takeover was performed.'
            }
        }
        $Registry = Get-HciEnvironmentRegistry -Context $oldContext -RequireOwner `
            -AllowStaleContract:$AllowStaleContract
    }

    return Get-HciEnvironmentRegistry -Context $oldContext -RequireOwner `
        -AllowStaleContract:$AllowStaleContract
}

function Start-HciEnvironmentPreparation {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [ValidatePattern('^[a-f0-9]{40}$')] [string] $SourceCommit,
        [string] $RunIdentity,
        [string] $ReceiptStorageAccountName,
        [bool] $Recreate = $false,
        [bool] $AllowOwnerRecovery = $false,
        [bool] $Maintenance = $false
    )

    if (-not $Maintenance) {
        throw 'Shared Azure Local provisioning is available only through the dedicated setup workflow [platform.hci.prepare.yml].'
    }
    if (-not $PSCmdlet.ShouldProcess($Context.GroupIds.control, ($Recreate ? 'Acquire and recreate the registered environment' : 'Acquire and prepare the registered environment'))) {
        throw 'Environment preparation was not performed.'
    }
    if ($Context.ExternalImage) {
        Assert-HciImageReady -Context $Context
    }
    $canResume = $false
    $resumePreSubmission = $false
    $registry = Get-HciEnvironmentRegistry -Context $Context -AllowNotFound -AllowStaleContract:$Recreate
    if ($null -eq $registry) {
        if ($Recreate) { throw 'There is no registered environment to recreate.' }
        foreach ($id in $Context.OwnedGroupIds) {
            if ($null -ne (Get-HciArmResource -ResourceId $id -ApiVersion '2024-03-01' -AllowNotFound)) {
                throw "Unregistered resource group [$id] already exists. Preparation will not adopt it."
            }
        }
        $tags = $Context.Tags.Clone()
        $tags += @{
            'avm-active-owner'     = $Context.Owner
            'avm-state'            = 'Preparing'
            'avm-generation'       = [guid]::NewGuid().ToString('N')
            'avm-image-state'      = 'None'
            'avm-image-submission-state' = 'NotStarted'
            'avm-foundation-state' = 'None'
        }
        $null = New-AzResourceGroup -Name $Context.Config.controlResourceGroupName -Location $Context.Config.location -Tag $tags -ErrorAction Stop
    } else {
        $wasDown = $registry.tags['avm-state'] -ceq 'Down'
        $staleContract = $registry.tags['avm-contract'] -cne $Context.Tags['avm-contract'] -or
            $registry.tags['avm-image-key'] -cne $Context.Tags['avm-image-key']
        if ($Recreate -and $staleContract -and (
                $registry.tags['avm-image-state'] -cnotin @('None', 'Ready') -or
                $registry.tags['avm-foundation-state'] -cnotin @('None', 'Provisioned', 'Ready')
            )) {
            throw 'A stale contract cannot reconcile unfinished image or foundation work using new resource identities.'
        }
        if ($Recreate -and $AllowOwnerRecovery -and -not $wasDown -and
            $registry.tags['avm-active-owner'] -cne $Context.Owner -and
            $registry.tags['avm-state'] -cin @('Preparing', 'Recreating', 'TearingDown')) {
            $registry = Resolve-HciAbandonedPreparation -Context $Context -Registry $registry `
                -AllowStaleContract:$Recreate
        }
        $canResume = $registry.tags['avm-active-owner'] -ceq $Context.Owner -and (
            $registry.tags['avm-state'] -ceq 'Preparing' -or
            ($Recreate -and $registry.tags['avm-state'] -ceq 'Recreating')
        )
        if (-not $wasDown -and -not $Recreate -and -not $canResume) {
            foreach ($id in $Context.OwnedGroupIds) { $null = Get-HciOwnedGroup -Context $Context -ResourceId $id }
        }
        if (-not $canResume) {
            Set-HciEnvironmentState -Context $Context -Acquire -Values @{
                'avm-active-owner' = $Context.Owner
                'avm-state'        = $Recreate -and -not $wasDown ? 'Recreating' : 'Preparing'
            } -AllowStaleContract:$Recreate -AllowRecoveredOwner:$AllowOwnerRecovery
        }
        if ($Recreate -and -not $wasDown) {
            if (-not $canResume -or $registry.tags['avm-state'] -ceq 'Recreating') {
                Remove-HciOwnedResourceGroup -Context $Context -AllowStaleContract:$true -AllowMissing
                Set-HciEnvironmentState -Context $Context -Values @{
                    'avm-state'            = 'Preparing'
                    'avm-generation'       = [guid]::NewGuid().ToString('N')
                    'avm-image-state'      = 'None'
                    'avm-image-submission-state' = 'NotStarted'
                    'avm-foundation-state' = 'None'
                } -AllowStaleContract:$true
            } elseif ($registry.tags['avm-state'] -ceq 'Preparing') {
                Set-HciEnvironmentState -Context $Context -Values @{} -AllowStaleContract:$true
            }
        } elseif ($wasDown) {
            Set-HciEnvironmentState -Context $Context -Values @{
                'avm-generation'       = [guid]::NewGuid().ToString('N')
                'avm-image-state'      = $Context.ExternalImage ? 'Ready' : 'None'
                'avm-image-submission-state' = $Context.ExternalImage ? 'NotRequired' : 'NotStarted'
                'avm-foundation-state' = 'None'
            }
        }
    }
    $registry = Get-HciEnvironmentRegistry -Context $Context -RequireOwner
    foreach ($id in $Context.OwnedGroupIds) {
        $group = Get-HciOwnedGroup -Context $Context -ResourceId $id -AllowNotFound
        if ($null -eq $group) {
            $null = New-AzResourceGroup -Name ($id -split '/')[-1] -Location $Context.Config.location -Tag $Context.Tags -ErrorAction Stop
            $null = Get-HciOwnedGroup -Context $Context -ResourceId $id
        }
    }
    if ($registry.tags['avm-image-state'] -ceq 'Ready' -or $Context.ExternalImage) {
        Assert-HciImageReady -Context $Context
        Set-HciEnvironmentState -Context $Context -Values @{
            'avm-image-state' = 'Ready'
            'avm-image-submission-state' = $Context.ExternalImage ? 'NotRequired' : 'Submitted'
        }
        return
    }
    if ($canResume -and $registry.tags['avm-image-state'] -cin @('Submitting', 'Running')) {
        if ($registry.tags['avm-image-state'] -ceq 'Submitting' -and
            $registry.tags['avm-image-submission-state'] -ceq 'NotStarted') {
            $image = Get-HciArmResource -ResourceId $Context.ImageVersionResourceId `
                -ApiVersion '2024-03-03' -AllowNotFound
            if ($null -ne $image) {
                Assert-HciImageReady -Context $Context
                Set-HciEnvironmentState -Context $Context -Values @{
                    'avm-image-state' = 'Ready'
                    'avm-image-submission-state' = 'Submitted'
                }
                return
            }
            $template = Get-HciArmResource -ResourceId $Context.ImageTemplateResourceId `
                -ApiVersion '2025-10-01' -AllowNotFound
            if ($template.properties.lastRunStatus.runState -or $template.properties.lastRunStatus.startTime) {
                throw 'The same-owner retry contradicts durable NotStarted evidence; no image request may be resubmitted.'
            }
            $resumePreSubmission = $true
        } elseif ($registry.tags['avm-image-state'] -ceq 'Running' -and
            $registry.tags['avm-image-submission-state'] -ceq 'NotStarted') {
            throw 'The same-owner Running state contradicts durable NotStarted evidence; the image operation remains blocked.'
        } else {
            return
        }
    }
    if (-not $resumePreSubmission -and $registry.tags['avm-image-state'] -cne 'None') {
        throw 'The image operation is unfinished or uncertain. A new build will not be submitted.'
    }
    if ($null -ne (Get-HciArmResource -ResourceId $Context.ImageVersionResourceId -ApiVersion '2024-03-03' -AllowNotFound)) {
        Assert-HciImageReady -Context $Context
        Set-HciEnvironmentState -Context $Context -Values @{
            'avm-image-state' = 'Ready'
            'avm-image-submission-state' = 'Submitted'
        }
        return
    }
    $deadline = if ($resumePreSubmission) {
        ConvertTo-HciImageBuildTimestamp -Value $registry.tags['avm-image-deadline']
    } else {
        ([datetimeoffset] (Get-Date)).ToUniversalTime().AddMinutes($Context.Config.imageTimeoutMinutes)
    }
    if (-not $resumePreSubmission) {
        Set-HciEnvironmentState -Context $Context -Values @{
            'avm-image-state'    = 'Submitting'
            'avm-image-deadline' = $deadline.ToString('o')
            'avm-image-submission-state' = 'NotStarted'
        }
    }
    $store = Get-HciImageReceiptContext -Context $Context -SourceCommit $SourceCommit -RunIdentity $RunIdentity -StorageAccountName $ReceiptStorageAccountName
    $pending = New-HciImageReceipt -Store $store
    $setEnvironmentState = Get-Command Set-HciEnvironmentState -CommandType Function
    $build = @{
        TemplateFile              = Join-Path $Context.AssetRoot 'hciHostGalleryBuilder.bicep'
        SubscriptionId            = $Context.SubscriptionId
        Location                  = $Context.Config.location
        BuildLocation             = $Context.Config.location
        ReplicationRegions        = @($Context.Config.location)
        ResourceGroupName         = $Context.Config.imageResourceGroupName
        StagingResourceGroupName  = $Context.Config.stagingResourceGroupName
        GalleryName               = $Context.Config.galleryName
        ImageDefinitionName       = $Context.Config.imageDefinitionName
        ImageVersion              = $Context.Config.imageVersion
        HciVhdxDownloadUri         = $Context.Config.hciVhdxDownloadUri
        HciVhdxSha256              = $Context.Config.hciVhdxSha256
        ImageTemplateName         = $Context.Config.imageTemplateName
        ImageBuilderIdentityName  = $Context.Config.imageBuilderIdentityName
        Tags                      = $Context.Tags
        CreateResourceGroup       = $false
        UseScopedContributorRole  = $true
        BuildDeadlineUtc          = $deadline
        BuildTimeoutInMinutes     = $Context.Config.imageTimeoutMinutes
        Operation                 = 'Start'
        BeforeImageSubmission     = {
            & $setEnvironmentState -Context $Context -Values @{
                'avm-image-submission-state' = 'MayBeSubmitted'
            }
        }.GetNewClosure()
    }
    $result = . (Join-Path $Context.AssetRoot 'Invoke-HciHostImageBuild.ps1') @build
    if ($result.BuildStatus -eq 'Skipped') {
        Assert-HciImageReady -Context $Context
        Set-HciEnvironmentState -Context $Context -Values @{
            'avm-image-state' = 'Ready'
            'avm-image-submission-state' = 'NotRequired'
        }
    } elseif ($result.BuildStatus -in @('Running', 'Succeeded')) {
        try {
            $accepted = Set-HciImageReceipt -Store $store -PendingETag $pending.ETag -OperationReceipt $result.OperationReceipt
            $receipt = ConvertFrom-HciPrivateJson -Value $result.OperationReceipt
            Set-HciEnvironmentState -Context $Context -Values @{
                'avm-image-state'    = 'Running'
                'avm-image-start'    = $receipt.observedRunStartTime
                'avm-image-previous' = $receipt.previousRunStartTime
                'avm-image-operation' = $receipt.operationId
                'avm-image-receipt' = $accepted.Key
                'avm-image-etag' = $accepted.ETag
                'avm-image-hash' = $accepted.Hash
                'avm-image-poll-after' = $result.PollNotBeforeUtc
                'avm-image-submission-state' = 'Submitted'
            }
            if ($result.BuildStatus -eq 'Succeeded') {
                Assert-HciImageReady -Context $Context
                Set-HciEnvironmentState -Context $Context -Values @{ 'avm-image-state' = 'Ready' }
            }
        } finally {
            $receipt = $null
            if ($result.OperationReceipt -is [securestring]) { $result.OperationReceipt.Dispose() }
        }
    } else {
        throw 'Image submission returned an unexpected result; the environment remains blocked.'
    }
}

function Wait-HciEnvironmentImage {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [ValidatePattern('^[a-f0-9]{40}$')] [string] $SourceCommit,
        [string] $RunIdentity,
        [string] $ReceiptStorageAccountName
    )

    $registry = Get-HciEnvironmentRegistry -Context $Context -RequireOwner
    if ($registry.tags['avm-image-state'] -ceq 'Ready') {
        Assert-HciImageReady -Context $Context
        return
    }
    if ($registry.tags['avm-state'] -cne 'Preparing' -or $registry.tags['avm-image-state'] -cne 'Running' -or $Context.ExternalImage) {
        throw 'There is no recorded owned image operation to observe.'
    }
    $store = Get-HciImageReceiptContext -Context $Context -SourceCommit $SourceCommit -RunIdentity $RunIdentity -StorageAccountName $ReceiptStorageAccountName
    $receipt = Get-HciImageReceipt -Store $store -Tags $registry.tags
    $build = @{
        SubscriptionId           = $Context.SubscriptionId
        Location                 = $Context.Config.location
        BuildLocation            = $Context.Config.location
        ReplicationRegions       = @($Context.Config.location)
        ResourceGroupName        = $Context.Config.imageResourceGroupName
        GalleryName              = $Context.Config.galleryName
        ImageDefinitionName      = $Context.Config.imageDefinitionName
        ImageVersion             = $Context.Config.imageVersion
        ImageTemplateName        = $Context.Config.imageTemplateName
        Operation                = 'Observe'
        OperationReceipt         = $receipt
        PollNotBeforeUtc          = $registry.tags['avm-image-poll-after']
        ObservationTimeoutInMinutes = 270
    }
    try {
        $result = . (Join-Path $Context.AssetRoot 'Invoke-HciHostImageBuild.ps1') @build
    } finally {
        $build.OperationReceipt.Dispose()
    }
    if ($result.OperationReceipt -is [securestring]) { $result.OperationReceipt.Dispose() }
    if ($result.BuildStatus -eq 'Succeeded') {
        Assert-HciImageReady -Context $Context
        Set-HciEnvironmentState -Context $Context -Values @{ 'avm-image-state' = 'Ready' }
    } elseif ($result.BuildStatus -ne 'Running') {
        throw 'Image observation returned an unexpected result; the environment remains blocked.'
    } else {
        Set-HciEnvironmentState -Context $Context -Values @{ 'avm-image-poll-after' = $result.PollNotBeforeUtc }
    }
}

function Start-HciEnvironmentFoundation {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [hashtable] $Parameters,
        [bool] $ImageOnly = $false
    )

    $registry = Get-HciEnvironmentRegistry -Context $Context -RequireOwner
    if ($registry.tags['avm-state'] -cne 'Preparing' -or $registry.tags['avm-image-state'] -cne 'Ready') {
        throw 'Foundation preparation requires a completed, recorded image operation.'
    }
    Assert-HciImageReady -Context $Context
    if ($ImageOnly -or $registry.tags['avm-foundation-state'] -cin @('Provisioned', 'Ready')) { return }
    if ($registry.tags['avm-foundation-state'] -cne 'None') {
        throw 'The original foundation operation is unfinished or uncertain; it will not be resubmitted.'
    }
    $null = Get-HciOwnedGroup -Context $Context -ResourceId $Context.GroupIds.foundation
    if (Get-HciArmResource -ResourceId $Context.DeploymentResourceId -ApiVersion '2022-09-01' -AllowNotFound) {
        throw 'An unrecorded foundation deployment already exists; it will not be adopted or overwritten.'
    }
    $requiredNames = @('arbLocalAdminAndDeploymentUserPass', 'builtInServicePrincipalObjectId')
    foreach ($name in $requiredNames) {
        if (-not $Parameters.ContainsKey($name) -or $null -eq $Parameters[$name] -or $Parameters[$name].Length -eq 0) {
            throw "Required existing CI identity/credential parameter [$name] is missing. No foundation deployment was submitted."
        }
    }
    $submittedNames = $requiredNames + @(Get-HciArbServicePrincipalParameterName -Parameters $Parameters)
    $compiled = bicep build (Join-Path $Context.AssetRoot 'foundation.bicep') --stdout
    if ($LASTEXITCODE -ne 0) { throw 'The Azure Local foundation did not compile.' }
    $template = $compiled -join [Environment]::NewLine | ConvertFrom-Json -AsHashtable
    $values = @{
        location                = $Context.Config.location
        tags                    = $Context.Tags
        clusterName             = $Context.Config.clusterName
        customLocationName      = $Context.Config.customLocationName
        logicalNetworkName      = $Context.Config.logicalNetworkName
        generation              = $registry.tags['avm-generation']
        hciHostImageReferenceId  = $Context.ImageVersionResourceId
    }
    foreach ($name in $submittedNames) {
        $value = $Parameters[$name]
        $values[$name] = $value -is [securestring] ? ([pscredential]::new('ci', $value)).GetNetworkCredential().Password : $value
    }
    $armParameters = @{}
    foreach ($entry in $values.GetEnumerator()) { $armParameters[$entry.Key] = @{ value = $entry.Value } }
    $payload = @{ properties = @{ mode = 'Incremental'; template = $template; parameters = $armParameters } } | ConvertTo-Json -Depth 100 -Compress
    if (-not $PSCmdlet.ShouldProcess($Context.DeploymentResourceId, 'Submit the registered foundation deployment once')) {
        throw 'Foundation submission was not performed.'
    }
    Set-HciEnvironmentState -Context $Context -Values @{
        'avm-foundation-state'    = 'Submitting'
        'avm-foundation-deadline' = ([datetimeoffset] (Get-Date)).ToUniversalTime().AddMinutes($Context.Config.foundationTimeoutMinutes).ToString('o')
    }
    $response = Invoke-AzRestMethod -Method PUT -Path "$($Context.DeploymentResourceId)?api-version=2022-09-01" -Payload $payload -ErrorAction Stop
    if ($response.StatusCode -notin @(200, 201, 202)) {
        throw 'Foundation submission was not confirmed. Its outcome is uncertain; no replacement will be submitted.'
    }
    $submitted = ConvertFrom-Json -InputObject $response.Content -AsHashtable -ErrorAction Stop
    $correlationId = [guid]::Empty
    if ($submitted.id -ine $Context.DeploymentResourceId -or
        -not [guid]::TryParse([string] $submitted.properties.correlationId, [ref] $correlationId) -or $correlationId -eq [guid]::Empty) {
        throw 'The foundation submission returned no verifiable operation identity; the environment remains blocked.'
    }
    $deployment = Get-HciArmResource -ResourceId $Context.DeploymentResourceId -ApiVersion '2022-09-01'
    if ($deployment.properties.correlationId -ine $correlationId.ToString('D')) {
        throw 'The foundation operation changed after submission; the environment remains blocked.'
    }
    Set-HciEnvironmentState -Context $Context -Values @{
        'avm-foundation-state'     = 'Running'
        'avm-foundation-operation' = $correlationId.ToString('D')
    }
}

function Get-HciFoundationFailureSummary {
    [CmdletBinding()]
    param ([Parameter(Mandatory)] [hashtable] $Context)

    $registry = Get-HciEnvironmentRegistry -Context $Context
    if ($null -eq $registry -or -not $registry.tags['avm-foundation-operation']) {
        throw 'The environment has no recorded foundation operation to diagnose.'
    }
    $deployment = Get-HciArmResource -ResourceId $Context.DeploymentResourceId -ApiVersion '2022-09-01'
    if ($deployment.properties.correlationId -ine $registry.tags['avm-foundation-operation']) {
        throw 'The recorded foundation deployment was replaced; diagnostics cannot continue.'
    }
    . (Join-Path $Context.RepoRootPath 'utilities' 'pipelines' 'sharedScripts' 'Get-DeploymentOperationAtScope.ps1')
    $operations = @(Get-DeploymentOperationAtScope -Scope resourcegroup `
            -Name $Context.Config.deploymentName -SubscriptionId $Context.SubscriptionId `
            -ResourceGroupName $Context.Config.foundationResourceGroupName -IncludeAllOperations)
    $failed = @(
        foreach ($operation in $operations) {
            if ($operation.provisioningState -cne 'Failed') { continue }
            $codes = [System.Collections.Generic.List[string]]::new()
            $pending = [System.Collections.Generic.Stack[object]]::new()
            $pending.Push($operation.statusMessage)
            while ($pending.Count -gt 0) {
                $value = $pending.Pop()
                if ($null -eq $value) { continue }
                if ($value -is [System.Collections.IDictionary]) {
                    if ($value['code'] -is [string] -and $value['code'] -and -not $codes.Contains($value['code'])) {
                        $codes.Add($value['code'])
                    }
                    foreach ($child in $value.Values) { $pending.Push($child) }
                } elseif ($value -is [System.Management.Automation.PSCustomObject]) {
                    foreach ($property in $value.PSObject.Properties) {
                        if ($property.Name -ceq 'code' -and $property.Value -is [string] -and
                            $property.Value -and -not $codes.Contains($property.Value)) {
                            $codes.Add($property.Value)
                        } else {
                            $pending.Push($property.Value)
                        }
                    }
                } elseif ($value -is [System.Collections.IEnumerable] -and $value -isnot [string]) {
                    foreach ($child in $value) { $pending.Push($child) }
                }
            }
            [ordered]@{
                resourceType = [string] $operation.targetResource.resourceType
                resourceName = [string] $operation.targetResource.resourceName
                statusCode = [string] $operation.statusCode
                errorCodes = @($codes)
            }
        }
    )
    return [ordered]@{
        deploymentState = [string] $deployment.properties.provisioningState
        correlationId = [string] $deployment.properties.correlationId
        failures = @($failed)
    }
}

function Wait-HciEnvironmentFoundation {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [bool] $ImageOnly = $false
    )

    $registry = Get-HciEnvironmentRegistry -Context $Context -RequireOwner
    if ($ImageOnly -or $registry.tags['avm-foundation-state'] -cin @('Provisioned', 'Ready')) { return }
    if ($registry.tags['avm-state'] -cne 'Preparing' -or $registry.tags['avm-foundation-state'] -cne 'Running') {
        throw 'There is no recorded foundation operation to observe.'
    }
    . (Join-Path $Context.RepoRootPath 'utilities' 'pipelines' 'e2eValidation' 'resourceDeployment' 'New-TemplateDeployment.ps1')
    $overallDeadline = [datetimeoffset]::Parse($registry.tags['avm-foundation-deadline'])
    $windowDeadline = ([datetimeoffset] (Get-Date)).AddMinutes(270)
    if ($overallDeadline -lt $windowDeadline) { $windowDeadline = $overallDeadline }
    $inputObject = @{
        DeploymentScope       = 'resourcegroup'
        DeploymentName        = $Context.Config.deploymentName
        SubscriptionId        = $Context.SubscriptionId
        ResourceGroupName     = $Context.Config.foundationResourceGroupName
        ExpectedDeploymentId  = $Context.DeploymentResourceId
        ExpectedCorrelationId = $registry.tags['avm-foundation-operation']
        RecoveryDeadlineUtc   = $windowDeadline.UtcDateTime
    }
    $before = Get-HciArmResource -ResourceId $Context.DeploymentResourceId -ApiVersion '2022-09-01'
    if ($before.properties.correlationId -ine $registry.tags['avm-foundation-operation']) {
        throw 'The foundation operation was replaced; observation cannot continue.'
    }
    try {
        $result = Wait-TemplateDeployment @inputObject
    } catch [System.TimeoutException] {
        if ($_.Exception.Data.Contains('ReadErrorRecord') -or [datetimeoffset] (Get-Date) -ge $overallDeadline) { throw }
        Write-Information 'The foundation is still pending; the next preparation job observes the same recorded operation.' -InformationAction Continue
        return
    }
    if ($result.ProvisioningState -cne 'Succeeded' -or $result.CorrelationId -ine $registry.tags['avm-foundation-operation']) {
        $failureSummary = 'unavailable'
        try {
            $failure = Get-HciFoundationFailureSummary -Context $Context
            $failureSummary = $failure.failures.Count -gt 0 ?
                ($failure.failures | ConvertTo-Json -Depth 5 -Compress) : 'no failed operation'
        } catch {
            Write-Warning "Failed to read the exact foundation operation failure summary ($($_.Exception.GetType().Name))."
        }
        throw "The recorded foundation operation did not succeed [$failureSummary]; no replacement or automatic destruction will occur."
    }
    Set-HciEnvironmentState -Context $Context -Values @{ 'avm-foundation-state' = 'Provisioned' }
}

function Get-HciModuleReadinessCapabilities {
    [CmdletBinding()]
    param ([Parameter(Mandatory)] [string] $ModulePath)

    $requirements = @{
        'avm/res/azure-stack-hci/cluster' = @('Image')
        'avm/res/hybrid-container-service/provisioned-cluster-instance' = @('Image', 'Foundation', 'KubernetesVersion')
    }
    if ($requirements.ContainsKey($ModulePath)) {
        return $requirements[$ModulePath]
    }
    return @('Image', 'Foundation')
}

function Get-HciKubernetesVersionReadiness {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [string] $CustomLocationResourceId,
        [version] $KubernetesVersion = '0.0.0',
        [ValidateSet('Refresh', 'UseExistingReadyVersion')] [string] $CatalogMode = 'Refresh'
    )

    . (Join-Path $Context.AssetRoot 'Initialize-KubernetesVersionReadiness.ps1') `
        -CustomLocationResourceId $CustomLocationResourceId -KubernetesVersion $KubernetesVersion -InspectOnly -RequireStableVersion
    if ($CatalogMode -ceq 'Refresh' -and $DeploymentScriptOutputs.catalogState -cne 'Succeeded') {
        throw 'Kubernetes catalog refresh has not succeeded; existing-version reuse must be explicitly selected during preparation.'
    }
    if ($DeploymentScriptOutputs.reportedReady -cne $true) {
        throw "Kubernetes version [$($DeploymentScriptOutputs.reportedVersion)] is not ready for Linux/CBLMariner."
    }
    if ($DeploymentScriptOutputs.catalogState -ceq 'Failed') {
        Write-Warning 'Using a reported-ready Linux/CBLMariner version from a Failed catalog under the explicit reuse policy; the catalog failure is not repaired.'
    }
    return @{
        Version = $DeploymentScriptOutputs.reportedVersion
        CatalogState = $DeploymentScriptOutputs.catalogState
    }
}

function Get-HciEnvironmentReadiness {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [bool] $ImageOnly = $false,
        [switch] $SkipKubernetes,
        [ValidateSet('Image', 'Foundation', 'KubernetesVersion')]
        [string[]] $Capabilities = @('Image', 'Foundation', 'KubernetesVersion')
    )

    if ($PSBoundParameters.ContainsKey('Capabilities') -and ($ImageOnly -or $SkipKubernetes)) {
        throw 'Explicit readiness capabilities cannot be combined with legacy image-only or diagnostic switches.'
    }
    if ($ImageOnly) { $Capabilities = @('Image') }
    elseif ($SkipKubernetes) { $Capabilities = @('Image', 'Foundation') }
    if ('Image' -cnotin $Capabilities -or
        ('KubernetesVersion' -cin $Capabilities -and 'Foundation' -cnotin $Capabilities)) {
        throw 'Readiness capabilities require Image, and KubernetesVersion also requires Foundation.'
    }
    $registry = Get-HciEnvironmentRegistry -Context $Context
    if ($registry.tags['avm-state'] -cne 'Idle' -or $registry.tags['avm-active-owner']) {
        $registry = Get-HciEnvironmentRegistry -Context $Context -RequireOwner
    }
    if ($registry.tags['avm-image-state'] -cne 'Ready') { throw 'The image is not ready.' }
    Assert-HciImageReady -Context $Context
    foreach ($id in $Context.OwnedGroupIds) { $null = Get-HciOwnedGroup -Context $Context -ResourceId $id }
    $result = @{
        ImageVersionResourceId = $Context.ImageVersionResourceId
        ExternalImage          = $Context.ExternalImage
        OwnedResourceIds       = @($Context.GroupIds.control) + $Context.OwnedGroupIds
        Foundation             = $null
        ExtensionVersions      = @()
        CatalogMode            = $registry.tags['avm-kubernetes-mode'] ?? 'Refresh'
    }
    if ('Foundation' -cnotin $Capabilities) { return $result }
    if ($registry.tags['avm-foundation-state'] -cnotin @('Provisioned', 'Ready')) {
        throw 'The foundation is not provisioned; test consumers are blocked.'
    }
    $deployment = Get-HciArmResource -ResourceId $Context.DeploymentResourceId -ApiVersion '2022-09-01'
    if ($deployment.properties.provisioningState -cne 'Succeeded' -or
        $deployment.properties.correlationId -ine $registry.tags['avm-foundation-operation']) {
        throw 'The exact recorded foundation deployment is no longer successful.'
    }
    $foundation = $deployment.properties.outputs.environment.value
    $prefix = $Context.GroupIds.foundation
    $expected = @{
        clusterResourceId        = "$prefix/providers/Microsoft.AzureStackHCI/clusters/$($Context.Config.clusterName)"
        customLocationResourceId = "$prefix/providers/Microsoft.ExtendedLocation/customLocations/$($Context.Config.customLocationName)"
        logicalNetworkResourceId = "$prefix/providers/Microsoft.AzureStackHCI/logicalNetworks/$($Context.Config.logicalNetworkName)"
    }
    foreach ($entry in $expected.GetEnumerator()) {
        if ($foundation[$entry.Key] -ine $entry.Value) { throw "Foundation output [$($entry.Key)] does not match its registered identity." }
    }
    $cluster = Get-HciArmResource -ResourceId $expected.clusterResourceId -ApiVersion '2024-04-01'
    if ($cluster.properties.provisioningState -cne 'Succeeded' -or $cluster.properties.status -cne 'ConnectedRecently' -or
        $cluster.properties.connectivityStatus -cne 'Connected') {
        throw 'The Azure Local cluster is not provisioned and connected.'
    }
    if ($foundation.clusterNodeNames -isnot [array] -or $foundation.clusterNodeNames.Count -ne 1 -or $foundation.clusterNodeNames[0] -cne 'hcinode1') {
        throw 'The registered single-node foundation contract changed.'
    }
    $node = Get-HciArmResource -ResourceId "$prefix/providers/Microsoft.HybridCompute/machines/hcinode1" -ApiVersion '2024-07-10'
    if ($node.properties.status -cne 'Connected' -or $node.properties.provisioningState -cne 'Succeeded') {
        throw 'The Azure Local Arc node is not provisioned and connected.'
    }
    $customLocation = Get-HciArmResource -ResourceId $expected.customLocationResourceId -ApiVersion '2021-08-15'
    if ($customLocation.properties.provisioningState -cne 'Succeeded' -or
        $customLocation.properties.hostResourceId -notmatch "^$([regex]::Escape($prefix))/providers/Microsoft\.ResourceConnector/appliances/[a-z0-9_.()-]+$" -or
        -not $customLocation.properties.namespace -or @($customLocation.properties.clusterExtensionIds).Count -eq 0) {
        throw 'The custom location is not ready or does not point at an owned Arc resource bridge.'
    }
    $bridge = Get-HciArmResource -ResourceId $customLocation.properties.hostResourceId -ApiVersion '2022-10-27'
    if ($bridge.properties.provisioningState -cne 'Succeeded' -or $bridge.properties.status -cne 'Running') {
        throw 'The Arc resource bridge is not provisioned and running.'
    }
    foreach ($extensionId in $customLocation.properties.clusterExtensionIds) {
        if ($extensionId -notmatch "^$([regex]::Escape($bridge.id))/providers/Microsoft\.KubernetesConfiguration/extensions/[a-z0-9_.()-]+$") {
            throw 'A custom-location extension is outside the registered resource bridge.'
        }
        $extension = Get-HciArmResource -ResourceId $extensionId -ApiVersion '2023-05-01'
        if ($extension.properties.provisioningState -cne 'Succeeded') { throw 'A custom-location extension is not ready.' }
        $result.ExtensionVersions += [ordered] @{
            extensionType = [string] $extension.properties['extensionType']
            requestedVersion = [string] $extension.properties['version']
            currentVersion = [string] $extension.properties['currentVersion']
            provisioningState = [string] $extension.properties.provisioningState
        }
    }
    $network = Get-HciArmResource -ResourceId $expected.logicalNetworkResourceId -ApiVersion '2024-01-01'
    if ($network.properties.provisioningState -cne 'Succeeded' -or $network.extendedLocation.name -ine $expected.customLocationResourceId -or
        $network.properties.vmSwitchName -cne $foundation.vSwitchName -or
        @($network.properties.subnets | Where-Object { $_.properties.addressPrefix -ceq '172.20.0.0/24' -and $_.properties.ipAllocationMethod -ceq 'Static' }).Count -ne 1) {
        throw 'The shared Azure Local readiness network does not match the prepared topology.'
    }
    if ('KubernetesVersion' -cin $Capabilities) {
        $version = [string] $registry.tags['avm-kubernetes-version']
        if ($version -cnotmatch '^\d+\.\d+\.\d+$') { throw 'Kubernetes node-image readiness was not established.' }
        $mode = $registry.tags['avm-kubernetes-mode'] ?? 'Refresh'
        $catalog = Get-HciKubernetesVersionReadiness -Context $Context `
            -CustomLocationResourceId $expected.customLocationResourceId -KubernetesVersion $version -CatalogMode $mode
        $foundation.kubernetesVersion = $catalog.Version
    }
    $result.Foundation = $foundation
    return $result
}

function Complete-HciEnvironmentReadiness {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [ValidateSet('Refresh', 'UseExistingReadyVersion', 'NotRequired')] [string] $CatalogMode = 'Refresh'
    )

    $registry = Get-HciEnvironmentRegistry -Context $Context
    if ($registry.tags['avm-state'] -cne 'Preparing') {
        throw 'Completing readiness requires active setup ownership.'
    }
    $null = Get-HciEnvironmentRegistry -Context $Context -RequireOwner
    $result = Get-HciEnvironmentReadiness -Context $Context -Capabilities @('Image', 'Foundation')
    $version = ''
    if ($CatalogMode -ceq 'Refresh') {
        . (Join-Path $Context.AssetRoot 'Initialize-KubernetesVersionReadiness.ps1') `
            -CustomLocationResourceId $result.Foundation.customLocationResourceId
        $version = $DeploymentScriptOutputs.kubernetesVersion
    } elseif ($CatalogMode -ceq 'UseExistingReadyVersion') {
        $catalog = Get-HciKubernetesVersionReadiness -Context $Context `
            -CustomLocationResourceId $result.Foundation.customLocationResourceId -CatalogMode $CatalogMode
        $version = $catalog.Version
    }
    if ($CatalogMode -cne 'NotRequired' -and $version -cnotmatch '^\d+\.\d+\.\d+$') {
        throw 'Preparation did not establish an exact ready Kubernetes version.'
    }
    Set-HciEnvironmentState -Context $Context -Values @{
        'avm-foundation-state' = 'Ready'
        'avm-kubernetes-mode' = $CatalogMode
        'avm-kubernetes-version' = $version
    }
    if ($version) { $result.Foundation.kubernetesVersion = $version }
    $result.CatalogMode = $CatalogMode
    return $result
}

function Get-HciKubernetesCatalogOperationIdentity {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [securestring] $OperationUri,
        [Parameter(Mandatory)] [guid] $SubscriptionId,
        [Parameter(Mandatory)] [string] $Location
    )

    try {
        $plain = [pscredential]::new('operation', $OperationUri).GetNetworkCredential().Password
        $uri = $null
        $prefix = "/providers/Microsoft.HybridContainerService/locations/$Location/operationStatuses/"
        $pathPattern = "^(?:/subscriptions/$SubscriptionId)?$([regex]::Escape($prefix))(?<id>[0-9a-fA-F-]{36})(?<routing>\*[0-9a-fA-F]+)?$"
        if (-not [uri]::TryCreate($plain, [UriKind]::Absolute, [ref] $uri) -or
            $uri.Scheme -cne 'https' -or $uri.Host -cne 'management.azure.com' -or $uri.Port -ne 443 -or
            $uri.UserInfo -or $uri.Fragment -or $plain -match '[\s\\]' -or
            $uri.AbsolutePath -inotmatch $pathPattern) {
            throw 'The Kubernetes catalog operation URI is outside the supported endpoint.'
        }
        $routingSuffix = [string] $Matches['routing']
        $operationId = [guid]::Empty
        if (-not [guid]::TryParse($Matches.id, [ref] $operationId) -or $operationId -eq [guid]::Empty) {
            throw 'The Kubernetes catalog operation URI has an invalid operation ID.'
        }
        $apiVersions = @()
        foreach ($part in $uri.Query.TrimStart('?').Split('&')) {
            $pair = $part.Split('=', 2)
            if ($pair.Count -eq 2 -and $pair[0] -ceq 'api-version') { $apiVersions += [uri]::UnescapeDataString($pair[1]) }
        }
        if ($apiVersions.Count -ne 1 -or $apiVersions[0] -cne '2024-01-01') {
            throw 'The Kubernetes catalog operation URI has no unique supported API version.'
        }
        return @{
            Id = $operationId.ToString('D')
            # HCS also returns provider-scoped operation URLs with an opaque routing suffix.
            # Keep that suffix in the protected URI, not in diagnostic output.
            Path = $routingSuffix ? ($uri.AbsolutePath.Substring(0, $uri.AbsolutePath.Length - $routingSuffix.Length) + '*[redacted]') : $uri.AbsolutePath
            Hash = Get-HciImageOperationHash -OperationUri $OperationUri
        }
    } finally {
        $plain = $null
        $uri = $null
        $routingSuffix = $null
    }
}

function Get-HciKubernetesCatalogOperationDiagnostic {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [int] $HttpStatus,
        [Parameter(Mandatory)] [securestring] $Body
    )

    $value = ConvertFrom-HciPrivateJson -Value $Body
    $status = [string] ($value.ContainsKey('status') ? $value.status : $value.properties.status)
    $startTime = [string] ($value.ContainsKey('startTime') ? $value.startTime : $value.properties.startTime)
    $endTime = [string] ($value.ContainsKey('endTime') ? $value.endTime : $value.properties.endTime)
    $errors = @()
    $pending = [System.Collections.Generic.Stack[object]]::new()
    if ($value.ContainsKey('error')) { $pending.Push($value.error) }
    if ($value.properties -is [System.Collections.IDictionary] -and $value.properties.ContainsKey('error')) {
        $pending.Push($value.properties.error)
    }
    while ($pending.Count -gt 0) {
        $error = $pending.Pop()
        if ($error -isnot [System.Collections.IDictionary]) { continue }
        $message = [string] $error.message
        $message = [regex]::Replace($message, '(?i)https?://[^\s"'']+', '[redacted-uri]')
        $message = [regex]::Replace($message, '(?i)(?:[?&]|^)(?:t|c|s|h)=[^&\s]+', '[redacted-query]')
        if ($message.Length -gt 1024) { $message = $message.Substring(0, 1024) }
        $errors += [ordered] @{
            code = [string] $error.code
            message = $message
        }
        foreach ($child in @($error.details)) {
            if ($child -is [System.Collections.IDictionary]) { $pending.Push($child) }
        }
    }
    return [ordered] @{
        httpStatus = $HttpStatus
        status = $status
        startTime = $startTime
        endTime = $endTime
        errors = $errors
    }
}

function Get-HciCatalogRefreshReceiptOperationUri {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Receipt,
        [Parameter(Mandatory)] [hashtable] $Context
    )

    $record = $null
    try {
        $record = ConvertFrom-HciPrivateJson -Value $Receipt.Record
        $operationUri = ConvertTo-HciPrivateValue $record.operation.operationUri
        $identity = Get-HciKubernetesCatalogOperationIdentity `
            -OperationUri $operationUri -SubscriptionId $Context.SubscriptionId -Location $Context.Config.location
        if ($identity.Id -cne $record.operation.operationId -or
            $identity.Hash -cne $record.operation.operationUriHash) {
            throw 'The persisted catalog refresh operation does not match its identity.'
        }
        return $operationUri
    } catch {
        if ($operationUri -is [securestring]) { $operationUri.Dispose() }
        throw
    } finally {
        $record = $null
        $Receipt.Record.Dispose()
    }
}

function Get-HciCatalogRefreshSnapshot {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [string] $RunIdentity,
        [Parameter(Mandatory)] [string] $StorageAccountName
    )

    $readiness = Get-HciEnvironmentReadiness -Context $Context -SkipKubernetes
    $customLocationId = [string] $readiness.Foundation.customLocationResourceId
    $catalogId = "$customLocationId/providers/Microsoft.HybridContainerService/kubernetesVersions/default"
    $store = Get-HciCatalogRefreshReceiptContext -Context $Context -RunIdentity $RunIdentity `
        -StorageAccountName $StorageAccountName -CatalogResourceId $catalogId
    $catalog = Get-HciArmResource -ResourceId $catalogId -ApiVersion '2024-01-01'
    if ($catalog.id -ine $catalogId -or $catalog.extendedLocation.type -cne 'CustomLocation' -or
        $catalog.extendedLocation.name -ine $customLocationId) {
        throw 'Catalog diagnostics require the exact current-facility catalog.'
    }
    $receipt = $null
    try {
        $receipt = Invoke-HciImageReceiptRequest -Store $store -Operation Open
    } catch {
        if ($_.Exception.Message -cnotmatch 'HTTP 404') { throw }
    }
    return @{ Catalog = $catalog; Store = $store; Receipt = $receipt; ExtensionVersions = $readiness.ExtensionVersions }
}

function Get-HciCatalogRefreshSnapshotDiagnostic {
    [CmdletBinding()]
    param ([Parameter(Mandatory)] [hashtable] $Snapshot)

    $record = $null
    $blockers = @()
    $receiptState = 'Missing'
    $pendingTime = $null
    $catalogTime = $null
    if ($Snapshot.Catalog.systemData.lastModifiedAt) {
        $catalogTime = ConvertTo-HciImageBuildTimestamp -Value $Snapshot.Catalog.systemData.lastModifiedAt
    }
    if ($null -ne $Snapshot.Receipt) {
        $record = ConvertFrom-HciPrivateJson -Value $Snapshot.Receipt.Body
        Assert-HciCatalogRefreshReceiptRecord -Record $record -Binding $Snapshot.Store.Binding
        $receiptState = [string] $record.state
        if ($Snapshot.Receipt.LastModifiedAtUtc) {
            $pendingTime = ConvertTo-HciImageBuildTimestamp -Value $Snapshot.Receipt.LastModifiedAtUtc
        }
    }
    if ($receiptState -cne 'Pending') { $blockers += 'Only an existing Pending receipt can be recovered; Accepted receipts must resume their recorded operation.' }
    if ($Snapshot.Catalog.properties.provisioningState -cne 'Failed') { $blockers += 'The exact Azure catalog must report terminal Failed, not Pending, Succeeded, or an unknown state.' }
    if ($null -eq $pendingTime -or $null -eq $catalogTime) {
        $blockers += 'Both the receipt server timestamp and catalog modification timestamp are required.'
    } elseif ($catalogTime -le $pendingTime.AddSeconds(1)) {
        # Blob Last-Modified has whole-second precision; exclude that entire second.
        $blockers += 'The catalog failure is not provably newer than the Pending receipt.'
    }
    $body = ConvertTo-HciPrivateValue ($Snapshot.Catalog | ConvertTo-Json -Depth 40 -Compress)
    try {
        $errors = (Get-HciKubernetesCatalogOperationDiagnostic -HttpStatus 200 -Body $body).errors
    } finally {
        $body.Dispose()
    }
    return [ordered] @{
        CatalogState = [string] $Snapshot.Catalog.properties.provisioningState
        CatalogModifiedAtUtc = $null -ne $catalogTime ? $catalogTime.ToString('o') : $null
        CatalogErrors = $errors
        ExtensionVersions = @($Snapshot.ExtensionVersions)
        ReceiptState = $receiptState
        ReceiptETag = $Snapshot.Receipt ? $Snapshot.Receipt.ETag : $null
        ReceiptModifiedAtUtc = $null -ne $pendingTime ? $pendingTime.ToString('o') : $null
        ReceiptPath = "$($Snapshot.Store.PathPrefix)/$($Snapshot.Store.Key).json"
        RecordedOperationId = $receiptState -ceq 'Accepted' ? $record.operation.operationId : $null
        Generation = $Snapshot.Store.Binding.generation
        CanRecoverReceipt = $blockers.Count -eq 0
        RecoveryBlockers = $blockers
    }
}

function Get-HciCatalogRefreshDiagnostic {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [string] $RunIdentity,
        [Parameter(Mandatory)] [string] $StorageAccountName
    )

    $snapshot = Get-HciCatalogRefreshSnapshot @PSBoundParameters
    try {
        return Get-HciCatalogRefreshSnapshotDiagnostic -Snapshot $snapshot
    } finally {
        if ($snapshot.Receipt) { $snapshot.Receipt.Body.Dispose() }
    }
}

function Repair-HciCatalogRefreshReceipt {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [string] $RunIdentity,
        [Parameter(Mandatory)] [string] $StorageAccountName,
        [Parameter(Mandatory)] [ValidatePattern('^"0x[0-9a-fA-F]+"$')] [string] $ExpectedETag,
        [Parameter(Mandatory)] [ValidatePattern('^[^|]+\|[1-9][0-9]*(?:\|[1-9][0-9]*)?$')] [string] $RecoveryRunIdentity
    )

    if (($RecoveryRunIdentity -split '\|')[0] -cne ($RunIdentity -split '\|')[0]) {
        throw 'Catalog receipt recovery must be recorded by the same repository.'
    }
    $snapshotInput = @{ Context = $Context; RunIdentity = $RunIdentity; StorageAccountName = $StorageAccountName }
    $snapshot = Get-HciCatalogRefreshSnapshot @snapshotInput
    $fresh = $null
    $auditBody = $null
    try {
        $diagnostic = Get-HciCatalogRefreshSnapshotDiagnostic -Snapshot $snapshot
        if (-not $diagnostic.CanRecoverReceipt -or $diagnostic.ReceiptETag -cne $ExpectedETag) {
            throw "Catalog receipt recovery refused; no receipt was changed. $($diagnostic.RecoveryBlockers -join ' ') The exact expected receipt ETag must also match."
        }
        if (-not $PSCmdlet.ShouldProcess($diagnostic.ReceiptPath, 'Archive and conditionally retire the Pending receipt after verified terminal catalog failure')) {
            throw 'Catalog receipt recovery was not performed.'
        }
        $auditStore = $snapshot.Store.Clone()
        $auditStore.PathPrefix = 'catalog-refresh-recovery'
        $auditStore.Key = Get-HciEnvironmentKey -Value "$($snapshot.Store.Key)|$ExpectedETag|$RecoveryRunIdentity"
        $audit = [ordered] @{
            recoveryRunIdentity = $RecoveryRunIdentity
            previousETag = $ExpectedETag
            receiptModifiedAtUtc = $diagnostic.ReceiptModifiedAtUtc
            catalogModifiedAtUtc = $diagnostic.CatalogModifiedAtUtc
            catalogState = $diagnostic.CatalogState
            previousReceipt = ConvertFrom-HciPrivateJson -Value $snapshot.Receipt.Body
        }
        $auditJson = ConvertTo-HciCanonicalJson -Json ($audit | ConvertTo-Json -Depth 20 -Compress)
        $auditBody = ConvertTo-HciPrivateValue $auditJson
        $saved = $null
        try {
            $created = Invoke-HciImageReceiptRequest -Store $auditStore -Operation Create -Body $auditBody
            $saved = Invoke-HciImageReceiptRequest -Store $auditStore -Operation Read -ETag $created.ETag
        } catch {
            if ($_.Exception.Message -cnotmatch 'HTTP 409') { throw }
            $saved = Invoke-HciImageReceiptRequest -Store $auditStore -Operation Open
        }
        try {
            $savedRecord = ConvertFrom-HciPrivateJson -Value $saved.Body
            $savedJson = ConvertTo-HciCanonicalJson -Json ($savedRecord | ConvertTo-Json -Depth 20 -Compress)
            if ((Get-HciEnvironmentKey -Value $savedJson) -cne (Get-HciEnvironmentKey -Value $auditJson)) {
                throw 'The immutable catalog recovery audit does not match; the Pending receipt was not retired.'
            }
        } finally {
            $saved.Body.Dispose()
            $savedRecord = $null
            $savedJson = $null
        }
        $fresh = Get-HciCatalogRefreshSnapshot @snapshotInput
        $verified = Get-HciCatalogRefreshSnapshotDiagnostic -Snapshot $fresh
        if (-not $verified.CanRecoverReceipt -or $verified.ReceiptETag -cne $ExpectedETag -or
            $verified.Generation -cne $diagnostic.Generation -or $fresh.Store.Key -cne $snapshot.Store.Key -or
            $verified.CatalogModifiedAtUtc -cne $diagnostic.CatalogModifiedAtUtc) {
            throw 'The catalog or Pending receipt changed during recovery; no receipt was retired.'
        }
        $null = Invoke-HciImageReceiptRequest -Store $snapshot.Store -Operation Delete -ETag $ExpectedETag
        try {
            $remaining = Invoke-HciImageReceiptRequest -Store $snapshot.Store -Operation Open
            $remaining.Body.Dispose()
            throw 'The catalog receipt is still present after conditional retirement; do not retry the refresh.'
        } catch {
            if ($_.Exception.Message -cnotmatch 'HTTP 404') { throw }
        }
        return [ordered] @{
            State = 'ReceiptRecovered'
            CatalogState = $verified.CatalogState
            Generation = $verified.Generation
            AuditReceiptPath = "$($auditStore.PathPrefix)/$($auditStore.Key).json"
            RefreshSubmitted = $false
        }
    } finally {
        if ($snapshot.Receipt) { $snapshot.Receipt.Body.Dispose() }
        if ($fresh -and $fresh.Receipt) { $fresh.Receipt.Body.Dispose() }
        if ($auditBody) { $auditBody.Dispose() }
        $audit = $null
        $auditJson = $null
    }
}

function Refresh-HciEnvironmentKubernetesCatalog {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [string] $RunIdentity,
        [Parameter(Mandatory)] [string] $StorageAccountName,
        [int] $MaximumAttempts = 300
    )

    $registry = Get-HciEnvironmentRegistry -Context $Context -RequireOwner
    if ($registry.tags['avm-state'] -cne 'Preparing' -or
        $registry.tags['avm-image-state'] -cne 'Ready' -or
        $registry.tags['avm-foundation-state'] -cne 'Provisioned') {
        throw 'Catalog refresh requires the exact Preparing owner with ready image and provisioned foundation.'
    }
    $preflight = Get-HciEnvironmentReadiness -Context $Context -SkipKubernetes
    $customLocationId = [string] $preflight.Foundation.customLocationResourceId
    $catalogResourceId = "$customLocationId/providers/Microsoft.HybridContainerService/kubernetesVersions/default"
    $receiptStore = Get-HciCatalogRefreshReceiptContext `
        -Context $Context -RunIdentity $RunIdentity `
        -StorageAccountName $StorageAccountName -CatalogResourceId $catalogResourceId
    $receipt = Start-HciCatalogRefreshReceipt -Store $receiptStore -OpenExistingOnly
    $operationUri = $null
    if ($null -ne $receipt -and -not $receipt.Created) {
        $operationUri = Get-HciCatalogRefreshReceiptOperationUri -Receipt $receipt -Context $Context
    } else {
        $catalog = Get-HciArmResource -ResourceId $catalogResourceId -ApiVersion '2024-01-01'
        if ($catalog.extendedLocation.type -cne 'CustomLocation' -or
            $catalog.extendedLocation.name -ine $customLocationId) {
            throw 'Catalog refresh requires the exact current-facility catalog.'
        }
        $receipt = Start-HciCatalogRefreshReceipt -Store $receiptStore `
            -CatalogState ([string] $catalog.properties.provisioningState)
        if (-not $receipt.Created) {
            $operationUri = Get-HciCatalogRefreshReceiptOperationUri -Receipt $receipt -Context $Context
        } else {
        if (-not $PSCmdlet.ShouldProcess($catalogResourceId, 'Submit exactly one new current-facility catalog refresh')) {
            throw 'The catalog refresh was not submitted; the private receipt now blocks implicit retry.'
        }
        $payload = @{
            extendedLocation = @{
                type = 'CustomLocation'
                name = $customLocationId
            }
        } | ConvertTo-Json -Depth 10 -Compress
        $response = Invoke-AzRestMethod -Method PUT -Path "$catalogResourceId`?api-version=2024-01-01" `
            -Payload $payload -ErrorAction Stop
        $operationHeader = $null
        $operationHeaderValues = @()
        if ($null -ne $response.Headers -and $response.Headers.TryGetValues('Azure-AsyncOperation', [ref] $operationHeader)) {
            $operationHeaderValues = @($operationHeader)
        }
        if ($response.StatusCode -notin @(200, 201, 202) -or
            $operationHeaderValues.Count -ne 1 -or [string]::IsNullOrWhiteSpace($operationHeaderValues[0])) {
            throw "The catalog refresh returned HTTP [$($response.StatusCode)] with [$($operationHeaderValues.Count)] Azure-AsyncOperation header value(s); the protected receipt remains Pending and no retry will be attempted."
        }
        $operationUri = ConvertTo-HciPrivateValue $operationHeaderValues[0]
        $identity = Get-HciKubernetesCatalogOperationIdentity `
            -OperationUri $operationUri -SubscriptionId $Context.SubscriptionId -Location $Context.Config.location
        $accepted = Set-HciCatalogRefreshReceipt -Store $receiptStore -PendingETag $receipt.ETag `
            -OperationUri $operationUri -OperationId $identity.Id -ResponseStatus ([int] $response.StatusCode)
        $accepted.Dispose()
        }
    }

    try {
        $identity = Get-HciKubernetesCatalogOperationIdentity `
            -OperationUri $operationUri -SubscriptionId $Context.SubscriptionId -Location $Context.Config.location
        for ($attempt = 1; $attempt -le $MaximumAttempts; $attempt++) {
            $operationResponse = Invoke-HciImageOperationRequest -Method GET -Uri $operationUri
            try {
                $diagnostic = Get-HciKubernetesCatalogOperationDiagnostic `
                    -HttpStatus $operationResponse.StatusCode -Body $operationResponse.Body
                Write-Information "Kubernetes catalog refresh operation [$($identity.Id)] hash [$($identity.Hash)] attempt [$attempt/$MaximumAttempts]: $($diagnostic | ConvertTo-Json -Depth 10 -Compress)" -InformationAction Continue
                if ($diagnostic.status -ceq 'Succeeded') {
                    return [ordered] @{
                        State = $registry.tags['avm-state']
                        Generation = $registry.tags['avm-generation']
                        CatalogState = $diagnostic.status
                        operationId = $identity.Id
                        operationPath = $identity.Path
                        operationUriHash = $identity.Hash
                        receiptPath = "$($receiptStore.PathPrefix)/$($receiptStore.Key).json"
                        httpStatus = $diagnostic.httpStatus
                        startTime = $diagnostic.startTime
                        endTime = $diagnostic.endTime
                    }
                }
                if ($diagnostic.status -in @('Failed', 'Canceled', 'Cancelled') -or
                    $operationResponse.StatusCode -ge 400) {
                    throw "The exact catalog refresh operation reached a terminal failure [$($diagnostic | ConvertTo-Json -Depth 10 -Compress)]."
                }
            } finally {
                if ($operationResponse.Body -is [securestring]) { $operationResponse.Body.Dispose() }
            }
            if ($attempt -lt $MaximumAttempts) {
                Start-Sleep -Seconds ([Math]::Min(60, $operationResponse.RetryAfterSeconds))
            }
        }
        throw 'The exact catalog refresh operation did not complete within the bounded observation window; its protected receipt remains authoritative.'
    } finally {
        if ($operationUri -is [securestring]) { $operationUri.Dispose() }
    }
}

function Test-HciNodeSupportDiagnostics {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [guid] $ClientId
    )

    $identity = Get-HciWorkflowIdentity -TenantId $Context.TenantId -ClientId $ClientId
    $machineId = "$($Context.GroupIds.foundation)/providers/Microsoft.HybridCompute/machines/hcinode1"
    $registry = Get-HciEnvironmentRegistry -Context $Context
    $generation = [string] $registry.tags['avm-generation']
    if ($generation -cnotmatch '^[a-f0-9]{32}$') {
        throw 'Node diagnostics require the exact registered fixture generation.'
    }
    $assignments = @(Get-AzRoleAssignment -ObjectId $identity.PrincipalId -ErrorAction Stop)
    $allowedRoleDefinitionIds = @(
        'cd570a14-e51a-42ad-bac8-bafd67325302' # Azure Connected Machine Resource Administrator
        'b24988ac-6180-42a0-ab88-20f7382dd24c' # Contributor
    )
    $effectiveAssignments = @($assignments | Where-Object {
            $scope = [string] $_.Scope
            ($machineId.StartsWith($scope.TrimEnd('/'), [StringComparison]::OrdinalIgnoreCase) -or
                $scope -ceq '/') -and
            (([string] $_.RoleDefinitionId).TrimEnd('/').Split('/')[-1]) -in $allowedRoleDefinitionIds
        })
    if ($effectiveAssignments.Count -eq 0) {
        $roleIds = @($assignments | ForEach-Object {
                (([string] $_.RoleDefinitionId).TrimEnd('/').Split('/')[-1])
            } | Sort-Object -Unique)
        throw "The workflow identity has no run-command-capable assignment on [$machineId]. Observed role definition IDs: [$($roleIds -join ',')]."
    }
    $machine = Get-HciArmResource -ResourceId $machineId -ApiVersion '2024-07-10'
    if ($machine.properties.status -cne 'Connected' -or $machine.properties.provisioningState -cne 'Succeeded') {
        throw 'The Azure Arc HCI node is not connected and provisioned; node-local diagnostics cannot run.'
    }
    $agentVersion = [version]::new()
    if (-not [version]::TryParse([string] $machine.properties.agentVersion, [ref] $agentVersion) -or
        $agentVersion -lt [version] '1.33.0') {
        throw "The Azure Arc machine agent version [$(($machine.properties.agentVersion | Out-String).Trim())] does not support Run Command."
    }
    $runCommandHash = Get-HciEnvironmentKey -Value "$($machineId.ToLowerInvariant())|SupportAksArc|$generation"
    $runCommandName = "avm-node-diag-$($runCommandHash.Substring(0, 20))"
    $runCommandId = "$machineId/runCommands/$runCommandName"
    $existing = Get-HciArmResource -ResourceId $runCommandId -ApiVersion '2024-11-10-preview' -AllowNotFound
    if ($null -eq $existing) {
        if (-not $PSCmdlet.ShouldProcess($machineId, 'Run one read-only Support.AksArc node diagnostic')) {
            throw 'The read-only HCI node diagnostic was not started.'
        }
        $script = @'
$ErrorActionPreference = 'Stop'
$module = Get-Module -ListAvailable -Name Support.AksArc | Sort-Object Version -Descending | Select-Object -First 1
if (-not $module) {
    throw 'Support.AksArc module is not installed on the HCI node.'
}
Import-Module $module.Path -Force
$checks = @(Test-SupportAksArcKnownIssues)
@{
    moduleVersion = $module.Version.ToString()
    checks = @($checks | ForEach-Object {
        @{
            test = [string] $_.TestName
            status = [string] $_.Status
            message = [string] $_.Message
        }
    })
} | ConvertTo-Json -Depth 5 -Compress
'@
        $payload = @{
            location = $Context.Config.location
            properties = @{
                source = @{ script = $script }
                asyncExecution = $true
                timeoutInSeconds = 900
            }
        } | ConvertTo-Json -Depth 10 -Compress
        $response = Invoke-AzRestMethod -Method PUT -Path "$runCommandId`?api-version=2024-11-10-preview" `
            -Payload $payload -ErrorAction Stop
        if ($response.StatusCode -notin @(200, 201, 202)) {
            throw "The read-only HCI node diagnostic was not accepted [HTTP $($response.StatusCode)]."
        }
    }
    $deadline = [datetimeoffset]::UtcNow.AddMinutes(20)
    do {
        $command = Get-HciArmResource -ResourceId $runCommandId -ApiVersion '2024-11-10-preview'
        $provisioningState = [string] $command.properties.provisioningState
        $executionState = [string] $command.properties.instanceView.executionState
        if ($provisioningState -ceq 'Succeeded' -and
            $executionState -cin @('Succeeded', 'Failed', 'Canceled', 'Cancelled')) {
            if ($executionState -cne 'Succeeded') {
                $error = [string] $command.properties.instanceView.error
                $error = [regex]::Replace($error, '(?i)https?://[^\s"'' ]+', '[redacted-uri]')
                if ($error.Length -gt 1024) { $error = $error.Substring(0, 1024) }
                throw "The read-only node diagnostic ended [$executionState] with exit code [$($command.properties.instanceView.exitCode)]: $error"
            }
            $output = [string] $command.properties.instanceView.output
            $parsed = $null
            try {
                $parsed = $output | ConvertFrom-Json -AsHashtable -ErrorAction Stop
            } catch {
                throw 'The read-only node diagnostic returned malformed or truncated output.'
            }
            if ($parsed.checks -isnot [array] -or $parsed.checks.Count -eq 0) {
                throw 'The read-only node diagnostic returned no checks.'
            }
            return [ordered] @{
                machineResourceId = $machineId
                agentVersion = $machine.properties.agentVersion
                workflowPrincipalId = $identity.PrincipalId
                roleDefinitionIds = @($effectiveAssignments | ForEach-Object {
                        (([string] $_.RoleDefinitionId).TrimEnd('/').Split('/')[-1])
                    } | Sort-Object -Unique)
                runCommandName = $runCommandName
                runCommandProvisioningState = $provisioningState
                executionState = $executionState
                exitCode = $command.properties.instanceView.exitCode
                moduleVersion = [string] $parsed.moduleVersion
                checks = @($parsed.checks)
            }
        }
        if ($provisioningState -cin @('Failed', 'Canceled', 'Cancelled')) {
            throw "The read-only node diagnostic resource entered [$provisioningState]."
        }
        Start-Sleep -Seconds 15
    } while ([datetimeoffset]::UtcNow -lt $deadline)
    throw 'The read-only HCI node diagnostic did not complete within 20 minutes.'
}

function Remove-HciClusterDeploymentAccess {
    [CmdletBinding(SupportsShouldProcess)]
    param ([Parameter(Mandatory)] [hashtable] $Context)

    # The cluster module keeps its deployment identity's grants on the foundation group after the cluster is deployed.
    $roleDefinitionIds = @(
        'b24988ac-6180-42a0-ab88-20f7382dd24c' # Contributor
        'acdd72a7-3385-48ef-bd42-f606fba81ae7' # Reader
        'f58310d9-a9f6-439a-9e8d-f62e7b41a168' # Role Based Access Control Administrator
    )
    $groupId = $Context.GroupIds.foundation
    $identityId = "$groupId/providers/Microsoft.ManagedIdentity/userAssignedIdentities/temp-$($Context.Config.clusterName)"
    $identity = Get-HciArmResource -ResourceId $identityId -ApiVersion '2023-01-31' -AllowNotFound
    if ($null -eq $identity) { return }
    $principalId = [guid]::Empty
    if (-not [guid]::TryParse([string] $identity.properties.principalId, [ref] $principalId) -or $principalId -eq [guid]::Empty) {
        throw 'The cluster deployment identity has no verifiable principal.'
    }
    $filter = [uri]::EscapeDataString("principalId eq '$($principalId.ToString('D'))'")
    $response = Invoke-AzRestMethod -Method GET -ErrorAction Stop `
        -Path "$groupId/providers/Microsoft.Authorization/roleAssignments?api-version=2022-04-01&`$filter=$filter"
    $content = ConvertFrom-Json -InputObject $response.Content -AsHashtable -NoEnumerate -ErrorAction Stop
    if ($response.StatusCode -ne 200 -or $content -isnot [System.Collections.IDictionary] -or
        $content.value -isnot [array] -or $content.nextLink) {
        throw 'The cluster deployment identity''s role assignments could not be listed completely.'
    }
    foreach ($assignment in $content.value) {
        $properties = $assignment.properties
        if ($properties.principalId -ine $principalId.ToString('D') -or $properties.scope -ine $groupId -or
            ([string] $properties.roleDefinitionId -split '/')[-1] -notin $roleDefinitionIds) {
            continue
        }
        if ($assignment.id -notmatch "^$([regex]::Escape($groupId))/providers/Microsoft\.Authorization/roleAssignments/[0-9a-fA-F-]{36}$") {
            throw 'A cluster deployment identity role assignment has an unexpected identity.'
        }
        if ($PSCmdlet.ShouldProcess($assignment.id, 'Remove the cluster deployment identity''s role assignment')) {
            $deleted = Invoke-AzRestMethod -Method DELETE -Path "$($assignment.id)?api-version=2022-04-01" -ErrorAction Stop
            if ($deleted.StatusCode -notin @(200, 202, 204)) {
                throw 'A role assignment of the cluster deployment identity was not removed.'
            }
        }
    }
}

function Get-HciKubernetesVersionCatalogState {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [hashtable] $Registry
    )

    $foundationState = [string] $Registry.tags['avm-foundation-state']
    if ($foundationState -ceq 'Ready') { return 'Succeeded' }
    if ($foundationState -cne 'Provisioned') { return 'NotProvisioned' }

    $deployment = Get-HciArmResource -ResourceId $Context.DeploymentResourceId -ApiVersion '2022-09-01'
    if ($deployment.properties.provisioningState -cne 'Succeeded' -or
        $deployment.properties.correlationId -ine $Registry.tags['avm-foundation-operation']) {
        throw 'The exact recorded foundation deployment is no longer successful.'
    }
    $customLocationId = [string] $deployment.properties.outputs.environment.value.customLocationResourceId
    if (-not $customLocationId.StartsWith(
            "$($Context.GroupIds.foundation)/providers/Microsoft.ExtendedLocation/customLocations/",
            [StringComparison]::OrdinalIgnoreCase)) {
        throw 'The foundation custom location is outside the registered fixture.'
    }
    $catalog = Get-HciArmResource `
        -ResourceId "$customLocationId/providers/Microsoft.HybridContainerService/kubernetesVersions/default" `
        -ApiVersion '2024-01-01' -AllowNotFound
    if ($null -eq $catalog) { return 'Missing' }
    $catalogState = [string] $catalog.properties.provisioningState
    if ([string]::IsNullOrWhiteSpace($catalogState)) {
        throw 'The Kubernetes version catalog returned no provisioning state.'
    }
    $lastModifiedAt = $catalog.systemData['lastModifiedAt'] -is [datetime] ?
        $catalog.systemData['lastModifiedAt'].ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ') :
        [string] $catalog.systemData['lastModifiedAt']
    $versions = $catalog.properties['values']
    $versionCount = $null -eq $versions ? 0 : @($versions).Count
    $readiness = @(
        foreach ($minor in @($versions)) {
            if ($minor -isnot [System.Collections.IDictionary]) { continue }
            $patchVersions = $minor['patchVersions']
            if ($patchVersions -isnot [System.Collections.IDictionary]) { continue }
            foreach ($patch in $patchVersions.Values) {
                if ($patch -isnot [System.Collections.IDictionary]) { continue }
                foreach ($record in @($patch['readiness'])) {
                    if ($record -is [System.Collections.IDictionary] -and
                        $record['osType'] -ceq 'Linux' -and $record['osSku'] -ceq 'CBLMariner') {
                        $record
                    }
                }
            }
        }
    )
    $linuxReadyCount = @($readiness | Where-Object { $_['ready'] -ceq $true }).Count
    return "$catalogState; modified=$lastModifiedAt; versions=$versionCount; linuxReady=$linuxReadyCount/$($readiness.Count)"
}

function Get-HciStoragePathState {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [hashtable] $Registry
    )

    if ([string] $Registry.tags['avm-foundation-state'] -cnotin @('Provisioned', 'Ready')) {
        return 'NotProvisioned'
    }
    $resourceId = "$($Context.GroupIds.foundation)/providers/Microsoft.AzureStackHCI/storageContainers"
    $response = Invoke-AzRestMethod -Method GET -Path "$resourceId`?api-version=2024-01-01" -ErrorAction Stop
    if ($response.StatusCode -ne 200) {
        throw "Cannot inspect Azure Local storage paths [HTTP $($response.StatusCode)]."
    }
    $body = ConvertFrom-Json -InputObject $response.Content -AsHashtable -ErrorAction Stop
    if ($body -isnot [System.Collections.IDictionary] -or $body.value -isnot [array]) {
        throw 'Azure Local storage paths returned an unexpected list response.'
    }
    if ($body.nextLink) {
        throw 'Azure Local storage paths could not be inspected completely because the result was paged.'
    }
    if ($body.value.Count -eq 0) { return 'Missing' }
    $states = foreach ($path in $body.value) {
        $provisioningState = [string] $path.properties.provisioningState
        $operationState = [string] $path.properties.status.provisioningStatus.status
        if ([string]::IsNullOrWhiteSpace($provisioningState)) {
            throw 'An Azure Local storage path returned no provisioning state.'
        }
        $state = "$provisioningState/$operationState"
        $errorCode = [string] $path.properties.status.errorCode
        if ($errorCode) { $state = "$state [$errorCode]" }
        $state
    }
    return "$($states.Count):$($states -join ',')"
}

function Get-HciEnvironmentStatus {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [switch] $AllowStaleContract,
        [switch] $IncludeReadinessDiagnostics
    )

    $registry = Get-HciEnvironmentRegistry -Context $Context -AllowNotFound `
        -AllowStaleContract:$AllowStaleContract
    if ($null -eq $registry) {
        return @{
            State = 'Missing'
            ActiveOwner = ''
            Generation = ''
            ImageState = 'None'
            FoundationState = 'None'
            KubernetesCatalogState = 'NotAvailable'
            StoragePathState = 'NotAvailable'
            ExternalImage = $Context.ExternalImage
        }
    }
    return @{
        State = [string] $registry.tags['avm-state']
        ActiveOwner = [string] $registry.tags['avm-active-owner']
        Generation = [string] $registry.tags['avm-generation']
        ImageState = [string] $registry.tags['avm-image-state']
        FoundationState = [string] $registry.tags['avm-foundation-state']
        KubernetesCatalogState = $IncludeReadinessDiagnostics ?
            (Get-HciKubernetesVersionCatalogState -Context $Context -Registry $registry) :
            'NotInspected'
        StoragePathState = $IncludeReadinessDiagnostics ?
            (Get-HciStoragePathState -Context $Context -Registry $registry) :
            'NotInspected'
        ExternalImage = $Context.ExternalImage
    }
}

function Stop-HciEnvironment {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [bool] $Maintenance = $false
    )

    if (-not $Maintenance) {
        throw 'Shared Azure Local teardown is available only through the dedicated setup workflow [platform.hci.prepare.yml].'
    }
    $registry = Get-HciEnvironmentRegistry -Context $Context -AllowNotFound
    if ($null -eq $registry) { throw 'The reserved environment has not been set up.' }
    if ($registry.tags['avm-state'] -ceq 'Down') {
        if ($registry.tags['avm-active-owner']) {
            throw 'Down environment state still has an active owner; teardown completion is uncertain.'
        }
        foreach ($id in $Context.OwnedGroupIds) {
            if ($null -ne (Get-HciOwnedGroup -Context $Context -ResourceId $id -AllowNotFound)) {
                throw 'Down environment state still has registered owned groups; teardown will not be treated as complete.'
            }
        }
        return Get-HciEnvironmentStatus -Context $Context
    }
    $canResume = $registry.tags['avm-state'] -ceq 'TearingDown' -and
        $registry.tags['avm-active-owner'] -ceq $Context.Owner
    if (-not $canResume -and ($registry.tags['avm-state'] -cne 'Idle' -or $registry.tags['avm-active-owner'])) {
        throw 'Teardown requires idle state or the exact same owner resuming teardown.'
    }
    if (-not $PSCmdlet.ShouldProcess($Context.GroupIds.control, 'Acquire the idle environment and tear down its exact registered owned groups')) {
        throw 'Environment teardown was not performed.'
    }
    if (-not $canResume) {
        Set-HciEnvironmentState -Context $Context -Acquire -Values @{
            'avm-active-owner' = $Context.Owner
            'avm-state' = 'TearingDown'
        }
    }
    Remove-HciOwnedResourceGroup -Context $Context -AllowMissing
    Set-HciEnvironmentState -Context $Context -Values @{
        'avm-state' = 'Down'
        'avm-active-owner' = ''
        'avm-image-state' = $Context.ExternalImage ? 'Ready' : 'None'
        'avm-foundation-state' = 'None'
    }
    return Get-HciEnvironmentStatus -Context $Context
}

function Enter-HciEnvironmentTest {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [bool] $ImageOnly = $false,
        [ValidateSet('Image', 'Foundation', 'KubernetesVersion')]
        [string[]] $Capabilities = @('Image', 'Foundation', 'KubernetesVersion')
    )

    try {
        if ($ImageOnly) { $Capabilities = @('Image') }
        $registry = Get-HciEnvironmentRegistry -Context $Context -AllowNotFound
        if ($null -eq $registry) { throw 'The reserved environment has not been set up.' }
        $isSameOwnerRetry = $registry.tags['avm-state'] -ceq 'InUse' -and
            $registry.tags['avm-active-owner'] -ceq $Context.Owner
        if (($registry.tags['avm-state'] -cne 'Idle' -or $registry.tags['avm-active-owner']) -and
            -not $isSameOwnerRetry) {
            throw 'The reserved environment is not idle; unfinished setup, tests or cleanup must be resolved first.'
        }
        if ($registry.tags['avm-image-state'] -cne 'Ready' -or
            ('Foundation' -cin $Capabilities -and $registry.tags['avm-foundation-state'] -cne 'Ready')) {
            throw 'The required shared image or foundation is not ready.'
        }
        $result = Get-HciEnvironmentReadiness -Context $Context -Capabilities $Capabilities
        Set-HciEnvironmentState -Context $Context -Acquire -Values @{
            'avm-state'        = 'InUse'
            'avm-active-owner' = $Context.Owner
        }
        return $result
    } catch [System.Management.Automation.RuntimeException] {
        throw [System.InvalidOperationException]::new(
            "The shared Azure Local environment cannot be used. Run the dedicated setup workflow [platform.hci.prepare.yml] after resolving this state: $($_.Exception.Message)",
            $_.Exception
        )
    }
}

function Exit-HciEnvironment {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [bool] $CleanupConfirmed = $false,
        [bool] $Maintenance = $false
    )

    $registry = Get-HciEnvironmentRegistry -Context $Context -RequireOwner
    if (($Maintenance -and $registry.tags['avm-state'] -cne 'Preparing') -or
        (-not $Maintenance -and ($registry.tags['avm-state'] -cne 'InUse' -or -not $CleanupConfirmed))) {
        throw 'Environment ownership cannot be released without confirmed test cleanup or completed manual preparation.'
    }
    if ($registry.tags['avm-image-state'] -cne 'Ready' -or $registry.tags['avm-foundation-state'] -cin @('Submitting', 'Running')) {
        throw 'An unfinished preparation operation blocks release.'
    }
    Set-HciEnvironmentState -Context $Context -Values @{ 'avm-state' = 'Idle'; 'avm-active-owner' = '' }
}
