# Changelog

The latest version of the changelog can be found [here](https://github.com/Azure/bicep-registry-modules/blob/main/avm/res/net-app/net-app-account/CHANGELOG.md).

## 0.13.0

### Changes

- Added `tags` support to the snapshot policy, backup policy, and backup vault child resources. Each defaults to the NetApp account's `tags` when not set.

### Breaking Changes

- None

## 0.12.5

### Changes

- Added resource-derived location outputs to the backup policy and snapshot policy child modules.

### Breaking Changes

- None

## 0.12.4

### Changes

- Added the customer-managed key's user-assigned identity to the resource's managed identities.
- Updated the Key Vault API version used for customer-managed key references.

### Breaking Changes

- None

## 0.12.3

### Changes

- Added `isLargeVolume` parameter to `capacity-pool/volume` to specify whether a volume is a Large Volume or Regular Volume
- Added `smbAccessBasedEnumeration` parameter to `capacity-pool/volume` to enable access-based enumeration for SMB Shares

### Breaking Changes

- None

## 0.12.2

### Changes

- Adding tags test on an NFS test volume
- Adding tags support for volumes to assist in better identifying the contents of the volume

### Breaking Changes

- None

## 0.12.1

### Changes

- Publishing child modules: `backup-policy`, `backup-vault`, `backup-vault/backup`, `capacity-pool`, `capacity-pool/volume`, `snapshot-policy`

### Breaking Changes

- None

## 0.12.0

### Changes

- Added support for managed HSM key encryption
- Updated all 'avm-common-types' references to version `0.6.1`
- Updated `managedIdentities` type to `managedIdentityAllType`, hence supporting both System and UserAssigned identities

### Breaking Changes

- None

## 0.11.1

### Changes

- Added type to `tags` parameter
- Updated LockType to 'avm-common-types version' `0.6.0`, enabling custom notes for locks.

### Breaking Changes

- None

## 0.11.0

### Changes

- Updated ReadMe with AzAdvertizer reference

### Breaking Changes

- Changed `net-app/net-app-account/capacity-pool/volume` parameter `zone` to `availabiltiyZone`
- Changed `net-app/net-app-account/capacity-pool/volume` parameter's `availabilityZone`'s allowed set from `[0,1,2,3]` to `[-1,1,2,3]`. `-1` works in the same way as the previous `0` to specify that no zone is to be set

## 0.10.0

### Changes

- Initial version

### Breaking Changes

- None
