$ErrorActionPreference = 'Stop'
$deadline = (Get-Date).AddMinutes(20)
do {
    $response = Invoke-AzRestMethod -Path "$($env:FLUX_RESOURCE_ID)?api-version=2025-04-01" -Method GET
    if ($response.StatusCode -eq 403) {
        Write-Output 'Waiting for the test Reader assignment to propagate.'
    }
    elseif ($response.StatusCode -eq 200) {
        $properties = ($response.Content | ConvertFrom-Json).properties
        Write-Output "Flux provisioning: $($properties.provisioningState); compliance: $($properties.complianceState)"
        if ($properties.provisioningState -eq 'Failed') {
            throw 'Flux configuration provisioning failed.'
        }
        if ($properties.provisioningState -eq 'Succeeded' -and $properties.complianceState -eq 'Compliant') {
            Write-Output 'Flux reconciled the namespace manifests after init and idem.'
            return
        }
    }
    else {
        throw "Reading the Flux configuration failed with HTTP $($response.StatusCode): $($response.Content)"
    }
    Start-Sleep -Seconds 30
} while ((Get-Date) -lt $deadline)
throw 'Flux did not reach Succeeded and Compliant within 20 minutes.'
