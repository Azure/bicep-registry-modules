if (-not (Get-Command Get-HciImageOperationIdentity -CommandType Function -ErrorAction SilentlyContinue)) {
    . (Join-Path $PSScriptRoot '..' '..' 'e2e-template-assets' 'module-specific' 'azure-stack-hci' 'HciImageOperation.ps1')
}

function Get-HciImageReceiptStore {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [string] $StorageAccountName,
        [guid] $ExpectedClientId = [guid]::Empty,
        [guid] $ExpectedPrincipalId = [guid]::Empty,
        [switch] $AllowNotFound,
        [switch] $AllowIncomplete
    )

    if ($StorageAccountName -cnotmatch '^sthcircp[a-z0-9]{13}$') {
        throw 'Configure the exact HCI_IMAGE_RECEIPT_STORAGE_ACCOUNT binding before reading or creating the persistent store.'
    }
    $accountId = "$($Context.GroupIds.control)/providers/Microsoft.Storage/storageAccounts/$StorageAccountName"
    $containerId = "$accountId/blobServices/default/containers/hci-operation-receipts"
    $account = Get-HciArmResource -ResourceId $accountId -ApiVersion '2025-06-01' -AllowNotFound:$AllowNotFound
    if ($null -eq $account) { return $null }
    $expectedTags = @{
        lifecycle = 'tenant-persistent'
        'avm-owner' = 'Azure/bicep-registry-modules'
        'avm-environment' = 'azure-local'
        'avm-purpose' = 'image-operation-receipts'
        'avm-receipt-version' = '1'
        'avm-tenant' = $Context.TenantId
        'avm-subscription' = $Context.SubscriptionId
    }
    foreach ($entry in $expectedTags.GetEnumerator()) {
        if ($account.tags[$entry.Key] -cne $entry.Value) {
            throw 'The configured HCI receipt account has mismatched ownership; it will not be adopted.'
        }
    }
    $clientId = [guid]::Empty
    $principalId = [guid]::Empty
    if (-not [guid]::TryParse($account.tags['avm-ci-client'], [ref] $clientId) -or $clientId -eq [guid]::Empty -or
        -not [guid]::TryParse($account.tags['avm-ci-principal'], [ref] $principalId) -or $principalId -eq [guid]::Empty) {
        throw 'The HCI receipt account has no valid existing CI identity binding.'
    }
    if (($ExpectedClientId -ne [guid]::Empty -and $clientId -ne $ExpectedClientId) -or
        ($ExpectedPrincipalId -ne [guid]::Empty -and $principalId -ne $ExpectedPrincipalId)) {
        throw 'The configured HCI receipt account is bound to another CI identity.'
    }
    $properties = $account.properties
    $accountComplete = $account.kind -ceq 'StorageV2' -and $account.sku.name -ceq 'Standard_LRS' -and
        $account.location -ceq $Context.Config.location -and $properties.provisioningState -ceq 'Succeeded' -and
        $properties.accessTier -ceq 'Hot' -and $properties.allowCrossTenantReplication -ceq $false -and
        $properties.defaultToOAuthAuthentication -ceq $true -and
        $properties.allowBlobPublicAccess -ceq $false -and $properties.allowSharedKeyAccess -ceq $false -and
        $properties.supportsHttpsTrafficOnly -ceq $true -and $properties.minimumTlsVersion -ceq 'TLS1_2' -and
        $properties.publicNetworkAccess -ceq 'Enabled' -and
        $properties.primaryEndpoints.blob -ceq "https://$StorageAccountName.blob.core.windows.net/"
    if (-not $accountComplete -and -not $AllowIncomplete) {
        throw 'The configured HCI receipt account does not meet its private, keyless storage contract.'
    }
    $service = Get-HciArmResource -ResourceId "$accountId/blobServices/default" -ApiVersion '2025-06-01' -AllowNotFound:$AllowIncomplete
    $serviceComplete = $null -ne $service -and
        $service.properties.isVersioningEnabled -ceq $false -and
        $service.properties.deleteRetentionPolicy.enabled -ceq $false -and
        $service.properties.containerDeleteRetentionPolicy.enabled -ceq $false
    if (-not $serviceComplete -and -not $AllowIncomplete) {
        throw 'The HCI receipt store must not create untracked versioning or soft-delete copies.'
    }
    $container = Get-HciArmResource -ResourceId $containerId -ApiVersion '2025-06-01' -AllowNotFound:$AllowIncomplete
    $containerComplete = $null -ne $container -and $container.properties.publicAccess -ceq 'None'
    if (-not $containerComplete -and -not $AllowIncomplete) {
        throw 'The HCI receipt container must prohibit anonymous access.'
    }
    return @{
        Endpoint = "https://$StorageAccountName.blob.core.windows.net/hci-operation-receipts"
        ClientId = $clientId.ToString('D')
        PrincipalId = $principalId.ToString('D')
        AccountResourceId = $accountId
        ContainerResourceId = $containerId
        Complete = $accountComplete -and $serviceComplete -and $containerComplete
    }
}

function Get-HciWorkflowIdentity {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [guid] $TenantId,
        [Parameter(Mandatory)] [guid] $ClientId
    )

    $token = $null
    $encodedClaims = $null
    try {
        $token = (Get-AzAccessToken -ResourceUrl 'https://management.azure.com/' -AsSecureString -ErrorAction Stop).Token
        if ($token -isnot [securestring] -or $token.Length -eq 0) { throw 'Missing Azure Resource Manager token.' }
        $plainToken = [pscredential]::new('token', $token).GetNetworkCredential().Password
        $encodedClaims = $plainToken.Split('.')[1].Replace('-', '+').Replace('_', '/')
        $encodedClaims = $encodedClaims.PadRight($encodedClaims.Length + (4 - $encodedClaims.Length % 4) % 4, '=')
        $claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($encodedClaims)) |
            ConvertFrom-Json -AsHashtable -ErrorAction Stop
        $tokenClientId = [guid]::Empty
        $tokenTenantId = [guid]::Empty
        $principalId = [guid]::Empty
        $claimClient = $claims.appid ? $claims.appid : $claims.azp
        if (-not [guid]::TryParse([string] $claimClient, [ref] $tokenClientId) -or $tokenClientId -ne $ClientId -or
            -not [guid]::TryParse([string] $claims.tid, [ref] $tokenTenantId) -or $tokenTenantId -ne $TenantId -or
            -not [guid]::TryParse([string] $claims.oid, [ref] $principalId) -or $principalId -eq [guid]::Empty) {
            throw 'The authenticated workflow identity does not match the configured client and tenant.'
        }
        return @{
            ClientId = $tokenClientId.ToString('D')
            PrincipalId = $principalId.ToString('D')
        }
    } finally {
        $plainToken = $null
        $encodedClaims = $null
        $claims = $null
        if ($token -is [securestring]) { $token.Dispose() }
    }
}

function Get-HciImageReceiptContext {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [string] $SourceCommit,
        [Parameter(Mandatory)] [string] $RunIdentity,
        [Parameter(Mandatory)] [string] $StorageAccountName
    )

    if ($StorageAccountName -cnotmatch '^sthcircp[a-z0-9]{13}$' -or
        $RunIdentity -cnotmatch '^[^|]+\|[1-9][0-9]*(?:\|[1-9][0-9]*)?$' -or
        $SourceCommit -cnotmatch '^[a-f0-9]{40}$') {
        throw 'Configure the separate HCI_IMAGE_RECEIPT_STORAGE_ACCOUNT binding and use an explicit workflow run identity before starting an image.'
    }
    $registry = Get-HciEnvironmentRegistry -Context $Context -RequireOwner
    $generation = $registry.tags['avm-generation']
    $deadline = ConvertTo-HciImageBuildTimestamp -Value $registry.tags['avm-image-deadline']
    if ($generation -cnotmatch '^[a-f0-9]{32}$' -or $deadline -le [datetimeoffset] (Get-Date)) {
        throw 'The HCI receipt requires the original live generation and unexpired image deadline.'
    }
    $store = Get-HciImageReceiptStore -Context $Context -StorageAccountName $StorageAccountName
    $binding = [ordered] @{
        version = '1'
        storeResourceId = $store.ContainerResourceId
        tenantId = $Context.TenantId
        subscriptionId = $Context.SubscriptionId
        owner = $Context.Owner
        generation = $generation
        runIdentity = $RunIdentity
        sourceCommit = $SourceCommit
        contract = $Context.Tags['avm-contract']
        imageTemplateResourceId = $Context.ImageTemplateResourceId
        imageVersionResourceId = $Context.ImageVersionResourceId
        deadline = $deadline.ToString('o')
        requiredRegions = @($Context.Config.location)
    }
    return @{
        Endpoint = $store.Endpoint
        TenantId = $Context.TenantId
        ClientId = $store.ClientId
        PrincipalId = $store.PrincipalId
        Binding = $binding
        Key = Get-HciEnvironmentKey -Value "$($Context.ImageTemplateResourceId.ToLowerInvariant())|$generation|$($Context.Owner)|$RunIdentity"
    }
}

function Invoke-HciImageReceiptRequest {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Store,
        [Parameter(Mandatory)]         [ValidateSet('Create', 'Replace', 'Read', 'Open', 'Delete')] [string] $Operation,
        [string] $ETag,
        [securestring] $Body
    )

    if ($Store.Endpoint -cnotmatch '^https://sthcircp[a-z0-9]{13}\.blob\.core\.windows\.net/hci-operation-receipts$' -or
        $Store.Key -cnotmatch '^[a-f0-9]{64}$' -or
        ($Operation -in @('Replace', 'Read', 'Delete') -and $ETag -cnotmatch '^"0x[0-9a-fA-F]+"$') -or
        ($Operation -in @('Create', 'Replace') -and $null -eq $Body)) {
        throw 'Invalid exact HCI receipt request.'
    }
    $pathPrefix = if ($Store.PathPrefix) { $Store.PathPrefix } else { 'runs' }
    if ($pathPrefix -cnotin @('runs', 'catalog-refresh', 'catalog-refresh-recovery') -or
        ($Operation -eq 'Delete' -and $pathPrefix -cne 'catalog-refresh') -or
        ($Operation -eq 'Replace' -and $pathPrefix -ceq 'catalog-refresh-recovery')) {
        throw 'Invalid exact HCI receipt path.'
    }
    $token = $null
    $client = $null
    $request = $null
    $response = $null
    $bytes = $null
    try {
        $token = (Get-AzAccessToken -ResourceUrl 'https://storage.azure.com/' -AsSecureString -ErrorAction Stop).Token
        if ($token -isnot [securestring] -or $token.Length -eq 0) { throw 'Missing storage token.' }
        $plainToken = [pscredential]::new('token', $token).GetNetworkCredential().Password
        $encodedClaims = $plainToken.Split('.')[1].Replace('-', '+').Replace('_', '/')
        $encodedClaims = $encodedClaims.PadRight($encodedClaims.Length + (4 - $encodedClaims.Length % 4) % 4, '=')
        $claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($encodedClaims)) | ConvertFrom-Json -AsHashtable -ErrorAction Stop
        $clientId = $claims.appid ? $claims.appid : $claims.azp
        if ($claims.tid -ine $Store.TenantId -or $claims.oid -ine $Store.PrincipalId -or $clientId -ine $Store.ClientId) {
            throw 'The receipt request is not authenticated as the configured existing CI identity.'
        }
        $client = New-HciHttpClient -TimeoutSeconds 60
        $method = $Operation -eq 'Delete' ? [Net.Http.HttpMethod]::Delete :
            ($Operation -in @('Read', 'Open') ? [Net.Http.HttpMethod]::Get : [Net.Http.HttpMethod]::Put)
        $request = [Net.Http.HttpRequestMessage]::new($method, "$($Store.Endpoint)/$pathPrefix/$($Store.Key).json")
        $request.Headers.Authorization = [Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer', $plainToken)
        $plainToken = $null
        $request.Headers.Add('x-ms-version', '2023-11-03')
        $request.Headers.Add('x-ms-date', [datetime]::UtcNow.ToString('R', [Globalization.CultureInfo]::InvariantCulture))
        $request.Headers.Add('x-ms-client-request-id', [guid]::NewGuid().ToString('D'))
        if ($Operation -eq 'Create') { $request.Headers.Add('If-None-Match', '*') }
        elseif ($Operation -ne 'Open') { $request.Headers.Add('If-Match', $ETag) }
        if ($Operation -in @('Create', 'Replace')) {
            $bytes = [Text.Encoding]::UTF8.GetBytes([pscredential]::new('receipt', $Body).GetNetworkCredential().Password)
            if ($bytes.Length -gt 65536) { throw 'Receipt exceeds the bounded payload size.' }
            $request.Content = [Net.Http.ByteArrayContent]::new($bytes)
            $request.Content.Headers.ContentType = [Net.Http.Headers.MediaTypeHeaderValue]::new('application/json')
            $request.Headers.Add('x-ms-blob-type', 'BlockBlob')
        }
        $response = $client.SendAsync($request).GetAwaiter().GetResult()
        $expectedStatus = $Operation -eq 'Delete' ? 202 : ($Operation -in @('Read', 'Open') ? 200 : 201)
        if ([int] $response.StatusCode -ne $expectedStatus) {
            throw "Receipt $Operation returned HTTP $([int] $response.StatusCode)."
        }
        if ($Operation -eq 'Delete') { return @{ Deleted = $true } }
        $responseETag = [string] $response.Headers.ETag
        if ($responseETag -cnotmatch '^"0x[0-9a-fA-F]+"$' -or ($Operation -eq 'Read' -and $responseETag -cne $ETag)) {
            throw 'The receipt ETag changed or is missing.'
        }
        $result = @{ ETag = $responseETag }
        if ($Operation -in @('Read', 'Open')) {
            $content = $response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
            if ([string]::IsNullOrWhiteSpace($content) -or [Text.Encoding]::UTF8.GetByteCount($content) -gt 65536) {
                throw 'The receipt body is empty or exceeds its bounded payload size.'
            }
            $result.Body = ConvertTo-HciPrivateValue $content
            if ($null -ne $response.Content.Headers.LastModified) {
                $result.LastModifiedAtUtc = $response.Content.Headers.LastModified.ToUniversalTime().ToString('o')
            }
        }
        return $result
    } catch {
        $status = $response ? [string] [int] $response.StatusCode : 'unconfirmed'
        throw "HCI receipt $Operation failed (HTTP $status). The environment remains blocked; no request was retried and a build must not be resubmitted."
    } finally {
        $content = $null
        $plainToken = $null
        $encodedClaims = $null
        $claims = $null
        if ($bytes) { [Array]::Clear($bytes) }
        if ($response) { $response.Dispose() }
        if ($request) { $request.Dispose() }
        if ($client) { $client.Dispose() }
        if ($token -is [securestring]) { $token.Dispose() }
    }
}

function Get-HciCatalogRefreshReceiptContext {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Context,
        [Parameter(Mandatory)] [string] $RunIdentity,
        [Parameter(Mandatory)] [string] $StorageAccountName,
        [Parameter(Mandatory)] [string] $CatalogResourceId
    )

    if ($RunIdentity -cnotmatch '^[^|]+\|[1-9][0-9]*(?:\|[1-9][0-9]*)?$') {
        throw 'The catalog refresh receipt requires the exact workflow run identity.'
    }
    $registry = Get-HciEnvironmentRegistry -Context $Context -RequireOwner
    $generation = [string] $registry.tags['avm-generation']
    if ($registry.tags['avm-state'] -cne 'Preparing' -or
        $registry.tags['avm-image-state'] -cne 'Ready' -or
        $registry.tags['avm-foundation-state'] -cne 'Provisioned' -or
        $generation -cnotmatch '^[a-f0-9]{32}$') {
        throw 'The catalog refresh receipt requires the exact preparing fixture with ready image and provisioned foundation.'
    }
    $store = Get-HciImageReceiptStore -Context $Context -StorageAccountName $StorageAccountName
    $binding = [ordered] @{
        version = '1'
        storeResourceId = $store.ContainerResourceId
        tenantId = $Context.TenantId
        subscriptionId = $Context.SubscriptionId
        owner = $Context.Owner
        generation = $generation
        runIdentity = $RunIdentity
        contract = $Context.Tags['avm-contract']
        catalogResourceId = $CatalogResourceId
    }
    return @{
        Endpoint = $store.Endpoint
        TenantId = $Context.TenantId
        ClientId = $store.ClientId
        PrincipalId = $store.PrincipalId
        Binding = $binding
        PathPrefix = 'catalog-refresh'
        Key = Get-HciEnvironmentKey -Value "$($CatalogResourceId.ToLowerInvariant())|$generation|$($Context.Owner)"
    }
}

function Assert-HciCatalogRefreshReceiptRecord {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [System.Collections.IDictionary] $Record,
        [Parameter(Mandatory)] [System.Collections.IDictionary] $Binding
    )

    $recordNames = @($Record.Keys | Sort-Object)
    $expectedRecordNames = $Record.state -ceq 'Pending' ? @('binding', 'state') : @('binding', 'operation', 'state')
    if ($Record.state -cnotin @('Pending', 'Accepted') -or
        ($recordNames -join ',') -cne (@($expectedRecordNames | Sort-Object) -join ',') -or
        (ConvertTo-HciCanonicalJson -Json ($Record.binding | ConvertTo-Json -Depth 10 -Compress)) -cne
            (ConvertTo-HciCanonicalJson -Json ($Binding | ConvertTo-Json -Depth 10 -Compress))) {
        throw 'The catalog refresh receipt has an unexpected state, binding, or fields.'
    }
    if ($Record.state -ceq 'Accepted') {
        $operation = $Record.operation
        $operationNames = @('catalogResourceId', 'operationId', 'operationUri', 'operationUriHash', 'responseStatus', 'submittedAtUtc')
        if ($operation -isnot [System.Collections.IDictionary] -or
            (@($operation.Keys | Sort-Object) -join ',') -cne (@($operationNames | Sort-Object) -join ',')) {
            throw 'The accepted catalog refresh receipt has unexpected operation fields.'
        }
        if ($operation.catalogResourceId -cne $Binding.catalogResourceId -or
            $operation.operationId -cnotmatch '^[0-9a-fA-F-]{36}$' -or
            $operation.operationUri -isnot [string] -or
            $operation.operationUriHash -cnotmatch '^[a-f0-9]{64}$') {
            throw 'The accepted catalog refresh receipt does not match its exact resource and operation.'
        }
    }
}

function Start-HciCatalogRefreshReceipt {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory)] [hashtable] $Store,
        [string] $CatalogState,
        [switch] $OpenExistingOnly
    )

    if (-not $PSCmdlet.ShouldProcess($Store.Key, 'Create and verify the protected Pending catalog refresh receipt')) {
        throw 'The protected catalog refresh receipt was not created; no catalog write may be submitted.'
    }
    try {
        $existing = Invoke-HciImageReceiptRequest -Store $Store -Operation Open
        try {
            $record = ConvertFrom-HciPrivateJson -Value $existing.Body
            Assert-HciCatalogRefreshReceiptRecord -Record $record -Binding $Store.Binding
            if ($record.state -cne 'Accepted') {
                throw 'The protected catalog refresh receipt is Pending; the prior submission is uncertain and cannot be retried.'
            }
            return @{
                Created = $false
                ETag = $existing.ETag
                Record = $existing.Body.Copy()
            }
        } finally {
            $existing.Body.Dispose()
            $record = $null
        }
    } catch {
        if ($_.Exception.Message -cnotmatch 'HTTP 404') { throw }
    }
    if ($OpenExistingOnly) { return $null }
    if ($CatalogState -cne 'Failed') {
        throw 'A new catalog refresh requires the exact catalog in terminal Failed state.'
    }
    $json = ConvertTo-HciCanonicalJson -Json (
        @{ binding = $Store.Binding; state = 'Pending' } | ConvertTo-Json -Depth 10 -Compress
    )
    $body = ConvertTo-HciPrivateValue $json
    try {
        try {
            $created = Invoke-HciImageReceiptRequest -Store $Store -Operation Create -Body $body
            $readback = Invoke-HciImageReceiptRequest -Store $Store -Operation Read -ETag $created.ETag
            try {
                $plain = [pscredential]::new('receipt', $readback.Body).GetNetworkCredential().Password
                $record = ConvertFrom-HciPrivateJson -Value $readback.Body
                Assert-HciCatalogRefreshReceiptRecord -Record $record -Binding $Store.Binding
                $expectedHash = Get-HciEnvironmentKey -Value $json
                $canonicalHash = Get-HciEnvironmentKey -Value (ConvertTo-HciCanonicalJson -Json $plain)
                if ($expectedHash -cne (Get-HciEnvironmentKey -Value $plain) -and $expectedHash -cne $canonicalHash) {
                    throw 'The protected catalog refresh receipt content changed.'
                }
                if ($record.state -cne 'Pending') {
                    throw 'The protected catalog refresh receipt is not Pending.'
                }
                return @{ Created = $true; ETag = $created.ETag }
            } finally {
                $plain = $null
                $record = $null
                $readback.Body.Dispose()
            }
        } catch {
            if ($_.Exception.Message -cnotmatch 'HTTP 409') { throw }
            $existing = Invoke-HciImageReceiptRequest -Store $Store -Operation Open
            try {
                $record = ConvertFrom-HciPrivateJson -Value $existing.Body
                Assert-HciCatalogRefreshReceiptRecord -Record $record -Binding $Store.Binding
                if ($record.state -cne 'Accepted') {
                    throw 'The protected catalog refresh receipt is Pending; the prior submission is uncertain and cannot be retried.'
                }
                return @{
                    Created = $false
                    ETag = $existing.ETag
                    Record = $existing.Body.Copy()
                }
            } finally {
                $existing.Body.Dispose()
                $record = $null
            }
        }
    } finally {
        $body.Dispose()
    }
}

function Set-HciCatalogRefreshReceipt {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory)] [hashtable] $Store,
        [Parameter(Mandatory)] [string] $PendingETag,
        [Parameter(Mandatory)] [securestring] $OperationUri,
        [Parameter(Mandatory)] [string] $OperationId,
        [Parameter(Mandatory)] [int] $ResponseStatus
    )

    $operationPlain = $null
    try {
        $operationPlain = [pscredential]::new('operation', $OperationUri).GetNetworkCredential().Password
        $operation = [ordered] @{
            catalogResourceId = $Store.Binding.catalogResourceId
            operationId = $OperationId
            operationUri = $operationPlain
            operationUriHash = Get-HciImageOperationHash -OperationUri $OperationUri
            responseStatus = $ResponseStatus
            submittedAtUtc = [datetimeoffset]::UtcNow.ToString('o')
        }
        $json = ConvertTo-HciCanonicalJson -Json (
            @{ binding = $Store.Binding; state = 'Accepted'; operation = $operation } |
                ConvertTo-Json -Depth 10 -Compress
        )
        if (-not $PSCmdlet.ShouldProcess($Store.Key, 'Persist and verify the accepted protected catalog refresh receipt')) {
            throw 'The accepted catalog refresh receipt was not persisted. Do not retry the catalog PUT.'
        }
        $hash = Get-HciEnvironmentKey -Value $json
        $body = ConvertTo-HciPrivateValue $json
        $accepted = Invoke-HciImageReceiptRequest -Store $Store -Operation Replace -ETag $PendingETag -Body $body
        $readback = Invoke-HciImageReceiptRequest -Store $Store -Operation Read -ETag $accepted.ETag
        try {
            $plain = [pscredential]::new('receipt', $readback.Body).GetNetworkCredential().Password
            $record = ConvertFrom-HciPrivateJson -Value $readback.Body
            Assert-HciCatalogRefreshReceiptRecord -Record $record -Binding $Store.Binding
            $canonicalHash = Get-HciEnvironmentKey -Value (ConvertTo-HciCanonicalJson -Json $plain)
            if ($hash -cne (Get-HciEnvironmentKey -Value $plain) -and $hash -cne $canonicalHash) {
                throw 'The catalog refresh receipt changed after persistence.'
            }
            return $readback.Body.Copy()
        } finally {
            $plain = $null
            $record = $null
            $readback.Body.Dispose()
        }
    } finally {
        $operationPlain = $null
        $operation = $null
        $json = $null
        if ($body -is [securestring]) { $body.Dispose() }
    }
}

function ConvertTo-HciCanonicalJson {
    [CmdletBinding()]
    param ([Parameter(Mandatory)] [string] $Json)

    $document = [Text.Json.JsonDocument]::Parse($Json)
    $serialize = {
        param ([Text.Json.JsonElement] $Value)

        if ($Value.ValueKind -eq [Text.Json.JsonValueKind]::Object) {
            $names = @($Value.EnumerateObject() | ForEach-Object Name)
            [array]::Sort($names, [StringComparer]::Ordinal)
            $members = foreach ($name in $names) {
                "$($name | ConvertTo-Json -Compress):$(& $serialize $Value.GetProperty($name))"
            }
            return "{$($members -join ',')}"
        }
        if ($Value.ValueKind -eq [Text.Json.JsonValueKind]::Array) {
            $items = foreach ($item in $Value.EnumerateArray()) { & $serialize $item }
            return "[$($items -join ',')]"
        }
        return $Value.GetRawText()
    }
    try {
        return & $serialize $document.RootElement
    } finally {
        $document.Dispose()
    }
}

function Assert-HciImageReceiptRecord {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [System.Collections.IDictionary] $Record,
        [Parameter(Mandatory)] [System.Collections.IDictionary] $Binding
    )

    $recordNames = @($Record.Keys | Sort-Object)
    $expectedRecordNames = $Record.state -ceq 'Pending' ? @('binding', 'state') : @('binding', 'operation', 'state')
    $expectedRecordNames = @($expectedRecordNames | Sort-Object)
    if ($Record.state -cnotin @('Pending', 'Accepted') -or
        ($recordNames -join ',') -cne ($expectedRecordNames -join ',')) {
        throw 'The HCI receipt has an unexpected state or fields.'
    }
    if ($Record.binding -isnot [System.Collections.IDictionary] -or
        ((ConvertTo-HciCanonicalJson -Json ($Record.binding | ConvertTo-Json -Depth 10 -Compress)) -cne
            (ConvertTo-HciCanonicalJson -Json ($Binding | ConvertTo-Json -Depth 10 -Compress)))) {
        throw 'The HCI receipt owner, generation, run, resources, source or original deadline changed.'
    }
    if ($Record.state -ceq 'Accepted') {
        $operationNames = @($Record.operation.Keys | Sort-Object)
        $expectedOperationNames = @(
            'completionMode', 'deadline', 'imageTemplateResourceId', 'imageVersionResourceId',
            'observedRunStartTime', 'operationId', 'operationUri', 'operationUriHash',
            'pollNotBeforeUtc', 'previousRunStartTime', 'requiredRegions', 'responseStatus', 'retryAfterSeconds'
        ) | Sort-Object
        if ($Record.operation -isnot [System.Collections.IDictionary] -or
            ($operationNames -join ',') -cne ($expectedOperationNames -join ',')) {
            throw 'The accepted HCI receipt has unexpected operation fields.'
        }
    }
}

function Confirm-HciImageReceipt {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Store,
        [Parameter(Mandatory)] [string] $ETag,
        [Parameter(Mandatory)] [string] $Hash
    )

    $readback = Invoke-HciImageReceiptRequest -Store $Store -Operation Read -ETag $ETag
    try {
        $plain = [pscredential]::new('receipt', $readback.Body).GetNetworkCredential().Password
        $record = ConvertFrom-HciPrivateJson -Value $readback.Body
        Assert-HciImageReceiptRecord -Record $record -Binding $Store.Binding
        $canonicalHash = Get-HciEnvironmentKey -Value (ConvertTo-HciCanonicalJson -Json $plain)
        if ($Hash -cne (Get-HciEnvironmentKey -Value $plain) -and $Hash -cne $canonicalHash) {
            throw 'The HCI receipt content changed; no build may be submitted or resumed.'
        }
        return $readback.Body.Copy()
    } finally {
        $plain = $null
        $record = $null
        if ($readback.Body -is [securestring]) { $readback.Body.Dispose() }
    }
}

function New-HciImageReceipt {
    [CmdletBinding(SupportsShouldProcess)]
    param ([Parameter(Mandatory)] [hashtable] $Store)

    if (-not $PSCmdlet.ShouldProcess($Store.Key, 'Create and verify the private Pending HCI receipt')) {
        throw 'The private Pending receipt was not created; no image build may be submitted.'
    }
    $json = ConvertTo-HciCanonicalJson -Json (
        @{ binding = $Store.Binding; state = 'Pending' } | ConvertTo-Json -Depth 10 -Compress
    )
    $body = ConvertTo-HciPrivateValue $json
    $confirmed = $null
    try {
        try {
            $created = Invoke-HciImageReceiptRequest -Store $Store -Operation Create -Body $body
        } catch {
            if ($_.Exception.Message -cnotmatch 'HTTP 409') { throw }
            $existing = Invoke-HciImageReceiptRequest -Store $Store -Operation Open
            try {
                $created = @{ ETag = $existing.ETag }
            } finally {
                if ($existing.Body -is [securestring]) { $existing.Body.Dispose() }
            }
        }
        $confirmed = Confirm-HciImageReceipt -Store $Store -ETag $created.ETag -Hash (Get-HciEnvironmentKey -Value $json)
        $record = ConvertFrom-HciPrivateJson -Value $confirmed
        if ($record.state -cne 'Pending') { throw 'The HCI receipt is not the newly created Pending record.' }
        return @{ ETag = $created.ETag }
    } finally {
        if ($confirmed) { $confirmed.Dispose() }
        $body.Dispose()
    }
}

function Set-HciImageReceipt {
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory)] [hashtable] $Store,
        [Parameter(Mandatory)] [string] $PendingETag,
        [Parameter(Mandatory)] [securestring] $OperationReceipt
    )

    $operation = ConvertFrom-HciPrivateJson -Value $OperationReceipt
    if ($operation.imageTemplateResourceId -cne $Store.Binding.imageTemplateResourceId -or
        $operation.imageVersionResourceId -cne $Store.Binding.imageVersionResourceId -or
        $operation.deadline -cne $Store.Binding.deadline -or
        ($operation.requiredRegions -join ',') -cne ($Store.Binding.requiredRegions -join ',')) {
        throw 'The accepted image operation does not match its private Pending receipt.'
    }
    if (-not $PSCmdlet.ShouldProcess($Store.Key, 'Persist and verify the accepted private HCI receipt')) {
        throw 'The accepted receipt was not persisted. Do not resubmit the image build.'
    }
    $json = ConvertTo-HciCanonicalJson -Json (
        @{ binding = $Store.Binding; state = 'Accepted'; operation = $operation } | ConvertTo-Json -Depth 10 -Compress
    )
    $hash = Get-HciEnvironmentKey -Value $json
    $body = ConvertTo-HciPrivateValue $json
    $confirmed = $null
    try {
        $accepted = Invoke-HciImageReceiptRequest -Store $Store -Operation Replace -ETag $PendingETag -Body $body
        $confirmed = Confirm-HciImageReceipt -Store $Store -ETag $accepted.ETag -Hash $hash
        $record = ConvertFrom-HciPrivateJson -Value $confirmed
        if ($record.state -cne 'Accepted') { throw 'The private image receipt was not accepted.' }
        return @{ ETag = $accepted.ETag; Hash = $hash; Key = $Store.Key }
    } finally {
        $json = $null
        $operation = $null
        $record = $null
        if ($confirmed) { $confirmed.Dispose() }
        $body.Dispose()
    }
}

function Get-HciImageReceipt {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [hashtable] $Store,
        [Parameter(Mandatory)] [hashtable] $Tags
    )

    if ($Tags['avm-image-receipt'] -cne $Store.Key -or $Tags['avm-image-hash'] -cnotmatch '^[a-f0-9]{64}$') {
        throw 'The image has no matching private receipt reference; an old or uncertain operation cannot be adopted.'
    }
    $confirmed = Confirm-HciImageReceipt -Store $Store -ETag $Tags['avm-image-etag'] -Hash $Tags['avm-image-hash']
    try {
        $record = ConvertFrom-HciPrivateJson -Value $confirmed
        if ($record.state -cne 'Accepted' -or
            $record.operation.operationId -cne $Tags['avm-image-operation'] -or
            $record.operation.observedRunStartTime -cne $Tags['avm-image-start'] -or
            $record.operation.previousRunStartTime -cne $Tags['avm-image-previous']) {
            throw 'The private HCI receipt does not match the recorded image run.'
        }
        return ConvertTo-HciPrivateValue ($record.operation | ConvertTo-Json -Depth 10 -Compress)
    } finally {
        $record = $null
        $confirmed.Dispose()
    }
}
