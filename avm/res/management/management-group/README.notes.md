
### Considerations

This template is using a **Tenant level deployment**, meaning the user/principal deploying it needs to have the [proper access](https://learn.microsoft.com/en-us/azure/azure-resource-manager/templates/deploy-to-tenant#required-access)

If owner access is excessive, the following rights roles will grant enough rights:

- **Automation Job Operator** at **tenant** level (scope '/')
- **Management Group Contributor** at the top management group that needs to be managed

When using `subscriptionIds`, the deploying identity must also be authorized to move each subscription into the management group. See [Move management groups and subscriptions](https://learn.microsoft.com/en-us/azure/governance/management-groups/manage#move-management-groups-and-subscriptions) for the required permissions.

Consider using the following script:

```powershell
$PrincipalID = "<The object ID of the identity here>"
$TopMGID = "<The group ID of the management group here>"
New-AzRoleAssignment -ObjectId $PrincipalID -Scope "/" -RoleDefinitionName "Automation Job Operator"
New-AzRoleAssignment -ObjectId $PrincipalID -Scope "/providers/Microsoft.Management/managementGroups/$TopMGID" -RoleDefinitionName "Management Group Contributor"
```

### Diagnostic log categories

The [management group diagnostic settings API example](https://learn.microsoft.com/en-us/rest/api/monitor/management-group-diagnostic-settings/create-or-update?view=rest-monitor-2020-01-01-preview#examples) uses the `Administrative` and `Policy` log categories. To select these categories explicitly, provide them in `diagnosticSettings`:

```bicep
diagnosticSettings: [
  {
    workspaceResourceId: '<log-analytics-workspace-resource-id>'
    logCategoriesAndGroups: [
      { category: 'Administrative' }
      { category: 'Policy' }
    ]
  }
]
```

