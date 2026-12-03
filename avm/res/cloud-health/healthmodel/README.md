# Health Model `[Microsoft.CloudHealth/healthmodels]`

Deploys an Azure Monitor health model.

You can reference the module as follows:
```bicep
module healthmodel 'br/public:avm/res/cloud-health/healthmodel:<version>' = {
  params: { (...) }
}
```
For examples, please refer to the [Usage Examples](#usage-examples) section.

## Navigation

- [Resource Types](#Resource-Types)
- [Usage examples](#Usage-examples)
- [Parameters](#Parameters)
- [Outputs](#Outputs)
- [Cross-referenced modules](#Cross-referenced-modules)
- [Data Collection](#Data-Collection)

## Resource Types

| Resource Type | API Version | References |
| :-- | :-- | :-- |
| `Microsoft.Authorization/locks` | 2020-05-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.authorization_locks.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Authorization/2020-05-01/locks)</li></ul> |
| `Microsoft.Authorization/roleAssignments` | 2022-04-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.authorization_roleassignments.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Authorization/2022-04-01/roleAssignments)</li></ul> |
| `Microsoft.CloudHealth/healthmodels` | 2026-11-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.cloudhealth_healthmodels.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.CloudHealth/2026-11-01/healthmodels)</li></ul> |
| `Microsoft.CloudHealth/healthmodels/authenticationsettings` | 2026-11-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.cloudhealth_healthmodels_authenticationsettings.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.CloudHealth/2026-11-01/healthmodels/authenticationsettings)</li></ul> |
| `Microsoft.CloudHealth/healthmodels/discoveryrules` | 2026-11-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.cloudhealth_healthmodels_discoveryrules.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.CloudHealth/2026-11-01/healthmodels/discoveryrules)</li></ul> |
| `Microsoft.CloudHealth/healthmodels/entities` | 2026-11-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.cloudhealth_healthmodels_entities.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.CloudHealth/2026-11-01/healthmodels/entities)</li></ul> |
| `Microsoft.CloudHealth/healthmodels/relationships` | 2026-11-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.cloudhealth_healthmodels_relationships.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.CloudHealth/2026-11-01/healthmodels/relationships)</li></ul> |
| `Microsoft.CloudHealth/healthmodels/signaldefinitions` | 2026-11-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.cloudhealth_healthmodels_signaldefinitions.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.CloudHealth/2026-11-01/healthmodels/signaldefinitions)</li></ul> |
| `Microsoft.Insights/diagnosticSettings` | 2021-05-01-preview | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.insights_diagnosticsettings.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Insights/2021-05-01-preview/diagnosticSettings)</li></ul> |

## Usage examples

The following section provides usage examples for the module, which were used to validate and deploy the module successfully. For a full reference, please review the module's test folder in its repository.

>**Note**: Each example lists all the required parameters first, followed by the rest - each in alphabetical order.

>**Note**: To reference the module, please use the following syntax `br/public:avm/res/cloud-health/healthmodel:<version>`.

- [Using only defaults](#example-1-using-only-defaults)
- [Using large parameter set](#example-2-using-large-parameter-set)
- [WAF-aligned](#example-3-waf-aligned)

### Example 1: _Using only defaults_

This instance deploys the module with the minimum set of required parameters.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/defaults]


<details>

<summary>via Bicep module</summary>

```bicep
module healthmodel 'br/public:avm/res/cloud-health/healthmodel:<version>' = {
  params: {
    // Required parameters
    name: 'chhmin001'
    // Non-required parameters
    location: '<location>'
  }
}
```

</details>
<p>

<details>

<summary>via JSON parameters file</summary>

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    // Required parameters
    "name": {
      "value": "chhmin001"
    },
    // Non-required parameters
    "location": {
      "value": "<location>"
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/res/cloud-health/healthmodel:<version>'

// Required parameters
param name = 'chhmin001'
// Non-required parameters
param location = '<location>'
```

</details>
<p>

### Example 2: _Using large parameter set_

Deploys most module features. It uses unequal child counts and both relationship routes.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/max]


<details>

<summary>via Bicep module</summary>

```bicep
module healthmodel 'br/public:avm/res/cloud-health/healthmodel:<version>' = {
  params: {
    // Required parameters
    name: 'chhmax001'
    // Non-required parameters
    authenticationSettings: [
      {
        managedIdentityName: 'SystemAssigned'
        name: 'sharedauth'
      }
    ]
    diagnosticSettings: [
      {
        name: 'customSetting'
        workspaceResourceId: '<workspaceResourceId>'
      }
    ]
    discoveryRules: [
      {
        addRecommendedSignals: 'Enabled'
        authenticationSettingName: 'sharedauth'
        discoverRelationships: 'Disabled'
        name: 'vmrule'
        specification: {
          kind: 'ResourceGraphQuery'
          resourceGraphQuery: 'Resources | where type == \'microsoft.compute/virtualmachines\' | project id'
        }
      }
      {
        addRecommendedSignals: 'Enabled'
        addResourceHealthSignal: 'Enabled'
        authenticationSettingName: 'sharedauth'
        discoverRelationships: 'Disabled'
        name: 'sarule'
        specification: {
          kind: 'ResourceGraphQuery'
          resourceGraphQuery: 'Resources | where type == \'microsoft.storage/storageaccounts\' | project id'
        }
      }
    ]
    entities: [
      {
        alerts: {
          degraded: {
            description: 'Platform degraded'
            severity: 'Sev2'
          }
          unhealthy: {
            description: 'Platform unhealthy'
            severity: 'Sev1'
          }
        }
        displayName: 'Platform Root'
        healthObjective: 99
        impact: 'Standard'
        name: 'platformroot'
        signalAggregationGroups: [
          {
            aggregationType: 'BestOf'
            ignoreUnknown: true
            members: [
              'declared-signal'
            ]
            name: 'platform-signals'
          }
        ]
        signalGroups: {
          dependencies: {
            aggregationType: 'BestOf'
            ignoreUnknown: true
          }
        }
      }
      {
        displayName: 'Manually Tracked Dependency'
        impact: 'Limited'
        name: 'manualchild'
      }
    ]
    location: '<location>'
    lock: {
      kind: 'CanNotDelete'
      name: 'myCustomLockName'
    }
    managedIdentities: {
      systemAssigned: true
    }
    relationships: [
      {
        childDiscoveryRuleName: 'vmrule'
        childType: 'DiscoveryRule'
        name: 'rootToVms'
        parentEntityName: 'platformroot'
      }
      {
        childDiscoveryRuleName: 'sarule'
        childType: 'DiscoveryRule'
        name: 'rootToStorage'
        parentEntityName: 'platformroot'
      }
      {
        childEntityName: 'manualchild'
        childType: 'Entity'
        name: 'rootToManual'
        parentEntityName: 'platformroot'
      }
    ]
    roleAssignments: [
      {
        principalId: '<principalId>'
        roleDefinitionIdOrName: 'Reader'
      }
    ]
    signalDefinitions: [
      {
        name: 'cpuHighSignalDef'
        properties: {
          aggregationType: 'Average'
          displayName: 'High CPU'
          evaluationRules: {
            unhealthyRule: {
              operator: 'GreaterThan'
              threshold: 90
            }
          }
          metricName: 'Percentage CPU'
          metricNamespace: 'microsoft.compute/virtualmachines'
          signalKind: 'AzureResourceMetric'
          timeGrain: 'PT5M'
        }
      }
      {
        name: 'heartbeatSignalDef'
        properties: {
          displayName: 'Missing Heartbeat'
          evaluationRules: {
            unhealthyRule: {
              operator: 'LessThan'
              threshold: 1
            }
          }
          queryText: 'Heartbeat | summarize count()'
          signalKind: 'LogAnalyticsQuery'
        }
      }
    ]
    tags: {
      Environment: 'Non-Prod'
      'hidden-title': 'This is visible in the resource name'
      Role: 'DeploymentValidation'
    }
  }
}
```

</details>
<p>

<details>

<summary>via JSON parameters file</summary>

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    // Required parameters
    "name": {
      "value": "chhmax001"
    },
    // Non-required parameters
    "authenticationSettings": {
      "value": [
        {
          "managedIdentityName": "SystemAssigned",
          "name": "sharedauth"
        }
      ]
    },
    "diagnosticSettings": {
      "value": [
        {
          "name": "customSetting",
          "workspaceResourceId": "<workspaceResourceId>"
        }
      ]
    },
    "discoveryRules": {
      "value": [
        {
          "addRecommendedSignals": "Enabled",
          "authenticationSettingName": "sharedauth",
          "discoverRelationships": "Disabled",
          "name": "vmrule",
          "specification": {
            "kind": "ResourceGraphQuery",
            "resourceGraphQuery": "Resources | where type == \"microsoft.compute/virtualmachines\" | project id"
          }
        },
        {
          "addRecommendedSignals": "Enabled",
          "addResourceHealthSignal": "Enabled",
          "authenticationSettingName": "sharedauth",
          "discoverRelationships": "Disabled",
          "name": "sarule",
          "specification": {
            "kind": "ResourceGraphQuery",
            "resourceGraphQuery": "Resources | where type == \"microsoft.storage/storageaccounts\" | project id"
          }
        }
      ]
    },
    "entities": {
      "value": [
        {
          "alerts": {
            "degraded": {
              "description": "Platform degraded",
              "severity": "Sev2"
            },
            "unhealthy": {
              "description": "Platform unhealthy",
              "severity": "Sev1"
            }
          },
          "displayName": "Platform Root",
          "healthObjective": 99,
          "impact": "Standard",
          "name": "platformroot",
          "signalAggregationGroups": [
            {
              "aggregationType": "BestOf",
              "ignoreUnknown": true,
              "members": [
                "declared-signal"
              ],
              "name": "platform-signals"
            }
          ],
          "signalGroups": {
            "dependencies": {
              "aggregationType": "BestOf",
              "ignoreUnknown": true
            }
          }
        },
        {
          "displayName": "Manually Tracked Dependency",
          "impact": "Limited",
          "name": "manualchild"
        }
      ]
    },
    "location": {
      "value": "<location>"
    },
    "lock": {
      "value": {
        "kind": "CanNotDelete",
        "name": "myCustomLockName"
      }
    },
    "managedIdentities": {
      "value": {
        "systemAssigned": true
      }
    },
    "relationships": {
      "value": [
        {
          "childDiscoveryRuleName": "vmrule",
          "childType": "DiscoveryRule",
          "name": "rootToVms",
          "parentEntityName": "platformroot"
        },
        {
          "childDiscoveryRuleName": "sarule",
          "childType": "DiscoveryRule",
          "name": "rootToStorage",
          "parentEntityName": "platformroot"
        },
        {
          "childEntityName": "manualchild",
          "childType": "Entity",
          "name": "rootToManual",
          "parentEntityName": "platformroot"
        }
      ]
    },
    "roleAssignments": {
      "value": [
        {
          "principalId": "<principalId>",
          "roleDefinitionIdOrName": "Reader"
        }
      ]
    },
    "signalDefinitions": {
      "value": [
        {
          "name": "cpuHighSignalDef",
          "properties": {
            "aggregationType": "Average",
            "displayName": "High CPU",
            "evaluationRules": {
              "unhealthyRule": {
                "operator": "GreaterThan",
                "threshold": 90
              }
            },
            "metricName": "Percentage CPU",
            "metricNamespace": "microsoft.compute/virtualmachines",
            "signalKind": "AzureResourceMetric",
            "timeGrain": "PT5M"
          }
        },
        {
          "name": "heartbeatSignalDef",
          "properties": {
            "displayName": "Missing Heartbeat",
            "evaluationRules": {
              "unhealthyRule": {
                "operator": "LessThan",
                "threshold": 1
              }
            },
            "queryText": "Heartbeat | summarize count()",
            "signalKind": "LogAnalyticsQuery"
          }
        }
      ]
    },
    "tags": {
      "value": {
        "Environment": "Non-Prod",
        "hidden-title": "This is visible in the resource name",
        "Role": "DeploymentValidation"
      }
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/res/cloud-health/healthmodel:<version>'

// Required parameters
param name = 'chhmax001'
// Non-required parameters
param authenticationSettings = [
  {
    managedIdentityName: 'SystemAssigned'
    name: 'sharedauth'
  }
]
param diagnosticSettings = [
  {
    name: 'customSetting'
    workspaceResourceId: '<workspaceResourceId>'
  }
]
param discoveryRules = [
  {
    addRecommendedSignals: 'Enabled'
    authenticationSettingName: 'sharedauth'
    discoverRelationships: 'Disabled'
    name: 'vmrule'
    specification: {
      kind: 'ResourceGraphQuery'
      resourceGraphQuery: 'Resources | where type == \'microsoft.compute/virtualmachines\' | project id'
    }
  }
  {
    addRecommendedSignals: 'Enabled'
    addResourceHealthSignal: 'Enabled'
    authenticationSettingName: 'sharedauth'
    discoverRelationships: 'Disabled'
    name: 'sarule'
    specification: {
      kind: 'ResourceGraphQuery'
      resourceGraphQuery: 'Resources | where type == \'microsoft.storage/storageaccounts\' | project id'
    }
  }
]
param entities = [
  {
    alerts: {
      degraded: {
        description: 'Platform degraded'
        severity: 'Sev2'
      }
      unhealthy: {
        description: 'Platform unhealthy'
        severity: 'Sev1'
      }
    }
    displayName: 'Platform Root'
    healthObjective: 99
    impact: 'Standard'
    name: 'platformroot'
    signalAggregationGroups: [
      {
        aggregationType: 'BestOf'
        ignoreUnknown: true
        members: [
          'declared-signal'
        ]
        name: 'platform-signals'
      }
    ]
    signalGroups: {
      dependencies: {
        aggregationType: 'BestOf'
        ignoreUnknown: true
      }
    }
  }
  {
    displayName: 'Manually Tracked Dependency'
    impact: 'Limited'
    name: 'manualchild'
  }
]
param location = '<location>'
param lock = {
  kind: 'CanNotDelete'
  name: 'myCustomLockName'
}
param managedIdentities = {
  systemAssigned: true
}
param relationships = [
  {
    childDiscoveryRuleName: 'vmrule'
    childType: 'DiscoveryRule'
    name: 'rootToVms'
    parentEntityName: 'platformroot'
  }
  {
    childDiscoveryRuleName: 'sarule'
    childType: 'DiscoveryRule'
    name: 'rootToStorage'
    parentEntityName: 'platformroot'
  }
  {
    childEntityName: 'manualchild'
    childType: 'Entity'
    name: 'rootToManual'
    parentEntityName: 'platformroot'
  }
]
param roleAssignments = [
  {
    principalId: '<principalId>'
    roleDefinitionIdOrName: 'Reader'
  }
]
param signalDefinitions = [
  {
    name: 'cpuHighSignalDef'
    properties: {
      aggregationType: 'Average'
      displayName: 'High CPU'
      evaluationRules: {
        unhealthyRule: {
          operator: 'GreaterThan'
          threshold: 90
        }
      }
      metricName: 'Percentage CPU'
      metricNamespace: 'microsoft.compute/virtualmachines'
      signalKind: 'AzureResourceMetric'
      timeGrain: 'PT5M'
    }
  }
  {
    name: 'heartbeatSignalDef'
    properties: {
      displayName: 'Missing Heartbeat'
      evaluationRules: {
        unhealthyRule: {
          operator: 'LessThan'
          threshold: 1
        }
      }
      queryText: 'Heartbeat | summarize count()'
      signalKind: 'LogAnalyticsQuery'
    }
  }
]
param tags = {
  Environment: 'Non-Prod'
  'hidden-title': 'This is visible in the resource name'
  Role: 'DeploymentValidation'
}
```

</details>
<p>

### Example 3: _WAF-aligned_

Deploys an Azure Monitor health model aligned with the Well-Architected Framework.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/waf-aligned]


<details>

<summary>via Bicep module</summary>

```bicep
module healthmodel 'br/public:avm/res/cloud-health/healthmodel:<version>' = {
  params: {
    // Required parameters
    name: 'chhwaf001'
    // Non-required parameters
    authenticationSettings: [
      {
        managedIdentityName: 'SystemAssigned'
        name: 'sharedauth'
      }
    ]
    diagnosticSettings: [
      {
        name: 'customSetting'
        workspaceResourceId: '<workspaceResourceId>'
      }
    ]
    discoveryRules: [
      {
        addRecommendedSignals: 'Disabled'
        addResourceHealthSignal: 'Disabled'
        authenticationSettingName: 'sharedauth'
        discoverRelationships: 'Disabled'
        name: 'resources'
        specification: {
          kind: 'ResourceGraphQuery'
          resourceGraphQuery: 'Resources | project id | take 1'
        }
      }
    ]
    entities: [
      {
        alerts: {
          degraded: {
            description: 'Platform degraded'
            severity: 'Sev2'
          }
          unhealthy: {
            description: 'Platform unhealthy'
            severity: 'Sev1'
          }
        }
        displayName: 'Platform Root'
        healthObjective: 99
        impact: 'Standard'
        name: 'platformroot'
        signalAggregationGroups: [
          {
            aggregationType: 'BestOf'
            ignoreUnknown: true
            members: [
              'heartbeat'
            ]
            name: 'platform-signals'
          }
        ]
        signalGroups: {
          azureLogAnalytics: {
            authenticationSetting: 'sharedauth'
            logAnalyticsWorkspaceResourceId: '<logAnalyticsWorkspaceResourceId>'
            signals: [
              {
                name: 'heartbeat'
                signalDefinitionName: 'heartbeat'
                signalKind: 'LogAnalyticsQuery'
              }
            ]
          }
          dependencies: {
            aggregationType: 'BestOf'
            ignoreUnknown: true
          }
        }
      }
      {
        displayName: 'Manual Child'
        impact: 'Limited'
        name: 'manualchild'
      }
    ]
    location: '<location>'
    lock: {
      kind: 'CanNotDelete'
      name: 'myCustomLockName'
    }
    managedIdentities: {
      systemAssigned: true
    }
    relationships: [
      {
        childEntityName: 'platformroot'
        childType: 'Entity'
        name: 'rootToPlatform'
        parentEntityName: 'chhwaf001'
      }
      {
        childEntityName: 'manualchild'
        childType: 'Entity'
        name: 'platformToManual'
        parentEntityName: 'platformroot'
      }
    ]
    signalDefinitions: [
      {
        name: 'heartbeat'
        properties: {
          displayName: 'Heartbeat'
          evaluationRules: {
            unhealthyRule: {
              operator: 'LessThan'
              threshold: 1
            }
          }
          queryText: 'Heartbeat | summarize count()'
          signalKind: 'LogAnalyticsQuery'
        }
      }
    ]
    tags: {
      Environment: 'Non-Prod'
      'hidden-title': 'This is visible in the resource name'
      Role: 'DeploymentValidation'
    }
  }
}
```

</details>
<p>

<details>

<summary>via JSON parameters file</summary>

```json
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    // Required parameters
    "name": {
      "value": "chhwaf001"
    },
    // Non-required parameters
    "authenticationSettings": {
      "value": [
        {
          "managedIdentityName": "SystemAssigned",
          "name": "sharedauth"
        }
      ]
    },
    "diagnosticSettings": {
      "value": [
        {
          "name": "customSetting",
          "workspaceResourceId": "<workspaceResourceId>"
        }
      ]
    },
    "discoveryRules": {
      "value": [
        {
          "addRecommendedSignals": "Disabled",
          "addResourceHealthSignal": "Disabled",
          "authenticationSettingName": "sharedauth",
          "discoverRelationships": "Disabled",
          "name": "resources",
          "specification": {
            "kind": "ResourceGraphQuery",
            "resourceGraphQuery": "Resources | project id | take 1"
          }
        }
      ]
    },
    "entities": {
      "value": [
        {
          "alerts": {
            "degraded": {
              "description": "Platform degraded",
              "severity": "Sev2"
            },
            "unhealthy": {
              "description": "Platform unhealthy",
              "severity": "Sev1"
            }
          },
          "displayName": "Platform Root",
          "healthObjective": 99,
          "impact": "Standard",
          "name": "platformroot",
          "signalAggregationGroups": [
            {
              "aggregationType": "BestOf",
              "ignoreUnknown": true,
              "members": [
                "heartbeat"
              ],
              "name": "platform-signals"
            }
          ],
          "signalGroups": {
            "azureLogAnalytics": {
              "authenticationSetting": "sharedauth",
              "logAnalyticsWorkspaceResourceId": "<logAnalyticsWorkspaceResourceId>",
              "signals": [
                {
                  "name": "heartbeat",
                  "signalDefinitionName": "heartbeat",
                  "signalKind": "LogAnalyticsQuery"
                }
              ]
            },
            "dependencies": {
              "aggregationType": "BestOf",
              "ignoreUnknown": true
            }
          }
        },
        {
          "displayName": "Manual Child",
          "impact": "Limited",
          "name": "manualchild"
        }
      ]
    },
    "location": {
      "value": "<location>"
    },
    "lock": {
      "value": {
        "kind": "CanNotDelete",
        "name": "myCustomLockName"
      }
    },
    "managedIdentities": {
      "value": {
        "systemAssigned": true
      }
    },
    "relationships": {
      "value": [
        {
          "childEntityName": "platformroot",
          "childType": "Entity",
          "name": "rootToPlatform",
          "parentEntityName": "chhwaf001"
        },
        {
          "childEntityName": "manualchild",
          "childType": "Entity",
          "name": "platformToManual",
          "parentEntityName": "platformroot"
        }
      ]
    },
    "signalDefinitions": {
      "value": [
        {
          "name": "heartbeat",
          "properties": {
            "displayName": "Heartbeat",
            "evaluationRules": {
              "unhealthyRule": {
                "operator": "LessThan",
                "threshold": 1
              }
            },
            "queryText": "Heartbeat | summarize count()",
            "signalKind": "LogAnalyticsQuery"
          }
        }
      ]
    },
    "tags": {
      "value": {
        "Environment": "Non-Prod",
        "hidden-title": "This is visible in the resource name",
        "Role": "DeploymentValidation"
      }
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/res/cloud-health/healthmodel:<version>'

// Required parameters
param name = 'chhwaf001'
// Non-required parameters
param authenticationSettings = [
  {
    managedIdentityName: 'SystemAssigned'
    name: 'sharedauth'
  }
]
param diagnosticSettings = [
  {
    name: 'customSetting'
    workspaceResourceId: '<workspaceResourceId>'
  }
]
param discoveryRules = [
  {
    addRecommendedSignals: 'Disabled'
    addResourceHealthSignal: 'Disabled'
    authenticationSettingName: 'sharedauth'
    discoverRelationships: 'Disabled'
    name: 'resources'
    specification: {
      kind: 'ResourceGraphQuery'
      resourceGraphQuery: 'Resources | project id | take 1'
    }
  }
]
param entities = [
  {
    alerts: {
      degraded: {
        description: 'Platform degraded'
        severity: 'Sev2'
      }
      unhealthy: {
        description: 'Platform unhealthy'
        severity: 'Sev1'
      }
    }
    displayName: 'Platform Root'
    healthObjective: 99
    impact: 'Standard'
    name: 'platformroot'
    signalAggregationGroups: [
      {
        aggregationType: 'BestOf'
        ignoreUnknown: true
        members: [
          'heartbeat'
        ]
        name: 'platform-signals'
      }
    ]
    signalGroups: {
      azureLogAnalytics: {
        authenticationSetting: 'sharedauth'
        logAnalyticsWorkspaceResourceId: '<logAnalyticsWorkspaceResourceId>'
        signals: [
          {
            name: 'heartbeat'
            signalDefinitionName: 'heartbeat'
            signalKind: 'LogAnalyticsQuery'
          }
        ]
      }
      dependencies: {
        aggregationType: 'BestOf'
        ignoreUnknown: true
      }
    }
  }
  {
    displayName: 'Manual Child'
    impact: 'Limited'
    name: 'manualchild'
  }
]
param location = '<location>'
param lock = {
  kind: 'CanNotDelete'
  name: 'myCustomLockName'
}
param managedIdentities = {
  systemAssigned: true
}
param relationships = [
  {
    childEntityName: 'platformroot'
    childType: 'Entity'
    name: 'rootToPlatform'
    parentEntityName: 'chhwaf001'
  }
  {
    childEntityName: 'manualchild'
    childType: 'Entity'
    name: 'platformToManual'
    parentEntityName: 'platformroot'
  }
]
param signalDefinitions = [
  {
    name: 'heartbeat'
    properties: {
      displayName: 'Heartbeat'
      evaluationRules: {
        unhealthyRule: {
          operator: 'LessThan'
          threshold: 1
        }
      }
      queryText: 'Heartbeat | summarize count()'
      signalKind: 'LogAnalyticsQuery'
    }
  }
]
param tags = {
  Environment: 'Non-Prod'
  'hidden-title': 'This is visible in the resource name'
  Role: 'DeploymentValidation'
}
```

</details>
<p>

## Parameters

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`name`](#parameter-name) | string | Sets the health model name. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`authenticationSettings`](#parameter-authenticationsettings) | array | Sets the authentication settings used by discovery rules. |
| [`diagnosticSettings`](#parameter-diagnosticsettings) | array | Sets log-only diagnostic settings. The resource does not support metrics. |
| [`discoveryRules`](#parameter-discoveryrules) | array | Sets discovery rules that use queries or Application Insights topology. |
| [`enableTelemetry`](#parameter-enabletelemetry) | bool | Enable/Disable usage telemetry for module. |
| [`entities`](#parameter-entities) | array | Sets caller-owned entities. Discovery rules own their generated entities. |
| [`location`](#parameter-location) | string | Sets the location for all resources. |
| [`lock`](#parameter-lock) | object | Sets the resource lock. |
| [`managedIdentities`](#parameter-managedidentities) | object | Sets the managed identity for the health model. |
| [`relationships`](#parameter-relationships) | array | Sets relationships between entities. |
| [`roleAssignments`](#parameter-roleassignments) | array | Sets role assignments on the health model. |
| [`signalDefinitions`](#parameter-signaldefinitions) | array | Sets reusable signal definitions. |
| [`tags`](#parameter-tags) | object | Sets the resource tags for the health model. |

### Parameter: `name`

Sets the health model name.

- Required: Yes
- Type: string

### Parameter: `authenticationSettings`

Sets the authentication settings used by discovery rules.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`managedIdentityName`](#parameter-authenticationsettingsmanagedidentityname) | string | Sets "SystemAssigned" or a user-assigned managed identity resource ID. |
| [`name`](#parameter-authenticationsettingsname) | string | Sets a unique authentication setting name. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`displayName`](#parameter-authenticationsettingsdisplayname) | string | Sets the display name. |

### Parameter: `authenticationSettings.managedIdentityName`

Sets "SystemAssigned" or a user-assigned managed identity resource ID.

- Required: Yes
- Type: string

### Parameter: `authenticationSettings.name`

Sets a unique authentication setting name.

- Required: Yes
- Type: string

### Parameter: `authenticationSettings.displayName`

Sets the display name.

- Required: No
- Type: string

### Parameter: `diagnosticSettings`

Sets log-only diagnostic settings. The resource does not support metrics.

- Required: No
- Type: array

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`eventHubAuthorizationRuleResourceId`](#parameter-diagnosticsettingseventhubauthorizationruleresourceid) | string | Resource ID of the diagnostic event hub authorization rule for the Event Hubs namespace in which the event hub should be created or streamed to. |
| [`eventHubName`](#parameter-diagnosticsettingseventhubname) | string | Name of the diagnostic event hub within the namespace to which logs are streamed. Without this, an event hub is created for each log category. For security reasons, it is recommended to set diagnostic settings to send data to either storage account, log analytics workspace or event hub. |
| [`logAnalyticsDestinationType`](#parameter-diagnosticsettingsloganalyticsdestinationtype) | string | A string indicating whether the export to Log Analytics should use the default destination type, i.e. AzureDiagnostics, or use a destination type. |
| [`logCategoriesAndGroups`](#parameter-diagnosticsettingslogcategoriesandgroups) | array | The name of logs that will be streamed. "allLogs" includes all possible logs for the resource. Set to `[]` to disable log collection. |
| [`marketplacePartnerResourceId`](#parameter-diagnosticsettingsmarketplacepartnerresourceid) | string | The full ARM resource ID of the Marketplace resource to which you would like to send Diagnostic Logs. |
| [`name`](#parameter-diagnosticsettingsname) | string | The name of diagnostic setting. |
| [`storageAccountResourceId`](#parameter-diagnosticsettingsstorageaccountresourceid) | string | Resource ID of the diagnostic storage account. For security reasons, it is recommended to set diagnostic settings to send data to either storage account, log analytics workspace or event hub. |
| [`workspaceResourceId`](#parameter-diagnosticsettingsworkspaceresourceid) | string | Resource ID of the diagnostic log analytics workspace. For security reasons, it is recommended to set diagnostic settings to send data to either storage account, log analytics workspace or event hub. |

### Parameter: `diagnosticSettings.eventHubAuthorizationRuleResourceId`

Resource ID of the diagnostic event hub authorization rule for the Event Hubs namespace in which the event hub should be created or streamed to.

- Required: No
- Type: string

### Parameter: `diagnosticSettings.eventHubName`

Name of the diagnostic event hub within the namespace to which logs are streamed. Without this, an event hub is created for each log category. For security reasons, it is recommended to set diagnostic settings to send data to either storage account, log analytics workspace or event hub.

- Required: No
- Type: string

### Parameter: `diagnosticSettings.logAnalyticsDestinationType`

A string indicating whether the export to Log Analytics should use the default destination type, i.e. AzureDiagnostics, or use a destination type.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'AzureDiagnostics'
    'Dedicated'
  ]
  ```

### Parameter: `diagnosticSettings.logCategoriesAndGroups`

The name of logs that will be streamed. "allLogs" includes all possible logs for the resource. Set to `[]` to disable log collection.

- Required: No
- Type: array

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`category`](#parameter-diagnosticsettingslogcategoriesandgroupscategory) | string | Name of a Diagnostic Log category for a resource type this setting is applied to. Set the specific logs to collect here. |
| [`categoryGroup`](#parameter-diagnosticsettingslogcategoriesandgroupscategorygroup) | string | Name of a Diagnostic Log category group for a resource type this setting is applied to. Set to `allLogs` to collect all logs. |
| [`enabled`](#parameter-diagnosticsettingslogcategoriesandgroupsenabled) | bool | Enable or disable the category explicitly. Default is `true`. |

### Parameter: `diagnosticSettings.logCategoriesAndGroups.category`

Name of a Diagnostic Log category for a resource type this setting is applied to. Set the specific logs to collect here.

- Required: No
- Type: string

### Parameter: `diagnosticSettings.logCategoriesAndGroups.categoryGroup`

Name of a Diagnostic Log category group for a resource type this setting is applied to. Set to `allLogs` to collect all logs.

- Required: No
- Type: string

### Parameter: `diagnosticSettings.logCategoriesAndGroups.enabled`

Enable or disable the category explicitly. Default is `true`.

- Required: No
- Type: bool

### Parameter: `diagnosticSettings.marketplacePartnerResourceId`

The full ARM resource ID of the Marketplace resource to which you would like to send Diagnostic Logs.

- Required: No
- Type: string

### Parameter: `diagnosticSettings.name`

The name of diagnostic setting.

- Required: No
- Type: string

### Parameter: `diagnosticSettings.storageAccountResourceId`

Resource ID of the diagnostic storage account. For security reasons, it is recommended to set diagnostic settings to send data to either storage account, log analytics workspace or event hub.

- Required: No
- Type: string

### Parameter: `diagnosticSettings.workspaceResourceId`

Resource ID of the diagnostic log analytics workspace. For security reasons, it is recommended to set diagnostic settings to send data to either storage account, log analytics workspace or event hub.

- Required: No
- Type: string

### Parameter: `discoveryRules`

Sets discovery rules that use queries or Application Insights topology.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`authenticationSettingName`](#parameter-discoveryrulesauthenticationsettingname) | string | Sets the authentication setting name used for discovery. |
| [`name`](#parameter-discoveryrulesname) | string | Sets a unique discovery rule name. |
| [`specification`](#parameter-discoveryrulesspecification) | object | Sets an Azure Resource Graph query or Application Insights topology specification. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`addRecommendedSignals`](#parameter-discoveryrulesaddrecommendedsignals) | string | Controls recommended signal creation. |
| [`addResourceHealthSignal`](#parameter-discoveryrulesaddresourcehealthsignal) | string | Controls Azure Resource Health signal creation. |
| [`discoverRelationships`](#parameter-discoveryrulesdiscoverrelationships) | string | Controls relationship discovery. |
| [`displayName`](#parameter-discoveryrulesdisplayname) | string | Sets the display name. |

### Parameter: `discoveryRules.authenticationSettingName`

Sets the authentication setting name used for discovery.

- Required: Yes
- Type: string

### Parameter: `discoveryRules.name`

Sets a unique discovery rule name.

- Required: Yes
- Type: string

### Parameter: `discoveryRules.specification`

Sets an Azure Resource Graph query or Application Insights topology specification.

- Required: Yes
- Type: object

### Parameter: `discoveryRules.addRecommendedSignals`

Controls recommended signal creation.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Disabled'
    'Enabled'
  ]
  ```

### Parameter: `discoveryRules.addResourceHealthSignal`

Controls Azure Resource Health signal creation.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Disabled'
    'Enabled'
  ]
  ```

### Parameter: `discoveryRules.discoverRelationships`

Controls relationship discovery.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Disabled'
    'Enabled'
  ]
  ```

### Parameter: `discoveryRules.displayName`

Sets the display name.

- Required: No
- Type: string

### Parameter: `enableTelemetry`

Enable/Disable usage telemetry for module.

- Required: No
- Type: bool
- Default: `True`

### Parameter: `entities`

Sets caller-owned entities. Discovery rules own their generated entities.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`name`](#parameter-entitiesname) | string | Sets a unique entity name. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`alerts`](#parameter-entitiesalerts) | object | Sets alerts for degraded and unhealthy states. |
| [`canvasPosition`](#parameter-entitiescanvasposition) | object | Sets the entity position. OpenAPI float coordinates have type int in Bicep. Decimal values are not available. |
| [`displayName`](#parameter-entitiesdisplayname) | string | Sets the display name. |
| [`healthObjective`](#parameter-entitieshealthobjective) | int | Sets the health objective from 0 to 100 percent. The OpenAPI float32 field has type int in Bicep. Decimal values are not available. |
| [`icon`](#parameter-entitiesicon) | object | Sets the entity icon. |
| [`impact`](#parameter-entitiesimpact) | string | Sets the entity impact. |
| [`signalAggregationGroups`](#parameter-entitiessignalaggregationgroups) | array | Sets the entity signal aggregation groups. OpenAPI number thresholds have type int in Bicep. Decimal values are not available. |
| [`signalGroups`](#parameter-entitiessignalgroups) | object | Sets the entity signal groups. The stable schema supports BestOf aggregation. |
| [`tags`](#parameter-entitiestags) | object | Sets the entity tags. |

### Parameter: `entities.name`

Sets a unique entity name.

- Required: Yes
- Type: string

### Parameter: `entities.alerts`

Sets alerts for degraded and unhealthy states.

- Required: No
- Type: object

### Parameter: `entities.canvasPosition`

Sets the entity position. OpenAPI float coordinates have type int in Bicep. Decimal values are not available.

- Required: No
- Type: object

### Parameter: `entities.displayName`

Sets the display name.

- Required: No
- Type: string

### Parameter: `entities.healthObjective`

Sets the health objective from 0 to 100 percent. The OpenAPI float32 field has type int in Bicep. Decimal values are not available.

- Required: No
- Type: int

### Parameter: `entities.icon`

Sets the entity icon.

- Required: No
- Type: object

### Parameter: `entities.impact`

Sets the entity impact.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Limited'
    'Standard'
    'Suppressed'
  ]
  ```

### Parameter: `entities.signalAggregationGroups`

Sets the entity signal aggregation groups. OpenAPI number thresholds have type int in Bicep. Decimal values are not available.

- Required: No
- Type: array

### Parameter: `entities.signalGroups`

Sets the entity signal groups. The stable schema supports BestOf aggregation.

- Required: No
- Type: object

### Parameter: `entities.tags`

Sets the entity tags.

- Required: No
- Type: object

### Parameter: `location`

Sets the location for all resources.

- Required: No
- Type: string
- Default: `[resourceGroup().location]`

### Parameter: `lock`

Sets the resource lock.

- Required: No
- Type: object

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`kind`](#parameter-lockkind) | string | Specify the type of lock. |
| [`name`](#parameter-lockname) | string | Specify the name of lock. |
| [`notes`](#parameter-locknotes) | string | Specify the notes of the lock. |

### Parameter: `lock.kind`

Specify the type of lock.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'CanNotDelete'
    'None'
    'ReadOnly'
  ]
  ```

### Parameter: `lock.name`

Specify the name of lock.

- Required: No
- Type: string

### Parameter: `lock.notes`

Specify the notes of the lock.

- Required: No
- Type: string

### Parameter: `managedIdentities`

Sets the managed identity for the health model.

- Required: No
- Type: object

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`systemAssigned`](#parameter-managedidentitiessystemassigned) | bool | Enables system assigned managed identity on the resource. |
| [`userAssignedResourceIds`](#parameter-managedidentitiesuserassignedresourceids) | array | The resource ID(s) to assign to the resource. Required if a user assigned identity is used for encryption. |

### Parameter: `managedIdentities.systemAssigned`

Enables system assigned managed identity on the resource.

- Required: No
- Type: bool

### Parameter: `managedIdentities.userAssignedResourceIds`

The resource ID(s) to assign to the resource. Required if a user assigned identity is used for encryption.

- Required: No
- Type: array

### Parameter: `relationships`

Sets relationships between entities.

- Required: No
- Type: array
- Discriminator: `childType`

<h4>The available variants are:</h4>

| Variant | Description |
| :-- | :-- |
| [`Entity`](#variant-relationshipschildtype-entity) | Defines a relationship to a caller-owned entity. |
| [`DiscoveryRule`](#variant-relationshipschildtype-discoveryrule) | Defines a relationship to a discovery rule entity. |

### Variant: `relationships.childType-Entity`
Defines a relationship to a caller-owned entity.

To use this variant, set the property `childType` to `Entity`.

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`childEntityName`](#parameter-relationshipschildtype-entitychildentityname) | string | Sets the caller-owned child entity name. |
| [`childType`](#parameter-relationshipschildtype-entitychildtype) | string | Selects the caller-owned entity route. |
| [`name`](#parameter-relationshipschildtype-entityname) | string | Sets a unique relationship name. |
| [`parentEntityName`](#parameter-relationshipschildtype-entityparententityname) | string | Sets the parent entity name. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`displayName`](#parameter-relationshipschildtype-entitydisplayname) | string | Sets the display name. |
| [`tags`](#parameter-relationshipschildtype-entitytags) | object | Sets the relationship tags. |

### Parameter: `relationships.childType-Entity.childEntityName`

Sets the caller-owned child entity name.

- Required: Yes
- Type: string

### Parameter: `relationships.childType-Entity.childType`

Selects the caller-owned entity route.

- Required: Yes
- Type: string
- Allowed:
  ```Bicep
  [
    'Entity'
  ]
  ```

### Parameter: `relationships.childType-Entity.name`

Sets a unique relationship name.

- Required: Yes
- Type: string

### Parameter: `relationships.childType-Entity.parentEntityName`

Sets the parent entity name.

- Required: Yes
- Type: string

### Parameter: `relationships.childType-Entity.displayName`

Sets the display name.

- Required: No
- Type: string

### Parameter: `relationships.childType-Entity.tags`

Sets the relationship tags.

- Required: No
- Type: object

### Variant: `relationships.childType-DiscoveryRule`
Defines a relationship to a discovery rule entity.

To use this variant, set the property `childType` to `DiscoveryRule`.

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`childDiscoveryRuleName`](#parameter-relationshipschildtype-discoveryrulechilddiscoveryrulename) | string | Sets the discovery rule name. |
| [`childType`](#parameter-relationshipschildtype-discoveryrulechildtype) | string | Selects the discovery rule route. |
| [`name`](#parameter-relationshipschildtype-discoveryrulename) | string | Sets a unique relationship name. |
| [`parentEntityName`](#parameter-relationshipschildtype-discoveryruleparententityname) | string | Sets the parent entity name. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`displayName`](#parameter-relationshipschildtype-discoveryruledisplayname) | string | Sets the display name. |
| [`tags`](#parameter-relationshipschildtype-discoveryruletags) | object | Sets the relationship tags. |

### Parameter: `relationships.childType-DiscoveryRule.childDiscoveryRuleName`

Sets the discovery rule name.

- Required: Yes
- Type: string

### Parameter: `relationships.childType-DiscoveryRule.childType`

Selects the discovery rule route.

- Required: Yes
- Type: string
- Allowed:
  ```Bicep
  [
    'DiscoveryRule'
  ]
  ```

### Parameter: `relationships.childType-DiscoveryRule.name`

Sets a unique relationship name.

- Required: Yes
- Type: string

### Parameter: `relationships.childType-DiscoveryRule.parentEntityName`

Sets the parent entity name.

- Required: Yes
- Type: string

### Parameter: `relationships.childType-DiscoveryRule.displayName`

Sets the display name.

- Required: No
- Type: string

### Parameter: `relationships.childType-DiscoveryRule.tags`

Sets the relationship tags.

- Required: No
- Type: object

### Parameter: `roleAssignments`

Sets role assignments on the health model.

- Required: No
- Type: array
- Roles configurable by name:
  - `'Owner'`
  - `'Contributor'`
  - `'Reader'`
  - `'Monitoring Reader'`
  - `'Monitoring Contributor'`
  - `'Role Based Access Control Administrator'`
  - `'User Access Administrator'`

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`principalId`](#parameter-roleassignmentsprincipalid) | string | The principal ID of the principal (user/group/identity) to assign the role to. |
| [`roleDefinitionIdOrName`](#parameter-roleassignmentsroledefinitionidorname) | string | The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`condition`](#parameter-roleassignmentscondition) | string | The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container". |
| [`conditionVersion`](#parameter-roleassignmentsconditionversion) | string | Version of the condition. |
| [`delegatedManagedIdentityResourceId`](#parameter-roleassignmentsdelegatedmanagedidentityresourceid) | string | The Resource Id of the delegated managed identity resource. |
| [`description`](#parameter-roleassignmentsdescription) | string | The description of the role assignment. |
| [`name`](#parameter-roleassignmentsname) | string | The name (as GUID) of the role assignment. If not provided, a GUID will be generated. |
| [`principalType`](#parameter-roleassignmentsprincipaltype) | string | The principal type of the assigned principal ID. |

### Parameter: `roleAssignments.principalId`

The principal ID of the principal (user/group/identity) to assign the role to.

- Required: Yes
- Type: string

### Parameter: `roleAssignments.roleDefinitionIdOrName`

The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'.

- Required: Yes
- Type: string

### Parameter: `roleAssignments.condition`

The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container".

- Required: No
- Type: string

### Parameter: `roleAssignments.conditionVersion`

Version of the condition.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    '2.0'
  ]
  ```

### Parameter: `roleAssignments.delegatedManagedIdentityResourceId`

The Resource Id of the delegated managed identity resource.

- Required: No
- Type: string

### Parameter: `roleAssignments.description`

The description of the role assignment.

- Required: No
- Type: string

### Parameter: `roleAssignments.name`

The name (as GUID) of the role assignment. If not provided, a GUID will be generated.

- Required: No
- Type: string

### Parameter: `roleAssignments.principalType`

The principal type of the assigned principal ID.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Device'
    'ForeignGroup'
    'Group'
    'ServicePrincipal'
    'User'
  ]
  ```

### Parameter: `signalDefinitions`

Sets reusable signal definitions.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`name`](#parameter-signaldefinitionsname) | string | Sets a unique signal definition name. |
| [`properties`](#parameter-signaldefinitionsproperties) | object | Sets the signal definition. OpenAPI number thresholds have type int in Bicep. Decimal values are not available. |

### Parameter: `signalDefinitions.name`

Sets a unique signal definition name.

- Required: Yes
- Type: string

### Parameter: `signalDefinitions.properties`

Sets the signal definition. OpenAPI number thresholds have type int in Bicep. Decimal values are not available.

- Required: Yes
- Type: object

### Parameter: `tags`

Sets the resource tags for the health model.

- Required: No
- Type: object

## Outputs

| Output | Type | Description |
| :-- | :-- | :-- |
| `location` | string | The deployment location of the health model. |
| `name` | string | The name of the Health Model. |
| `resourceGroupName` | string | The resource group name of the health model. |
| `resourceId` | string | The resource ID of the Health Model. |
| `systemAssignedMIPrincipalId` | string | The principal ID of the system assigned identity. |

## Cross-referenced modules

This section gives you an overview of all local-referenced module files (i.e., other modules that are referenced in this module) and all remote-referenced files (i.e., Bicep modules that are referenced from a Bicep Registry or Template Specs).

| Reference | Type |
| :-- | :-- |
| `br/public:avm/utl/types/avm-common-types:0.7.0` | Remote reference |

## Data Collection

The software may collect information about you and your use of the software and send it to Microsoft. Microsoft may use this information to provide services and improve our products and services. You may turn off the telemetry as described in the [repository](https://aka.ms/avm/telemetry). There are also some features in the software that may enable you and Microsoft to collect data from users of your applications. If you use these features, you must comply with applicable law, including providing appropriate notices to users of your applications together with a copy of Microsoft's privacy statement. Our privacy statement is located at <https://go.microsoft.com/fwlink/?LinkID=824704>. You can learn more about data collection and use in the help documentation and our privacy statement. Your use of the software operates as your consent to these practices.
