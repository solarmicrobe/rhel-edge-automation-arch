# Plan 0008: Boot-only Handoff — December 6

The local repair is published and a complete initializer review candidate is prepared.
**No VM execution is authorized or performed.** Fresh Galleon checks are blocked by authentication;
the platform/capacity conditions from December 3 are not assumed to have improved.

## Source checkpoint and preserved state

The repository's already-approved `origin/custom` was verified at baseline
`e4def9f36060500785a76d21d0691ef294fa5a65`, then fast-forwarded non-force to
**`feb15d9d1d8ed70b3bc7e4b3af2159f71e6ef0f2`**. A live `git ls-remote` returned that exact SHA
after push. This checkpoint includes the agent-owned control-plane work, local VM repairs,
module migration, tests and sanitized Plan 0008 receipts. The two human goal files were excluded
and retain their original hashes. The existing branch/checkout was not switched or reset.

The new [boot-only overlay](../../setup/values-galleon-vm-boot-only.yaml) pins both chart manager
layers to that published repair commit. The currently passed control-only profile remains pinned
to its original source and is unchanged; publishing this checkpoint does not update the live
Application, ArgoCD configuration or guest workloads.

The 32 focused VM contracts passed again on December 6. Earlier 835 render and 76 initializer
checks, syntax checks and inventory fixtures remain recorded in the
[local repair receipt](0008-retained-vm-local-repairs.md). No new runtime claim is inferred from them.

## Rendered review candidate

```bash
./setup/init.sh --render \
  --values setup/values-galleon-control-only.yaml \
  --values setup/values-galleon-vm-boot-only.yaml
```

Real Helm rendering and recursive descendant inspection, with cluster tools denied, produced:

- Eight initializer objects: existing control Namespace/ArgoCD, Applications-only control
  Role/RoleBinding, workload Role/RoleBinding in `rfe`, expanded `rfe` AppProject and the parent Application.
- One descendant `image-builder-vm` Application in `rfe-gitops`.
- One `rfe/image-builder-000` VM and its Service. The VM embeds one 150Gi DataVolume sourceRef
  to `openshift-virtualization-os-images/rhel8`, retains 2 vCPU/6Gi and runStrategy Always.

There is no configuration Job, runtime ServiceAccount, guest credential/token volume, Secret,
direct PVC, artifact workflow, PipelineRun or operator install in this candidate. CDI would still
create storage/import/launcher resources after an authorized apply. It is boot qualification,
not SSH, RHSM, composer or persistence/reboot qualification.

The AppProject allows only Application, VirtualMachine and Service kinds, forbids cluster kinds,
and names only `rfe-gitops`/`rfe` destinations. The proposed controller Role in `rfe` allows VM and
Service management plus read-only VMI/DataVolume/Pod/PVC health inspection. It grants no Secret,
Job, pod-exec, RBAC-management or SCC capability. All artifact switches remain off; existing
shared services remain disabled/BYO rather than installed. Initial automated synchronization
would create the VM when the Application is applied; false prune/self-heal does not prevent this.

## Remaining gates and required decisions

1. **Restore existing Galleon authentication.** On December 6 both infrastructure and
   ClusterVersion GETs returned `You must be logged in` / credentials required, outside the
   sandbox with the explicit existing kubeconfig/context. No login, token extraction, credential
   replacement or alternate identity was attempted. Live cluster identity and freshness could
   not be revalidated; further live assessment stopped.
2. **Platform and capacity.** After access is restored, recheck configured HCO/KubeVirt/CDI,
   served VM API/machine type, KVM scheduling, ready RHEL8 source, clone/storage defaults and
   Ceph health. The chart still emits `kubevirt.io/v1alpha3`; prove that served API or repair it
   against actual platform evidence. Recalculate eligible-node guest + launcher + import +
   incremental platform resources and reserve with current metrics. Activation/import are
   workload mutations requiring their own platform-owner authorization.
3. **Workload namespace and enrollment.** `rfe` must exist before initializer grants are applied.
   Creating it is not part of the candidate's Namespace phase. The proposed narrow RoleBinding
   is not proof that the namespace-scoped ArgoCD will enroll/cache `rfe`. Verify an operator-
   compatible enrollment method. Do not silently add a `managed-by` label or cluster-instance
   environment entry: those may introduce broader operator-managed permissions than this Role.
   Approval of admin-derived rights in the control namespace does not approve that expansion.
4. **Separate apply authorization.** Review exact direct and indirect resources, namespace/access
   changes, API/storage/placement evidence, disk retention and stop criteria, then authorize only
   one boot VM. This handoff is not that authorization. Do not apply the parent Application as
   an innocent intermediate step; it causes the descendant VM to synchronize automatically.

The accepted Tekton namespace baseline is preserved. It is not a substitute for the new VM
controller access decision, and no platform grant was changed. The existing control resources
remain retained. Guest configuration, public CA inputs, runner digest and repaired guest-source
pinning remain separate gates for a later configure stage.

Disposition: **route**. Code publication and offline handoff are complete; next required external
action is restored Galleon authentication, followed by fresh platform/capacity/access evidence.
No additional workload deployment, cleanup, retry or shared-operator change occurred.
