### Managed Prometheus

Set the following module parameter to enable the AKS metrics add-on:

```bicep
azureMonitorProfile: {
  metrics: {
    enabled: true
  }
}
```

The add-on alone does not route metrics to an Azure Monitor workspace. The `monitoringWorkspaceResourceId` parameter points to a Log Analytics workspace for Container Insights, not the Prometheus destination.

Use the [Azure Monitor Bicep onboarding example](https://learn.microsoft.com/azure/azure-monitor/containers/kubernetes-monitoring-enable#enable-prometheus-metrics-on-an-aks-cluster) to configure the Azure Monitor workspace, data collection rule and rule association outside this module. Use the cluster's `resourceId` output as the association target. Check that you can read the associated rule and query `up` in the workspace.

### Updating node pools

For an [in-place VM resize](https://learn.microsoft.com/azure/aks/resize-node-pool), change `vmSize` on an eligible scale set pool without changing the node count or Kubernetes version in the same operation. Allow spare capacity for surge nodes.

Set `capacityReservationGroupResourceId` on a primary or additional pool when creating it. The cluster needs a user-assigned identity with access to the reservation group. The group must contain a matching reservation.

For [existing pools](https://learn.microsoft.com/azure/aks/use-capacity-reservation-groups#associate-an-existing-capacity-reservation-group-with-an-existing-node-pool-preview), AKS documents association as a preview operation. Zonal pools roll their nodes. Regional user pools must first scale to zero. For regional system pools, create a replacement system pool with the reservation and verify readiness before removing the original pool. Verify the association on the pool itself, not just the cluster deployment status.
