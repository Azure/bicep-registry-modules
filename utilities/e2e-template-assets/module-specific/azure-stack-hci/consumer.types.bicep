@export()
@description('Validated shared dependencies injected by reserved-environment CI. Null retains cold-build fixtures.')
type preparedHciEnvironmentType = {
  customLocationResourceId: string
  vSwitchName: string
}

@export()
@description('Validated shared foundation and a pinned ready Kubernetes version for AKS Arc tests.')
type preparedAksEnvironmentType = {
  customLocationResourceId: string
  vSwitchName: string
  kubernetesVersion: string
}
