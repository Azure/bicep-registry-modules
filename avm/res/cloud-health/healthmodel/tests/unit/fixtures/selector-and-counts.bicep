// Unit fixture (not an e2e deployment scenario): compiled-only, used by tests/unit/module.tests.ps1 to inspect
// the public ARM contract with concrete literal values - unequal counts across all 5 child families and both
// relationship selector routes bound to distinct targets.
targetScope = 'resourceGroup'

module testDeployment '../../../main.bicep' = {
  name: 'unit-test-selector'
  params: {
    name: 'chhunittest01'
    authenticationSettings: [
      { name: 'auth', managedIdentityName: 'SystemAssigned' }
      { name: 'logs-auth', managedIdentityName: 'SystemAssigned' }
    ]
    discoveryRules: [
      {
        name: 'vmrule'
        authenticationSettingName: 'auth'
        specification: {
          kind: 'ResourceGraphQuery'
          resourceGraphQuery: 'Resources | where type == \'microsoft.compute/virtualmachines\' | project id'
        }
      }
      {
        name: 'sarule'
        authenticationSettingName: 'auth'
        specification: {
          kind: 'ApplicationInsightsTopology'
          applicationInsightsResourceId: '/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/fixture/providers/Microsoft.Insights/components/fixture'
        }
      }
    ]
    entities: [
      { name: 'platformroot' }
      {
        name: 'manualchild'
        signalGroups: {
          azureResource: {
            authenticationSetting: 'auth'
            azureResourceId: '/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/fixture/providers/Microsoft.Compute/virtualMachines/fixture'
            signals: [
              { name: 'cpu-signal', signalKind: 'AzureResourceMetric', signalDefinitionName: 'cpuHighSignalDef' }
            ]
          }
          azureLogAnalytics: {
            authenticationSetting: 'logs-auth'
            logAnalyticsWorkspaceResourceId: '/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/fixture/providers/Microsoft.OperationalInsights/workspaces/fixture'
            signals: [
              { name: 'log-signal', signalKind: 'LogAnalyticsQuery', signalDefinitionName: 'logErrorSignalDef' }
            ]
          }
        }
        signalAggregationGroups: [
          {
            name: 'entity-signals'
            aggregationType: 'BestOf'
            members: [
              'cpu-signal'
              'log-signal'
            ]
          }
        ]
        alerts: {
          degraded: {
            severity: 'Sev2'
            description: 'Entity degraded'
          }
          unhealthy: {
            severity: 'Sev1'
            description: 'Entity unhealthy'
          }
        }
      }
    ]
    relationships: [
      {
        name: 'rootToVms'
        parentEntityName: 'platformroot'
        childType: 'DiscoveryRule'
        childDiscoveryRuleName: 'vmrule'
      }
      {
        name: 'rootToStorage'
        parentEntityName: 'platformroot'
        childType: 'DiscoveryRule'
        childDiscoveryRuleName: 'sarule'
      }
      {
        name: 'rootToManual'
        parentEntityName: 'platformroot'
        childType: 'Entity'
        childEntityName: 'manualchild'
      }
    ]
    signalDefinitions: [
      {
        name: 'cpuHighSignalDef'
        properties: {
          signalKind: 'AzureResourceMetric'
          metricName: 'Percentage CPU'
          metricNamespace: 'microsoft.compute/virtualmachines'
          aggregationType: 'Average'
          timeGrain: 'PT5M'
          evaluationRules: { unhealthyRule: { operator: 'GreaterThan', threshold: 90 } }
        }
      }
      {
        name: 'logErrorSignalDef'
        properties: {
          signalKind: 'LogAnalyticsQuery'
          queryText: 'print errors = 1'
          evaluationRules: { unhealthyRule: { operator: 'GreaterThan', threshold: 0 } }
        }
      }
    ]
  }
}
