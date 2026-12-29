param (
    [Parameter(Mandatory = $false)]
    [hashtable] $TestInputData = @{}
)

Describe 'Remote-first virtual network peering' {
    BeforeAll {
        $localId = $TestInputData.DeploymentOutputs.localPeeringResourceId.Value
        $remoteId = $TestInputData.DeploymentOutputs.remotePeeringResourceId.Value
        $localResponse = Invoke-AzRestMethod -Method GET -Path "${localId}?api-version=2026-03-01" -ErrorAction Stop
        $remoteResponse = Invoke-AzRestMethod -Method GET -Path "${remoteId}?api-version=2026-03-01" -ErrorAction Stop
        $localResponse.StatusCode | Should -Be 200
        $remoteResponse.StatusCode | Should -Be 200
        $localPeering = $localResponse.Content | ConvertFrom-Json -AsHashtable
        $remotePeering = $remoteResponse.Content | ConvertFrom-Json -AsHashtable
    }

    It 'Connects both peering directions' {
        $localPeering.properties.peeringState | Should -Be 'Connected'
        $remotePeering.properties.peeringState | Should -Be 'Connected'
    }

    It 'Preserves the distinct forwarding settings' {
        $localPeering.properties.allowForwardedTraffic | Should -BeTrue
        $remotePeering.properties.allowForwardedTraffic | Should -BeFalse
    }
}
