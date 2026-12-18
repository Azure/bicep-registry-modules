param (
    [Parameter(Mandatory = $false)]
    [hashtable] $TestInputData = @{}
)

Describe 'Bicep Landing Zone (Sub) Vending Tests' {

    BeforeAll {
        $subscriptionId = $TestInputData.DeploymentOutputs.createdSubId.Value
        $managementGroupId = $TestInputData.DeploymentOutputs.deploymentManagementGroupId.Value
        $namePrefix = $TestInputData.DeploymentOutputs.namePrefix.Value
        $serviceShort = $TestInputData.DeploymentOutputs.serviceShort.Value
        $location = $TestInputData.DeploymentOutputs.resourceLocation.Value
        $user = Get-AzADUser -DisplayName 'AVM CI Validation User 001'
        Update-AzConfig -DisplayBreakingChangeWarning $false
        Select-AzSubscription -subscriptionId $subscriptionId
    }

    Context 'Subscription Tests' {
        BeforeAll {
            $sub = Get-AzSubscription -SubscriptionId $subscriptionId -ErrorAction SilentlyContinue
        }

        It 'Should have a Subscription with the correct name' {
            $sub.Name | Should -BeLike "dep-sub-blzv-tests-$namePrefix-$serviceShort*"
        }

        It 'Should have a Subscription that is enabled' {
            $sub.State | Should -Be 'Enabled'
        }

        It "Should have a Subscription that is a child of the Management Group with the ID of '$managementGroupId'" {
            $mgAssociation = Get-AzManagementGroupSubscription -SubscriptionId $subscriptionId -GroupId $managementGroupId -ErrorAction SilentlyContinue
            $mgAssociation.Id | Should -Be "/providers/Microsoft.Management/managementGroups/$managementGroupId/subscriptions/$subscriptionId"
        }
    }

    Context 'Hub Spoke - Resource Group Tests' {
        BeforeAll {
            $rsg = Get-AzResourceGroup -Name "rsg-$location-net-hs-$namePrefix-$serviceShort" -ErrorAction SilentlyContinue
        }

        It 'Should have a Resource Group with the correct name' {
            $rsg.ResourceGroupName | Should -Be "rsg-$location-net-hs-$namePrefix-$serviceShort"
        }

        It 'Should have a Resource Group with the correct location' {
            $rsg.Location | Should -Be $location
        }
    }
    Context 'Networking - Route Table Tests' {
        BeforeAll {
            $routeTableResourceGroupName = "rsg-$location-net-rt-$namePrefix-$serviceShort"
            $routeTable1 = Get-AzRouteTable -ResourceGroupName $routeTableResourceGroupName -Name "rt-$location-hs-$namePrefix-$serviceShort-1" -ErrorAction Stop
            $routeTable2 = Get-AzRouteTable -ResourceGroupName $routeTableResourceGroupName -Name "rt-$location-hs-$namePrefix-$serviceShort-2" -ErrorAction Stop
            $routeTable3 = Get-AzRouteTable -ResourceGroupName $routeTableResourceGroupName -Name "rt-$location-hs-$namePrefix-$serviceShort-3" -ErrorAction Stop
        }

        It 'Should enable BGP route propagation by default' {
            $routeTable1 | Should -Not -BeNullOrEmpty
            $routeTable1.DisableBgpRoutePropagation | Should -BeFalse
        }

        It 'Should disable BGP route propagation when explicitly configured' {
            $routeTable2 | Should -Not -BeNullOrEmpty
            $routeTable2.DisableBgpRoutePropagation | Should -BeTrue
        }

        It 'Should enable BGP route propagation when explicitly configured' {
            $routeTable3 | Should -Not -BeNullOrEmpty
            $routeTable3.DisableBgpRoutePropagation | Should -BeFalse
        }
    }

    Context 'Networking - Hub Spoke Tests' {
        BeforeAll {
            $vnetHs = Get-AzVirtualNetwork -ResourceGroupName "rsg-$location-net-hs-$namePrefix-$serviceShort" -Name "vnet-$location-hs-$namePrefix-$serviceShort" -ErrorAction SilentlyContinue
            $additionalVnet1 = Get-AzVirtualNetwork -Name "vnet-$location-hs-$namePrefix-$serviceShort-1" -ErrorAction SilentlyContinue
            $additionalVnet2 = Get-AzVirtualNetwork -Name "vnet-$location-hs-$namePrefix-$serviceShort-2" -ErrorAction SilentlyContinue
            $vnetNsg = Get-AzNetworkSecurityGroup -Name "nsg-$location-hs-$namePrefix-$serviceShort-1" -ResourceGroupName "rsg-$location-net-hs-$namePrefix-$serviceShort-1"
            $natGw = Get-AzNatGateway -ResourceGroupName "rsg-$location-net-hs-$namePrefix-$serviceShort-2" -ErrorAction SilentlyContinue
        }

        It "Should have a Virtual Network in the correct Resource Group (rsg-$location-net-hs-$namePrefix-$serviceShort)" {
            $vnetHs.ResourceGroupName | Should -Be "rsg-$location-net-hs-$namePrefix-$serviceShort"
        }

        It "Should have a Virtual Network with the correct name (vnet-$location-hs-$namePrefix-$serviceShort)" {
            $vnetHs.Name | Should -Be "vnet-$location-hs-$namePrefix-$serviceShort"
            $additionalVnet1.Name | Should -Be "vnet-$location-hs-$namePrefix-$serviceShort-1"
            $additionalVnet2.Name | Should -Be "vnet-$location-hs-$namePrefix-$serviceShort-2"
        }

        It 'Should have a Virtual Network with the correct location' {
            $vnetHs.Location | Should -Be $location
        }

        It 'Should have a Virtual Network with the correct address space (10.110.0.0/16)' {
            $vnetHs.AddressSpace.AddressPrefixes | Should -Be '10.110.0.0/16'
            $additionalVnet1.AddressSpace.AddressPrefixes | Should -Be '10.120.0.0/16'
            $additionalVnet2.AddressSpace.AddressPrefixes | Should -Be '10.90.0.0/16'
        }

        It 'Should have a Virtual Network with DDoS protection disabled' {
            $vnetHs.EnableDdosProtection | Should -Be $false
            $vnetHs.ddosProtectionPlan | Should -BeNullOrEmpty
        }

        It "Should have a Virtual Network with a subnet created named 'app-subnet' with addressPrefix '10.110.1.0/24' and a route table associated" {
            $vnetHs.Subnets[0].Name | Should -Be 'app-subnet'
            $vnetHs.Subnets[0].AddressPrefix | Should -Be '10.110.1.0/24'
            $vnetHs.Subnets[0].RouteTable | Should -Not -BeNullOrEmpty
        }

        It 'Should have a Virtual Network with a Network Security Group (NSG) with one rule associated to app-subnet' {
            ($additionalVnet1.Subnets[0].NetworkSecurityGroupText | ConvertFrom-Json).Id | Should -Be $vnetNsg.Id
            ($vnetNsg.DefaultSecurityRulesText).Count | Should -Be 1
        }

        It 'Should have a NAT Gateway deployed with the correct name' {
            $natGw | Should -Not -BeNullOrEmpty
            $natGw.Name | Should -Be "natgw-$location-hs-$namePrefix-$serviceShort-2"
        }

        It "Should have a Virtual Network with a subnet with the correct name with addressPrefix '10.120.1.0/24' and a NAT gateway attached" {
            $additionalVnet2.Subnets[0].Name | Should -Be 'data-subnet'
            $additionalVnet2.Subnets[0].AddressPrefix | Should -Be '10.90.1.0/24'
            $additionalVnet2.Subnets[0].NatGateway | Should -Not -BeNullOrEmpty
        }

        It 'Should have a Virtual Network with 2 Virtual Network Peers' {
            $vnetHs.VirtualNetworkPeerings.Count | Should -Be 2
        }
    }
}
