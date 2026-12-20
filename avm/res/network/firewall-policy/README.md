# Firewall Policies `[Microsoft.Network/firewallPolicies]`

This module deploys a Firewall Policy.

You can reference the module as follows:
```bicep
module firewallPolicy 'br/public:avm/res/network/firewall-policy:<version>' = {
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
- [Notes](#Notes)
- [Data Collection](#Data-Collection)

## Resource Types

| Resource Type | API Version | References |
| :-- | :-- | :-- |
| `Microsoft.Authorization/locks` | 2020-05-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.authorization_locks.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Authorization/2020-05-01/locks)</li></ul> |
| `Microsoft.Authorization/roleAssignments` | 2022-04-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.authorization_roleassignments.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Authorization/2022-04-01/roleAssignments)</li></ul> |
| `Microsoft.Network/firewallPolicies` | 2024-10-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.network_firewallpolicies.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Network/2024-10-01/firewallPolicies)</li></ul> |
| `Microsoft.Network/firewallPolicies/ruleCollectionGroups` | 2024-10-01 | <ul style="padding-left: 0px;"><li>[AzAdvertizer](https://www.azadvertizer.net/azresourcetypes/microsoft.network_firewallpolicies_rulecollectiongroups.html)</li><li>[Template reference](https://learn.microsoft.com/en-us/azure/templates/Microsoft.Network/2024-10-01/firewallPolicies/ruleCollectionGroups)</li></ul> |

## Usage examples

The following section provides usage examples for the module, which were used to validate and deploy the module successfully. For a full reference, please review the module's test folder in its repository.

>**Note**: Each example lists all the required parameters first, followed by the rest - each in alphabetical order.

>**Note**: To reference the module, please use the following syntax `br/public:avm/res/network/firewall-policy:<version>`.

- [Using only defaults](#example-1-using-only-defaults)
- [Using explicit proxy](#example-2-using-explicit-proxy)
- [Using large parameter set](#example-3-using-large-parameter-set)
- [Using rule collection groups](#example-4-using-rule-collection-groups)
- [Deploying the rule collection groups separately](#example-5-deploying-the-rule-collection-groups-separately)
- [WAF-aligned](#example-6-waf-aligned)

### Example 1: _Using only defaults_

This instance deploys the module with the minimum set of required parameters.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/defaults]


<details>

<summary>via Bicep module</summary>

```bicep
module firewallPolicy 'br/public:avm/res/network/firewall-policy:<version>' = {
  params: {
    name: 'nfpmin001'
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
    "name": {
      "value": "nfpmin001"
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/res/network/firewall-policy:<version>'

param name = 'nfpmin001'
```

</details>
<p>

### Example 2: _Using explicit proxy_

This instance enables explicit HTTP/HTTPS proxy without DNS proxy or PAC file hosting.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/explicit-proxy]


<details>

<summary>via Bicep module</summary>

```bicep
module firewallPolicy 'br/public:avm/res/network/firewall-policy:<version>' = {
  params: {
    // Required parameters
    name: 'nfpexp001'
    // Non-required parameters
    explicitProxy: {
      enableExplicitProxy: true
      enablePacFile: false
      httpPort: 8080
    }
    location: '<location>'
    tier: 'Standard'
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
      "value": "nfpexp001"
    },
    // Non-required parameters
    "explicitProxy": {
      "value": {
        "enableExplicitProxy": true,
        "enablePacFile": false,
        "httpPort": 8080
      }
    },
    "location": {
      "value": "<location>"
    },
    "tier": {
      "value": "Standard"
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/res/network/firewall-policy:<version>'

// Required parameters
param name = 'nfpexp001'
// Non-required parameters
param explicitProxy = {
  enableExplicitProxy: true
  enablePacFile: false
  httpPort: 8080
}
param location = '<location>'
param tier = 'Standard'
```

</details>
<p>

### Example 3: _Using large parameter set_

This instance deploys the module with most of its features enabled.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/max]


<details>

<summary>via Bicep module</summary>

```bicep
module firewallPolicy 'br/public:avm/res/network/firewall-policy:<version>' = {
  params: {
    // Required parameters
    name: 'nfpmax001'
    // Non-required parameters
    allowSqlRedirect: true
    enableProxy: true
    intrusionDetection: {
      mode: 'Alert'
    }
    location: '<location>'
    lock: {
      kind: 'CanNotDelete'
      name: 'myCustomLockName'
    }
    managedIdentities: {
      userAssignedResourceIds: [
        '<managedIdentityResourceId>'
      ]
    }
    roleAssignments: [
      {
        name: 'c1c7fa14-5a90-4932-8781-fa91318b8858'
        principalId: '<principalId>'
        principalType: 'ServicePrincipal'
        roleDefinitionIdOrName: 'Owner'
      }
      {
        name: '<name>'
        principalId: '<principalId>'
        principalType: 'ServicePrincipal'
        roleDefinitionIdOrName: 'b24988ac-6180-42a0-ab88-20f7382dd24c'
      }
      {
        principalId: '<principalId>'
        principalType: 'ServicePrincipal'
        roleDefinitionIdOrName: '<roleDefinitionIdOrName>'
      }
    ]
    ruleCollectionGroups: [
      {
        name: 'rule-001'
        priority: 5000
        ruleCollections: [
          {
            action: {
              type: 'Allow'
            }
            name: 'collection002'
            priority: 5555
            ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
            rules: [
              {
                destinationAddresses: [
                  '*'
                ]
                destinationFqdns: []
                destinationIpGroups: []
                destinationPorts: [
                  '80'
                ]
                ipProtocols: [
                  'TCP'
                  'UDP'
                ]
                name: 'rule002'
                ruleType: 'NetworkRule'
                sourceAddresses: [
                  '*'
                ]
                sourceIpGroups: []
              }
            ]
          }
        ]
      }
    ]
    servers: [
      '10.0.0.4'
      '10.0.0.5'
    ]
    snat: {
      autoLearnPrivateRanges: 'Enabled'
    }
    tags: {
      Environment: 'Non-Prod'
      'hidden-title': 'This is visible in the resource name'
      Role: 'DeploymentValidation'
    }
    tier: 'Premium'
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
      "value": "nfpmax001"
    },
    // Non-required parameters
    "allowSqlRedirect": {
      "value": true
    },
    "enableProxy": {
      "value": true
    },
    "intrusionDetection": {
      "value": {
        "mode": "Alert"
      }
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
        "userAssignedResourceIds": [
          "<managedIdentityResourceId>"
        ]
      }
    },
    "roleAssignments": {
      "value": [
        {
          "name": "c1c7fa14-5a90-4932-8781-fa91318b8858",
          "principalId": "<principalId>",
          "principalType": "ServicePrincipal",
          "roleDefinitionIdOrName": "Owner"
        },
        {
          "name": "<name>",
          "principalId": "<principalId>",
          "principalType": "ServicePrincipal",
          "roleDefinitionIdOrName": "b24988ac-6180-42a0-ab88-20f7382dd24c"
        },
        {
          "principalId": "<principalId>",
          "principalType": "ServicePrincipal",
          "roleDefinitionIdOrName": "<roleDefinitionIdOrName>"
        }
      ]
    },
    "ruleCollectionGroups": {
      "value": [
        {
          "name": "rule-001",
          "priority": 5000,
          "ruleCollections": [
            {
              "action": {
                "type": "Allow"
              },
              "name": "collection002",
              "priority": 5555,
              "ruleCollectionType": "FirewallPolicyFilterRuleCollection",
              "rules": [
                {
                  "destinationAddresses": [
                    "*"
                  ],
                  "destinationFqdns": [],
                  "destinationIpGroups": [],
                  "destinationPorts": [
                    "80"
                  ],
                  "ipProtocols": [
                    "TCP",
                    "UDP"
                  ],
                  "name": "rule002",
                  "ruleType": "NetworkRule",
                  "sourceAddresses": [
                    "*"
                  ],
                  "sourceIpGroups": []
                }
              ]
            }
          ]
        }
      ]
    },
    "servers": {
      "value": [
        "10.0.0.4",
        "10.0.0.5"
      ]
    },
    "snat": {
      "value": {
        "autoLearnPrivateRanges": "Enabled"
      }
    },
    "tags": {
      "value": {
        "Environment": "Non-Prod",
        "hidden-title": "This is visible in the resource name",
        "Role": "DeploymentValidation"
      }
    },
    "tier": {
      "value": "Premium"
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/res/network/firewall-policy:<version>'

// Required parameters
param name = 'nfpmax001'
// Non-required parameters
param allowSqlRedirect = true
param enableProxy = true
param intrusionDetection = {
  mode: 'Alert'
}
param location = '<location>'
param lock = {
  kind: 'CanNotDelete'
  name: 'myCustomLockName'
}
param managedIdentities = {
  userAssignedResourceIds: [
    '<managedIdentityResourceId>'
  ]
}
param roleAssignments = [
  {
    name: 'c1c7fa14-5a90-4932-8781-fa91318b8858'
    principalId: '<principalId>'
    principalType: 'ServicePrincipal'
    roleDefinitionIdOrName: 'Owner'
  }
  {
    name: '<name>'
    principalId: '<principalId>'
    principalType: 'ServicePrincipal'
    roleDefinitionIdOrName: 'b24988ac-6180-42a0-ab88-20f7382dd24c'
  }
  {
    principalId: '<principalId>'
    principalType: 'ServicePrincipal'
    roleDefinitionIdOrName: '<roleDefinitionIdOrName>'
  }
]
param ruleCollectionGroups = [
  {
    name: 'rule-001'
    priority: 5000
    ruleCollections: [
      {
        action: {
          type: 'Allow'
        }
        name: 'collection002'
        priority: 5555
        ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
        rules: [
          {
            destinationAddresses: [
              '*'
            ]
            destinationFqdns: []
            destinationIpGroups: []
            destinationPorts: [
              '80'
            ]
            ipProtocols: [
              'TCP'
              'UDP'
            ]
            name: 'rule002'
            ruleType: 'NetworkRule'
            sourceAddresses: [
              '*'
            ]
            sourceIpGroups: []
          }
        ]
      }
    ]
  }
]
param servers = [
  '10.0.0.4'
  '10.0.0.5'
]
param snat = {
  autoLearnPrivateRanges: 'Enabled'
}
param tags = {
  Environment: 'Non-Prod'
  'hidden-title': 'This is visible in the resource name'
  Role: 'DeploymentValidation'
}
param tier = 'Premium'
```

</details>
<p>

### Example 4: _Using rule collection groups_

This instance deploys the module with a NAT rule collection and filter rule collections with network and application rules, typed with the exported `ruleCollectionGroupType`.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/rule-collections]


<details>

<summary>via Bicep module</summary>

```bicep
module firewallPolicy 'br/public:avm/res/network/firewall-policy:<version>' = {
  params: {
    // Required parameters
    name: 'nfprc001'
    // Non-required parameters
    location: '<location>'
    ruleCollectionGroups: [
      {
        name: 'port-forwarding'
        priority: 100
        ruleCollections: [
          {
            action: {
              type: 'DNAT'
            }
            name: 'dnat-inbound'
            priority: 100
            ruleCollectionType: 'FirewallPolicyNatRuleCollection'
            rules: [
              {
                description: 'RDP from the management network to the jump host.'
                destinationAddresses: [
                  '198.51.100.10'
                ]
                destinationPorts: [
                  '3389'
                ]
                ipProtocols: [
                  'TCP'
                ]
                name: 'rdp-jumphost'
                ruleType: 'NatRule'
                sourceAddresses: [
                  '203.0.113.0/24'
                ]
                translatedAddress: '10.0.0.4'
                translatedPort: '3389'
              }
            ]
          }
        ]
      }
      {
        name: 'general'
        priority: 200
        ruleCollections: [
          {
            action: {
              type: 'Allow'
            }
            name: 'allow-network'
            priority: 100
            ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
            rules: [
              {
                description: 'DNS to the DNS servers.'
                destinationAddresses: [
                  '10.0.1.4'
                  '10.0.1.5'
                ]
                destinationPorts: [
                  '53'
                ]
                ipProtocols: [
                  'TCP'
                  'UDP'
                ]
                name: 'dns'
                ruleType: 'NetworkRule'
                sourceAddresses: [
                  '10.0.0.0/16'
                ]
              }
              {
                description: 'HTTPS to Azure Monitor, addressed by its service tag.'
                destinationAddresses: [
                  'AzureMonitor'
                ]
                destinationPorts: [
                  '443'
                ]
                ipProtocols: [
                  'TCP'
                ]
                name: 'azure-monitor'
                ruleType: 'NetworkRule'
                sourceAddresses: [
                  '10.0.0.0/16'
                ]
              }
            ]
          }
          {
            action: {
              type: 'Allow'
            }
            name: 'allow-application'
            priority: 200
            ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
            rules: [
              {
                description: 'Windows Update, addressed by its FQDN tag.'
                fqdnTags: [
                  'WindowsUpdate'
                ]
                name: 'windows-update'
                protocols: [
                  {
                    port: 80
                    protocolType: 'Http'
                  }
                  {
                    port: 443
                    protocolType: 'Https'
                  }
                ]
                ruleType: 'ApplicationRule'
                sourceAddresses: [
                  '10.0.0.0/16'
                ]
              }
              {
                description: 'HTTPS to Microsoft Learn.'
                name: 'microsoft-learn'
                protocols: [
                  {
                    port: 443
                    protocolType: 'Https'
                  }
                ]
                ruleType: 'ApplicationRule'
                sourceAddresses: [
                  '10.0.0.0/16'
                ]
                targetFqdns: [
                  'learn.microsoft.com'
                ]
              }
            ]
          }
          {
            action: {
              type: 'Deny'
            }
            name: 'deny-smb'
            priority: 3000
            ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
            rules: [
              {
                description: 'SMB out of the virtual network.'
                destinationAddresses: [
                  '*'
                ]
                destinationPorts: [
                  '445'
                ]
                ipProtocols: [
                  'TCP'
                ]
                name: 'smb'
                ruleType: 'NetworkRule'
                sourceAddresses: [
                  '10.0.0.0/16'
                ]
              }
            ]
          }
        ]
      }
    ]
    tier: 'Standard'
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
      "value": "nfprc001"
    },
    // Non-required parameters
    "location": {
      "value": "<location>"
    },
    "ruleCollectionGroups": {
      "value": [
        {
          "name": "port-forwarding",
          "priority": 100,
          "ruleCollections": [
            {
              "action": {
                "type": "DNAT"
              },
              "name": "dnat-inbound",
              "priority": 100,
              "ruleCollectionType": "FirewallPolicyNatRuleCollection",
              "rules": [
                {
                  "description": "RDP from the management network to the jump host.",
                  "destinationAddresses": [
                    "198.51.100.10"
                  ],
                  "destinationPorts": [
                    "3389"
                  ],
                  "ipProtocols": [
                    "TCP"
                  ],
                  "name": "rdp-jumphost",
                  "ruleType": "NatRule",
                  "sourceAddresses": [
                    "203.0.113.0/24"
                  ],
                  "translatedAddress": "10.0.0.4",
                  "translatedPort": "3389"
                }
              ]
            }
          ]
        },
        {
          "name": "general",
          "priority": 200,
          "ruleCollections": [
            {
              "action": {
                "type": "Allow"
              },
              "name": "allow-network",
              "priority": 100,
              "ruleCollectionType": "FirewallPolicyFilterRuleCollection",
              "rules": [
                {
                  "description": "DNS to the DNS servers.",
                  "destinationAddresses": [
                    "10.0.1.4",
                    "10.0.1.5"
                  ],
                  "destinationPorts": [
                    "53"
                  ],
                  "ipProtocols": [
                    "TCP",
                    "UDP"
                  ],
                  "name": "dns",
                  "ruleType": "NetworkRule",
                  "sourceAddresses": [
                    "10.0.0.0/16"
                  ]
                },
                {
                  "description": "HTTPS to Azure Monitor, addressed by its service tag.",
                  "destinationAddresses": [
                    "AzureMonitor"
                  ],
                  "destinationPorts": [
                    "443"
                  ],
                  "ipProtocols": [
                    "TCP"
                  ],
                  "name": "azure-monitor",
                  "ruleType": "NetworkRule",
                  "sourceAddresses": [
                    "10.0.0.0/16"
                  ]
                }
              ]
            },
            {
              "action": {
                "type": "Allow"
              },
              "name": "allow-application",
              "priority": 200,
              "ruleCollectionType": "FirewallPolicyFilterRuleCollection",
              "rules": [
                {
                  "description": "Windows Update, addressed by its FQDN tag.",
                  "fqdnTags": [
                    "WindowsUpdate"
                  ],
                  "name": "windows-update",
                  "protocols": [
                    {
                      "port": 80,
                      "protocolType": "Http"
                    },
                    {
                      "port": 443,
                      "protocolType": "Https"
                    }
                  ],
                  "ruleType": "ApplicationRule",
                  "sourceAddresses": [
                    "10.0.0.0/16"
                  ]
                },
                {
                  "description": "HTTPS to Microsoft Learn.",
                  "name": "microsoft-learn",
                  "protocols": [
                    {
                      "port": 443,
                      "protocolType": "Https"
                    }
                  ],
                  "ruleType": "ApplicationRule",
                  "sourceAddresses": [
                    "10.0.0.0/16"
                  ],
                  "targetFqdns": [
                    "learn.microsoft.com"
                  ]
                }
              ]
            },
            {
              "action": {
                "type": "Deny"
              },
              "name": "deny-smb",
              "priority": 3000,
              "ruleCollectionType": "FirewallPolicyFilterRuleCollection",
              "rules": [
                {
                  "description": "SMB out of the virtual network.",
                  "destinationAddresses": [
                    "*"
                  ],
                  "destinationPorts": [
                    "445"
                  ],
                  "ipProtocols": [
                    "TCP"
                  ],
                  "name": "smb",
                  "ruleType": "NetworkRule",
                  "sourceAddresses": [
                    "10.0.0.0/16"
                  ]
                }
              ]
            }
          ]
        }
      ]
    },
    "tier": {
      "value": "Standard"
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/res/network/firewall-policy:<version>'

// Required parameters
param name = 'nfprc001'
// Non-required parameters
param location = '<location>'
param ruleCollectionGroups = [
  {
    name: 'port-forwarding'
    priority: 100
    ruleCollections: [
      {
        action: {
          type: 'DNAT'
        }
        name: 'dnat-inbound'
        priority: 100
        ruleCollectionType: 'FirewallPolicyNatRuleCollection'
        rules: [
          {
            description: 'RDP from the management network to the jump host.'
            destinationAddresses: [
              '198.51.100.10'
            ]
            destinationPorts: [
              '3389'
            ]
            ipProtocols: [
              'TCP'
            ]
            name: 'rdp-jumphost'
            ruleType: 'NatRule'
            sourceAddresses: [
              '203.0.113.0/24'
            ]
            translatedAddress: '10.0.0.4'
            translatedPort: '3389'
          }
        ]
      }
    ]
  }
  {
    name: 'general'
    priority: 200
    ruleCollections: [
      {
        action: {
          type: 'Allow'
        }
        name: 'allow-network'
        priority: 100
        ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
        rules: [
          {
            description: 'DNS to the DNS servers.'
            destinationAddresses: [
              '10.0.1.4'
              '10.0.1.5'
            ]
            destinationPorts: [
              '53'
            ]
            ipProtocols: [
              'TCP'
              'UDP'
            ]
            name: 'dns'
            ruleType: 'NetworkRule'
            sourceAddresses: [
              '10.0.0.0/16'
            ]
          }
          {
            description: 'HTTPS to Azure Monitor, addressed by its service tag.'
            destinationAddresses: [
              'AzureMonitor'
            ]
            destinationPorts: [
              '443'
            ]
            ipProtocols: [
              'TCP'
            ]
            name: 'azure-monitor'
            ruleType: 'NetworkRule'
            sourceAddresses: [
              '10.0.0.0/16'
            ]
          }
        ]
      }
      {
        action: {
          type: 'Allow'
        }
        name: 'allow-application'
        priority: 200
        ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
        rules: [
          {
            description: 'Windows Update, addressed by its FQDN tag.'
            fqdnTags: [
              'WindowsUpdate'
            ]
            name: 'windows-update'
            protocols: [
              {
                port: 80
                protocolType: 'Http'
              }
              {
                port: 443
                protocolType: 'Https'
              }
            ]
            ruleType: 'ApplicationRule'
            sourceAddresses: [
              '10.0.0.0/16'
            ]
          }
          {
            description: 'HTTPS to Microsoft Learn.'
            name: 'microsoft-learn'
            protocols: [
              {
                port: 443
                protocolType: 'Https'
              }
            ]
            ruleType: 'ApplicationRule'
            sourceAddresses: [
              '10.0.0.0/16'
            ]
            targetFqdns: [
              'learn.microsoft.com'
            ]
          }
        ]
      }
      {
        action: {
          type: 'Deny'
        }
        name: 'deny-smb'
        priority: 3000
        ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
        rules: [
          {
            description: 'SMB out of the virtual network.'
            destinationAddresses: [
              '*'
            ]
            destinationPorts: [
              '445'
            ]
            ipProtocols: [
              'TCP'
            ]
            name: 'smb'
            ruleType: 'NetworkRule'
            sourceAddresses: [
              '10.0.0.0/16'
            ]
          }
        ]
      }
    ]
  }
]
param tier = 'Standard'
```

</details>
<p>

### Example 5: _Deploying the rule collection groups separately_

This instance deploys the policy without rules. The rule collection groups are then deployed separately to the existing policy, addressed by its resource ID, one group at a time, as a separate rules pipeline would. The groups are typed with the exported `ruleCollectionGroupType`.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/separate-rule-collection-groups]


<details>

<summary>via Bicep module</summary>

```bicep
module firewallPolicy 'br/public:avm/res/network/firewall-policy:<version>' = {
  params: {
    // Required parameters
    name: 'nfprcg001'
    // Non-required parameters
    location: '<location>'
    tier: 'Standard'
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
      "value": "nfprcg001"
    },
    // Non-required parameters
    "location": {
      "value": "<location>"
    },
    "tier": {
      "value": "Standard"
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/res/network/firewall-policy:<version>'

// Required parameters
param name = 'nfprcg001'
// Non-required parameters
param location = '<location>'
param tier = 'Standard'
```

</details>
<p>

### Example 6: _WAF-aligned_

This instance deploys the module in alignment with the best-practices of the Azure Well-Architected Framework.

You can find the full example and the setup of its dependencies in the deployment test folder path [/tests/e2e/waf-aligned]


<details>

<summary>via Bicep module</summary>

```bicep
module firewallPolicy 'br/public:avm/res/network/firewall-policy:<version>' = {
  params: {
    // Required parameters
    name: 'nfpwaf001'
    // Non-required parameters
    allowSqlRedirect: true
    ruleCollectionGroups: [
      {
        name: 'rule-001'
        priority: 5000
        ruleCollections: [
          {
            action: {
              type: 'Allow'
            }
            name: 'collection002'
            priority: 5555
            ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
            rules: [
              {
                destinationAddresses: [
                  '*'
                ]
                destinationFqdns: []
                destinationIpGroups: []
                destinationPorts: [
                  '80'
                ]
                ipProtocols: [
                  'TCP'
                  'UDP'
                ]
                name: 'rule002'
                ruleType: 'NetworkRule'
                sourceAddresses: [
                  '*'
                ]
                sourceIpGroups: []
              }
            ]
          }
        ]
      }
    ]
    snat: {
      autoLearnPrivateRanges: 'Enabled'
    }
    tags: {
      Environment: 'Non-Prod'
      'hidden-title': 'This is visible in the resource name'
      Role: 'DeploymentValidation'
    }
    threatIntelMode: 'Deny'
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
      "value": "nfpwaf001"
    },
    // Non-required parameters
    "allowSqlRedirect": {
      "value": true
    },
    "ruleCollectionGroups": {
      "value": [
        {
          "name": "rule-001",
          "priority": 5000,
          "ruleCollections": [
            {
              "action": {
                "type": "Allow"
              },
              "name": "collection002",
              "priority": 5555,
              "ruleCollectionType": "FirewallPolicyFilterRuleCollection",
              "rules": [
                {
                  "destinationAddresses": [
                    "*"
                  ],
                  "destinationFqdns": [],
                  "destinationIpGroups": [],
                  "destinationPorts": [
                    "80"
                  ],
                  "ipProtocols": [
                    "TCP",
                    "UDP"
                  ],
                  "name": "rule002",
                  "ruleType": "NetworkRule",
                  "sourceAddresses": [
                    "*"
                  ],
                  "sourceIpGroups": []
                }
              ]
            }
          ]
        }
      ]
    },
    "snat": {
      "value": {
        "autoLearnPrivateRanges": "Enabled"
      }
    },
    "tags": {
      "value": {
        "Environment": "Non-Prod",
        "hidden-title": "This is visible in the resource name",
        "Role": "DeploymentValidation"
      }
    },
    "threatIntelMode": {
      "value": "Deny"
    }
  }
}
```

</details>
<p>

<details>

<summary>via Bicep parameters file</summary>

```bicep-params
using 'br/public:avm/res/network/firewall-policy:<version>'

// Required parameters
param name = 'nfpwaf001'
// Non-required parameters
param allowSqlRedirect = true
param ruleCollectionGroups = [
  {
    name: 'rule-001'
    priority: 5000
    ruleCollections: [
      {
        action: {
          type: 'Allow'
        }
        name: 'collection002'
        priority: 5555
        ruleCollectionType: 'FirewallPolicyFilterRuleCollection'
        rules: [
          {
            destinationAddresses: [
              '*'
            ]
            destinationFqdns: []
            destinationIpGroups: []
            destinationPorts: [
              '80'
            ]
            ipProtocols: [
              'TCP'
              'UDP'
            ]
            name: 'rule002'
            ruleType: 'NetworkRule'
            sourceAddresses: [
              '*'
            ]
            sourceIpGroups: []
          }
        ]
      }
    ]
  }
]
param snat = {
  autoLearnPrivateRanges: 'Enabled'
}
param tags = {
  Environment: 'Non-Prod'
  'hidden-title': 'This is visible in the resource name'
  Role: 'DeploymentValidation'
}
param threatIntelMode = 'Deny'
```

</details>
<p>

## Parameters

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`name`](#parameter-name) | string | Name of the Firewall Policy. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`allowSqlRedirect`](#parameter-allowsqlredirect) | bool | A flag to indicate if SQL Redirect traffic filtering is enabled. Turning on the flag requires no rule using port 11000-11999. |
| [`basePolicyResourceId`](#parameter-basepolicyresourceid) | string | Resource ID of the base policy. |
| [`certificateName`](#parameter-certificatename) | string | Name of the CA certificate. |
| [`defaultWorkspaceResourceId`](#parameter-defaultworkspaceresourceid) | string | Default Log Analytics Resource ID for Firewall Policy Insights. |
| [`enableProxy`](#parameter-enableproxy) | bool | Enable DNS Proxy on Firewalls attached to the Firewall Policy. |
| [`enableTelemetry`](#parameter-enabletelemetry) | bool | Enable/Disable usage telemetry for module. |
| [`explicitProxy`](#parameter-explicitproxy) | object | Explicit HTTP/HTTPS proxy settings for Standard or Premium policies. Configured independently of DNS proxy settings. |
| [`fqdns`](#parameter-fqdns) | array | List of FQDNs for the ThreatIntel Allowlist. |
| [`insightsIsEnabled`](#parameter-insightsisenabled) | bool | A flag to indicate if the insights are enabled on the policy. |
| [`intrusionDetection`](#parameter-intrusiondetection) | object | The configuration for Intrusion detection. |
| [`ipAddresses`](#parameter-ipaddresses) | array | List of IP addresses for the ThreatIntel Allowlist. |
| [`keyVaultSecretId`](#parameter-keyvaultsecretid) | string | Secret ID of (base-64 encoded unencrypted PFX) Secret or Certificate object stored in KeyVault. |
| [`location`](#parameter-location) | string | Location for all resources. |
| [`lock`](#parameter-lock) | object | The lock settings of the service. |
| [`managedIdentities`](#parameter-managedidentities) | object | The managed identity definition for this resource. |
| [`retentionDays`](#parameter-retentiondays) | int | Number of days the insights should be enabled on the policy. |
| [`roleAssignments`](#parameter-roleassignments) | array | Array of role assignments to create. |
| [`ruleCollectionGroups`](#parameter-rulecollectiongroups) | array | Rule collection groups, with their rule collections in the resource provider format. |
| [`servers`](#parameter-servers) | array | List of Custom DNS Servers. |
| [`snat`](#parameter-snat) | object | The private IP addresses/IP ranges to which traffic will not be SNAT. |
| [`tags`](#parameter-tags) | object | Tags of the Firewall policy resource. |
| [`threatIntelMode`](#parameter-threatintelmode) | string | The operation mode for Threat Intel. |
| [`tier`](#parameter-tier) | string | Tier of Firewall Policy. |
| [`workspaces`](#parameter-workspaces) | array | List of workspaces for Firewall Policy Insights. |

### Parameter: `name`

Name of the Firewall Policy.

- Required: Yes
- Type: string

### Parameter: `allowSqlRedirect`

A flag to indicate if SQL Redirect traffic filtering is enabled. Turning on the flag requires no rule using port 11000-11999.

- Required: No
- Type: bool
- Default: `False`

### Parameter: `basePolicyResourceId`

Resource ID of the base policy.

- Required: No
- Type: string

### Parameter: `certificateName`

Name of the CA certificate.

- Required: No
- Type: string

### Parameter: `defaultWorkspaceResourceId`

Default Log Analytics Resource ID for Firewall Policy Insights.

- Required: No
- Type: string

### Parameter: `enableProxy`

Enable DNS Proxy on Firewalls attached to the Firewall Policy.

- Required: No
- Type: bool
- Default: `False`

### Parameter: `enableTelemetry`

Enable/Disable usage telemetry for module.

- Required: No
- Type: bool
- Default: `True`

### Parameter: `explicitProxy`

Explicit HTTP/HTTPS proxy settings for Standard or Premium policies. Configured independently of DNS proxy settings.

- Required: No
- Type: object

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`enableExplicitProxy`](#parameter-explicitproxyenableexplicitproxy) | bool | Enable explicit proxy mode. |
| [`enablePacFile`](#parameter-explicitproxyenablepacfile) | bool | Enable PAC file hosting. When enabled, provide pacFile and pacFilePort. |
| [`httpPort`](#parameter-explicitproxyhttpport) | int | The explicit proxy HTTP port, used for both HTTP and HTTPS traffic. |
| [`httpsPort`](#parameter-explicitproxyhttpsport) | int | The explicit proxy HTTPS port. |
| [`pacFile`](#parameter-explicitproxypacfile) | securestring | The PAC file URL. May contain a SAS token. |
| [`pacFilePort`](#parameter-explicitproxypacfileport) | int | The port on which the firewall serves the PAC file. |

### Parameter: `explicitProxy.enableExplicitProxy`

Enable explicit proxy mode.

- Required: No
- Type: bool

### Parameter: `explicitProxy.enablePacFile`

Enable PAC file hosting. When enabled, provide pacFile and pacFilePort.

- Required: No
- Type: bool

### Parameter: `explicitProxy.httpPort`

The explicit proxy HTTP port, used for both HTTP and HTTPS traffic.

- Required: No
- Type: int
- MinValue: 0
- MaxValue: 64000

### Parameter: `explicitProxy.httpsPort`

The explicit proxy HTTPS port.

- Required: No
- Type: int
- MinValue: 0
- MaxValue: 64000

### Parameter: `explicitProxy.pacFile`

The PAC file URL. May contain a SAS token.

- Required: No
- Type: securestring

### Parameter: `explicitProxy.pacFilePort`

The port on which the firewall serves the PAC file.

- Required: No
- Type: int
- MinValue: 0
- MaxValue: 64000

### Parameter: `fqdns`

List of FQDNs for the ThreatIntel Allowlist.

- Required: No
- Type: array

### Parameter: `insightsIsEnabled`

A flag to indicate if the insights are enabled on the policy.

- Required: No
- Type: bool
- Default: `False`

### Parameter: `intrusionDetection`

The configuration for Intrusion detection.

- Required: No
- Type: object

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`configuration`](#parameter-intrusiondetectionconfiguration) | object | Intrusion detection configuration properties. |
| [`mode`](#parameter-intrusiondetectionmode) | string | Intrusion detection general state. When attached to a parent policy, the firewall's effective IDPS mode is the stricter mode of the two. |
| [`profile`](#parameter-intrusiondetectionprofile) | string | IDPS profile name. When attached to a parent policy, the firewall's effective profile is the profile name of the parent policy. |

### Parameter: `intrusionDetection.configuration`

Intrusion detection configuration properties.

- Required: No
- Type: object

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`bypassTrafficSettings`](#parameter-intrusiondetectionconfigurationbypasstrafficsettings) | array | List of rules for traffic to bypass. |
| [`privateRanges`](#parameter-intrusiondetectionconfigurationprivateranges) | array | IDPS Private IP address ranges are used to identify traffic direction (i.e. inbound, outbound, etc.). By default, only ranges defined by IANA RFC 1918 are considered private IP addresses. To modify default ranges, specify your Private IP address ranges with this property. |
| [`signatureOverrides`](#parameter-intrusiondetectionconfigurationsignatureoverrides) | array | List of specific signatures states. |

### Parameter: `intrusionDetection.configuration.bypassTrafficSettings`

List of rules for traffic to bypass.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`name`](#parameter-intrusiondetectionconfigurationbypasstrafficsettingsname) | string | Name of the bypass traffic rule. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`description`](#parameter-intrusiondetectionconfigurationbypasstrafficsettingsdescription) | string | Description of the bypass traffic rule. |
| [`destinationAddresses`](#parameter-intrusiondetectionconfigurationbypasstrafficsettingsdestinationaddresses) | array | List of destination IP addresses or ranges for this rule. |
| [`destinationIpGroups`](#parameter-intrusiondetectionconfigurationbypasstrafficsettingsdestinationipgroups) | array | List of destination IpGroups for this rule. |
| [`destinationPorts`](#parameter-intrusiondetectionconfigurationbypasstrafficsettingsdestinationports) | array | List of destination ports or ranges. |
| [`protocol`](#parameter-intrusiondetectionconfigurationbypasstrafficsettingsprotocol) | string | The rule bypass protocol. |
| [`sourceAddresses`](#parameter-intrusiondetectionconfigurationbypasstrafficsettingssourceaddresses) | array | List of source IP addresses or ranges for this rule. |
| [`sourceIpGroups`](#parameter-intrusiondetectionconfigurationbypasstrafficsettingssourceipgroups) | array | List of source IpGroups for this rule. |

### Parameter: `intrusionDetection.configuration.bypassTrafficSettings.name`

Name of the bypass traffic rule.

- Required: Yes
- Type: string

### Parameter: `intrusionDetection.configuration.bypassTrafficSettings.description`

Description of the bypass traffic rule.

- Required: No
- Type: string

### Parameter: `intrusionDetection.configuration.bypassTrafficSettings.destinationAddresses`

List of destination IP addresses or ranges for this rule.

- Required: No
- Type: array

### Parameter: `intrusionDetection.configuration.bypassTrafficSettings.destinationIpGroups`

List of destination IpGroups for this rule.

- Required: No
- Type: array

### Parameter: `intrusionDetection.configuration.bypassTrafficSettings.destinationPorts`

List of destination ports or ranges.

- Required: No
- Type: array

### Parameter: `intrusionDetection.configuration.bypassTrafficSettings.protocol`

The rule bypass protocol.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'ANY'
    'ICMP'
    'TCP'
    'UDP'
  ]
  ```

### Parameter: `intrusionDetection.configuration.bypassTrafficSettings.sourceAddresses`

List of source IP addresses or ranges for this rule.

- Required: No
- Type: array

### Parameter: `intrusionDetection.configuration.bypassTrafficSettings.sourceIpGroups`

List of source IpGroups for this rule.

- Required: No
- Type: array

### Parameter: `intrusionDetection.configuration.privateRanges`

IDPS Private IP address ranges are used to identify traffic direction (i.e. inbound, outbound, etc.). By default, only ranges defined by IANA RFC 1918 are considered private IP addresses. To modify default ranges, specify your Private IP address ranges with this property.

- Required: No
- Type: array

### Parameter: `intrusionDetection.configuration.signatureOverrides`

List of specific signatures states.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`id`](#parameter-intrusiondetectionconfigurationsignatureoverridesid) | string | The signature id. |
| [`mode`](#parameter-intrusiondetectionconfigurationsignatureoverridesmode) | string | The signature state. |

### Parameter: `intrusionDetection.configuration.signatureOverrides.id`

The signature id.

- Required: Yes
- Type: string

### Parameter: `intrusionDetection.configuration.signatureOverrides.mode`

The signature state.

- Required: Yes
- Type: string
- Allowed:
  ```Bicep
  [
    'Alert'
    'Deny'
    'Off'
  ]
  ```

### Parameter: `intrusionDetection.mode`

Intrusion detection general state. When attached to a parent policy, the firewall's effective IDPS mode is the stricter mode of the two.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Alert'
    'Deny'
    'Off'
  ]
  ```

### Parameter: `intrusionDetection.profile`

IDPS profile name. When attached to a parent policy, the firewall's effective profile is the profile name of the parent policy.

- Required: No
- Type: string
- Allowed:
  ```Bicep
  [
    'Advanced'
    'Basic'
    'Extended'
    'Standard'
  ]
  ```

### Parameter: `ipAddresses`

List of IP addresses for the ThreatIntel Allowlist.

- Required: No
- Type: array

### Parameter: `keyVaultSecretId`

Secret ID of (base-64 encoded unencrypted PFX) Secret or Certificate object stored in KeyVault.

- Required: No
- Type: string

### Parameter: `location`

Location for all resources.

- Required: No
- Type: string
- Default: `[resourceGroup().location]`

### Parameter: `lock`

The lock settings of the service.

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

The managed identity definition for this resource.

- Required: No
- Type: object

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`userAssignedResourceIds`](#parameter-managedidentitiesuserassignedresourceids) | array | The resource ID(s) to assign to the resource. Required if a user assigned identity is used for encryption. |

### Parameter: `managedIdentities.userAssignedResourceIds`

The resource ID(s) to assign to the resource. Required if a user assigned identity is used for encryption.

- Required: No
- Type: array

### Parameter: `retentionDays`

Number of days the insights should be enabled on the policy.

- Required: No
- Type: int
- Default: `365`

### Parameter: `roleAssignments`

Array of role assignments to create.

- Required: No
- Type: array
- Roles configurable by name:
  - `'Contributor'`
  - `'Owner'`
  - `'Reader'`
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

### Parameter: `ruleCollectionGroups`

Rule collection groups, with their rule collections in the resource provider format.

- Required: No
- Type: array

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`name`](#parameter-rulecollectiongroupsname) | string | Name of the rule collection group. |
| [`priority`](#parameter-rulecollectiongroupspriority) | int | Priority of the rule collection group, lower is processed earlier. |
| [`ruleCollections`](#parameter-rulecollectiongroupsrulecollections) | array | Rule collections of the group, in the resource provider format. Pass an empty array for a group without rule collections. |

### Parameter: `ruleCollectionGroups.name`

Name of the rule collection group.

- Required: Yes
- Type: string

### Parameter: `ruleCollectionGroups.priority`

Priority of the rule collection group, lower is processed earlier.

- Required: Yes
- Type: int
- MinValue: 100
- MaxValue: 65000

### Parameter: `ruleCollectionGroups.ruleCollections`

Rule collections of the group, in the resource provider format. Pass an empty array for a group without rule collections.

- Required: Yes
- Type: array

### Parameter: `servers`

List of Custom DNS Servers.

- Required: No
- Type: array

### Parameter: `snat`

The private IP addresses/IP ranges to which traffic will not be SNAT.

- Required: No
- Type: object

**Required parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`autoLearnPrivateRanges`](#parameter-snatautolearnprivateranges) | string | The operation mode for automatically learning private ranges to not be SNAT. |

**Optional parameters**

| Parameter | Type | Description |
| :-- | :-- | :-- |
| [`privateRanges`](#parameter-snatprivateranges) | array | List of private IP addresses/IP address ranges to not be SNAT. |

### Parameter: `snat.autoLearnPrivateRanges`

The operation mode for automatically learning private ranges to not be SNAT.

- Required: Yes
- Type: string
- Allowed:
  ```Bicep
  [
    'Disabled'
    'Enabled'
  ]
  ```

### Parameter: `snat.privateRanges`

List of private IP addresses/IP address ranges to not be SNAT.

- Required: No
- Type: array

### Parameter: `tags`

Tags of the Firewall policy resource.

- Required: No
- Type: object

### Parameter: `threatIntelMode`

The operation mode for Threat Intel.

- Required: No
- Type: string
- Default: `'Deny'`
- Allowed:
  ```Bicep
  [
    'Alert'
    'Deny'
    'Off'
  ]
  ```

### Parameter: `tier`

Tier of Firewall Policy.

- Required: No
- Type: string
- Default: `'Standard'`
- Allowed:
  ```Bicep
  [
    'Basic'
    'Premium'
    'Standard'
  ]
  ```

### Parameter: `workspaces`

List of workspaces for Firewall Policy Insights.

- Required: No
- Type: array

## Outputs

| Output | Type | Description |
| :-- | :-- | :-- |
| `location` | string | The location the resource was deployed into. |
| `name` | string | The name of the deployed firewall policy. |
| `resourceGroupName` | string | The resource group of the deployed firewall policy. |
| `resourceId` | string | The resource ID of the deployed firewall policy. |

## Cross-referenced modules

This section gives you an overview of all local-referenced module files (i.e., other modules that are referenced in this module) and all remote-referenced files (i.e., Bicep modules that are referenced from a Bicep Registry or Template Specs).

| Reference | Type |
| :-- | :-- |
| `br/public:avm/utl/types/avm-common-types:0.5.1` | Remote reference |
| `br/public:avm/utl/types/avm-common-types:0.6.0` | Remote reference |

## Notes
### Typed rule collections

`ruleCollectionGroups` (and `ruleCollections` of the `rule-collection-group` child module) take the rule collections in the resource provider format. They are typed with `ruleCollectionType`, which is derived from the `Microsoft.Network/firewallPolicies/ruleCollectionGroups` resource schema, so editors validate and autocomplete the rule collections and their rules. Set the `ruleCollectionType`, the priority and the source, destination, port and protocol of each rule explicitly: the module adds no defaults.

To get the same validation on a value you build in a variable first, import the exported types:

```bicep
import { ruleCollectionGroupType } from 'br/public:avm/res/network/firewall-policy:<version>'

var ruleCollectionGroups ruleCollectionGroupType[] = [ ... ]
```

`ruleCollectionType` is exported by the `rule-collection-group` child module.

### Deploying the rule collection groups separately

The policy and its rules can be deployed separately, for example the policy with the hub network and the rules from their own pipeline. Deploy the policy without `ruleCollectionGroups`, then deploy each group to the existing policy with the `avm/res/network/firewall-policy/rule-collection-group` child module. Redeploying the policy does not remove the groups.

Rule collection groups of one policy must be deployed one after the other, so use `@batchSize(1)` when deploying several. The 'Deploying the rule collection groups separately' example shows this.
## Data Collection

The software may collect information about you and your use of the software and send it to Microsoft. Microsoft may use this information to provide services and improve our products and services. You may turn off the telemetry as described in the [repository](https://aka.ms/avm/telemetry). There are also some features in the software that may enable you and Microsoft to collect data from users of your applications. If you use these features, you must comply with applicable law, including providing appropriate notices to users of your applications together with a copy of Microsoft's privacy statement. Our privacy statement is located at <https://go.microsoft.com/fwlink/?LinkID=824704>. You can learn more about data collection and use in the help documentation and our privacy statement. Your use of the software operates as your consent to these practices.
