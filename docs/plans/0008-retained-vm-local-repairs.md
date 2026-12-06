# Plan 0008: Retained-VM Local Repair Receipt

The bounded local repair slice is implemented. No cluster command, deployment, guest execution,
credential provisioning, commit or push ran in this slice. The passed control-only manifest is
unchanged. VM execution remains unauthorized and depends on the
[qualification gates](0008-galleon-retained-vm-qualification.md).

December 6 checkpoint: the repair is now published at `feb15d9d1d8ed70b3bc7e4b3af2159f71e6ef0f2`,
with live origin/custom equality verified. The [boot-only handoff](0008-galleon-boot-only-handoff.md)
records a pinned initializer candidate and a new authentication blocker. The no-commit/push
statement above describes the earlier local-only repair slice; no cluster mutation accompanied publication.

## Supported values and behavior

`imageBuilderVM.configuration` is consumed by the VM chart and forwarded by the existing
initializer's root `imageBuilderVM` values path:

| Setting | Behavior |
| --- | --- |
| `enabled: false` | Boot-only DataSource VM and Service; no PostSync configuration Job, RHSM/SSH guest disks, guest service-account disk or credential boot commands. No VM-only runtime SA/RBAC is needed. |
| `enabled: true` | Configuration Job and existing guest credential/token volumes; runtime `rfe-automation` identity can be created independently of artifact workflows. This still requires guest/credential authorization. |
| `resources` | Explicit Job container requests/limits; no budget reduction is inferred from Galleon capacity. |
| `backoffLimit`, `restartPolicy` | Explicit retry policy. Review configure profile selects `0` and `Never`; legacy defaults remain `6` and `OnFailure`. |
| `sourceRevision` | Optional full lowercase 40-character commit SHA. Fetch, detached checkout and exact HEAD verification fail closed. Empty retains the historical branch checkout for compatibility. |
| `exportEntitlements` | Explicit export control. Defaults off for modern modes, on only for reference-full-stack. False prevents S2I entitlement/config/CA Secret export even when guest configuration runs. |
| `trust.mode: provided` | Mount an existing same-namespace public CA ConfigMap using `configMapName` and `configMapKey`; consume it as the guest trust input without querying cluster proxy/ingress or certificate Secrets. |
| `trust.mode: cluster` | Historical cluster trust discovery remains available for compatibility; modern external access requirements are not automatically granted. |

The [boot-only review values](evidence/0008-galleon-retained-vm-review-values.yaml) now render only
one VM and one Service. The [configure review values](evidence/0008-galleon-retained-vm-configure-review-values.yaml)
are a second layer for offline review: provided public CA input, no entitlement export,
250m/1Gi requests, 1 CPU/2Gi limits and no retry. These are proposed budgets, not measured fit.
They are chart-review inputs, not a ready initializer deployment profile.

No usable runner digest or live commit was invented. Before execution, publish/verify a commit
containing the repaired playbook and trust role, set `sourceRevision` to that commit, and select
a qualified immutable runner image. Pinning the old baseline commit would run the old playbook,
which does not implement these new controls. Dynamic Ansible collection installation remains
an additional dependency/provenance gate; no package or collection was installed in this slice.

## Access and credential boundaries

With artifact workflows off and managed guest configuration on, managed runtime permissions now
render exactly a ServiceAccount, Role and RoleBinding. The default VM-only Role is **get/list on
namespaced VirtualMachineInstances only**. It does not grant pod exec, SCC use, image/route/deployment
management, cross-namespace access or Secret creation. The runner must be compatible with its
actual restricted execution context; the accepted platform `pipeline` account is not reused.

Explicit entitlement export adds namespace Secret get/create/patch/update. Kubernetes cannot
name-limit `create`; this broader opt-in must be reviewed before execution. External permission
ownership still creates no runtime grants. Existing artifact-workflow and reference RBAC paths
retain their previous behavior.

The provided-trust path requires an externally supplied **public certificate bundle**, not a Secret
or private key. Input checks reject empty/non-certificate and private-key material before common
certificate parsing; input tasks suppress logs defensively. Historical trust discovery was moved
unchanged into `cluster-trust.yaml` and is conditionally included only for cluster mode. RHSM
registration and explicit entitlement export suppress sensitive task output.

Configured mode still mounts RHSM/SSH credentials and the runtime service-account disk into the
guest. Their scope and token lifetime remain execution-review items. Boot-only avoids those
mounts and does not provide SSH qualification. No automatic public CA ConfigMap or credential
creation is introduced.

## Verification and review

- 835 existing render contracts passed (397 core, 215 workflow, 100 operator/RBAC, 123 recursive modern/admin).
- 76 isolated initializer checks passed with real Helm, dummy kubeconfig and stub kubectl.
- 32 focused VM contracts passed, including root initializer forwarding with cluster tools denied,
  actual local Git pinning and localhost public-trust input checks.
- The approved control-only manifest still compares equal; document links and whitespace checks passed.

The new focused contracts exercise real Helm, the actual initializer with cluster tools denied,
real Git against a local two-commit repository, and localhost-only Ansible trust input tasks.
They cover boot-only volume/disk consistency, separate VM runtime RBAC, external ownership,
explicit export, resource/retry/trust forwarding, later immutable checkout and missing-commit
failure, and private-key input rejection. No test contacts Galleon or a subscription service.

Historical complete-manifest comparisons still protect the VM, Service and unchanged Job fields.
The intentional setup-command/revision/retry changes are excluded from those old Job snapshots
and covered by the focused contracts instead. The approved four-object control render matches
the previously passed manifest exactly.

A local review using `code-reviewer` found and corrected a boot-only disk serial escaping its
conditional block, and ensured the checkout sets the actual Ansible config path in the shell.
No remaining local correctness/security finding was identified in this bounded pass. This was
a same-agent review, not an independent review or a live-runtime approval.

The initial syntax check was blocked by the missing legacy `community.kubernetes` namespace.
A focused follow-up migrated the retained-VM playbook, managed inventory and trust tasks to
`kubernetes.core`, the replacement identified by the
[collection's migration guidance](https://github.com/ansible-collections/community.kubernetes).
`ansible/collections/requirements.yaml` now pins `kubernetes.core` 6.3.0, matching the already
installed local collection; other legacy workflows retain their existing community requirement.
No collection, Python package or global Ansible configuration was installed or changed.

The VM playbook and an additional static import of the full VM role and modified task files now
pass real `ansible-playbook --syntax-check`. The 32 focused contracts include those checks as well
as the existing localhost input tests. The local collection metadata requires ansible-core >=2.16;
that runner compatibility and its Python/Kubernetes-client requirements must be qualified before
execution. Syntax checking validates module resolution and task structure, not API authorization,
certificate contents, guest installation, subscription registration or entitlement export.

## Remaining execution gates

The configured Virtualization runtime, served VM API compatibility, ready RHEL8 DataSource,
StorageProfile/clone behavior, storage-health disposition and full per-node capacity remain open.
No new live assessment was made on December 5; the December 3 baseline must be refreshed before
execution. The current chart's `kubevirt.io/v1alpha3` VM API was not changed without a served API
to validate against. Runner image, published runtime commit, public CA bundle, optional credentials,
configuration budget, AppProject/workload permissions and cleanup decisions remain required inputs.

Next slice: review/publish the local repair and prepare a complete **boot-only first** handoff
once platform/capacity gates can pass. Configured guest execution is a separate approval boundary.
Do not deploy the VM or enable artifact workflows merely because local contracts passed.
