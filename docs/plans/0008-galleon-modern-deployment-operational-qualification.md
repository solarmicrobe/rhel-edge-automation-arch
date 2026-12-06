# Plan 0008: Galleon Modern Deployment Operational Qualification

## Status and authority

Latest live state: the user approved C1/A1/O1 and the control-only smoke ran on December 3.
The [runtime receipt](0008-galleon-control-only-smoke-receipt.md) records six Ready ArgoCD pods
and an empty Synced/Healthy Application. The user subsequently accepted the observed Tekton
grants as Galleon platform baseline and directed the smoke be recorded as passed. Resources are
retained; only retained-VM preparation is authorized, without additional workload deployment.
Earlier assessment-stage authority statements below are historical and superseded for this slice.

Active assessment and planning; first read-only assessment completed on **2026-12-02 (America/Chicago)**.
Planning disposition: **route**. A control-only smoke test is a plausible next operational slice,
but live mutation is not authorized and its access and resource gates remain open. VM and artifact
tests are blocked by prerequisites as well as constrained memory placement. No deployment passed.

The user selected Galleon, requested incremental qualification and shared-service reuse, and
authorized read-only assessment and local documentation only. This is a new plan, with no inherited
Plan 0007 repair budget. The repository is the durable owner; no ticket, workboard, or agent-control
policy was found or invented. One coherent assessment/planning pass was sufficient; no independent
component implementation plans were dispatched.

Observed repository baseline: `custom`, HEAD `e4def9f36060500785a76d21d0691ef294fa5a65`, matching
the supplied previously published baseline. Remote equality was not rechecked in this assessment.
The modified `goal-prompt-deployment-modes-component-lifecycle-permissions.md` and untracked
`goal-plan-0007-remaining.md` were preserved. No reset, branch switch, commit, or push occurred.

Canonical intent:

- [ADR 0001](../adr/0001-modern-rfe-architecture.md): workload GitOps with explicit shared-service ownership.
- [Plan 0007 status and final closeout](0007-deployment-modes-component-lifecycle-permissions.md#authorized-publication-and-full-delivery-closeout-2026-11-11): completed local implementation, render, review and publication scope; live runtime unverified.
- [Plan 0005](0005-no-vm-artifact-workflow-evaluation.md) and [Plan 0006](0006-rhel-target-runtime-boundary.md): retain the DataSource-backed VM and current RHEL 8 workflow; RHEL 9 qualification and bootc decisions remain separate.
- [Modern initialization](../../README.md#modern-initialization-preferred), [modern values](../../setup/values-modern.yaml) and the two BYO overlays are implementation inputs, not evidence of live readiness.

## Environment and evidence provenance

Live baseline collected at `2026-12-03T03:37:37Z` (December 2, 21:37 CST), with
prerequisite follow-up beginning `2026-12-03T03:38:28Z`. These are point-in-time reads,
not a utilization history or a reservation. The [assessment procedure](0008-galleon-read-only-assessment.md)
records repeatable queries and the resource calculation. This document retains the relevant
sanitized results; raw workload inventories and credentials are not committed.

| Identity check | Observed evidence |
| --- | --- |
| Homelab source | `/Users/russell/src/solarmicrobe/openshift-galleon`; `/Users/russell/src/openshift-galleon` resolves to the same worktree through `/Users/russell/src/github.com/solarmicrobe/openshift-galleon` |
| Source authority | Git origin `git@github.com:solarmicrobe/openshift-galleon.git`; bootstrap README documents API VIP `10.6.50.1` and `api.galleon.lab.rezzell.com`. That worktree is dirty and was not edited; live observations take precedence over local desired state. |
| Explicit access | Existing `/Users/russell/.kube/config`, context `galleon/kubeadmin`; endpoint inspected with `config view --minify` using server-only output |
| Live infrastructure | `galleon-9rtp4`, BareMetal, `https://api.galleon.lab.rezzell.com:6443` |
| Live cluster ID | `ceb9029d-a6fb-438a-9157-bccfa8f7c224` from ClusterVersion |
| Version/health | Desired/applied `4.21.36`; Available=True, Failing=False, Progressing=False. No ClusterOperator Available=False, Degraded=True or Progressing=True in the sample. This does not cover every add-on. |
| Access limitation | Sandboxed DNS failed with `no such host`; the same identity query succeeded outside the sandbox. Subsequent authorized reads used existing credentials outside the sandbox. No login, credential replacement or TLS bypass. |

Every API command supplied the explicit kubeconfig/context and a bounded request timeout.
No Secret values, pod exec, logs, provisioning, reconciliation, or cluster writes were used.
Cluster-wide pod resource specifications were needed for accounting; unrelated workload content
was not retained in this plan.

## Compute and placement baseline

CPU is in cores; memory is GiB. Node suffixes below refer to `cse217-00-{a,b,c}.lab.rezzell.com`.
All three nodes have control-plane/master/worker roles, Ready=True, no taints, and
`unschedulable=false`. MemoryPressure, DiskPressure and PIDPressure were False on each.
Scheduler `mastersSchedulable=true`; no default node selector appeared in its spec.

| Node | Alloc CPU / GiB | Requested CPU / GiB | Limits CPU / GiB | Actual CPU / GiB | Alloc minus requests CPU / GiB |
| --- | --- | --- | --- | --- | --- |
| a | 47.500 / 59.669 | 16.792 / 44.730 | 25.510 / 57.102 | 4.072 / 39.243 | 30.708 / 14.938 |
| b | 47.500 / 59.668 | 19.837 / 55.947 | 26.433 / 57.879 | 3.970 / 46.562 | 27.663 / 3.721 |
| c | 47.500 / 59.672 | 24.369 / 56.169 | 39.460 / 74.467 | 7.223 / 42.291 | 23.131 / 3.503 |
| Total | 142.500 / 179.009 | 60.998 / 156.847 | 91.403 / 189.447 | 15.264 / 128.096 | 81.502 / 22.162 |

Requests/limits count assigned, nonterminal pods, including scheduled Pending pods; ordinary init
peaks, restartable init containers and pod overhead are accounted for. Missing resource fields
count as zero declared resources, not zero consumption. Several Pipelines containers have no
declared requests/limits. Pending unassigned demand must be examined separately on every rerun.
This calculation does not substitute for admission-time resources of future operator-created pods.
An additional resources-only query found no current pod-level resource budgets.

Actual usage comes from `metrics.k8s.io` node samples at `03:37:02–03:37:09Z`, with windows of
roughly 10–20 seconds. Allocatable minus actual usage is approximately 50.9 GiB cluster-wide,
but is **not reliable workload headroom**: scheduler requests already reserve much of it,
limits exceed allocatable memory on node c, and unrequested workloads can grow. Historical peaks,
OOM/eviction history, operational reserve and node-failure recovery capacity were not established.

Only node a has request space for a 6 GiB guest before virtualization overhead and platform
activation costs. Nodes b/c cannot fit that guest memory request even before overhead. Cluster
totals therefore cannot qualify the VM. No node advertises `kubevirt.io/schedulable` or KVM
allocatable resources in this snapshot. No eligible virtualization placement is established.

Four pods were Pending, all already assigned to nodes: two ContainerCreating and two
ImagePullBackOff (missing image manifests). There were no current FailedScheduling events
in the bounded event query. Pending does not demonstrate insufficient scheduling capacity here;
event retention and a short sample cannot prove that scheduling failures never occur.

## Storage and shared-service readiness matrix

| Capability | Observed evidence | Disposition and ownership |
| --- | --- | --- |
| GitOps | GitOps operator `1.22.4` Succeeded; `openshift-gitops/openshift-gitops` ArgoCD Available. Controller SA `openshift-gitops-argocd-application-controller`. Projects: default, homelab-edge, homelab-edge-bootstrap, platform-project, workloads-project; no `rfe`. | Reuse platform operator. Existing cluster ArgoCD is a BYO candidate, not permission approval. Dedicated RFE instance absent. Operator env `ARGOCD_CLUSTER_CONFIG_NAMESPACES=openshift-gitops` does not establish reconciliation/access for proposed `rfe-gitops`; verify it before managed mode. |
| Virtualization | HCO CSV `4.21.29` Succeeded and operator deployments available. No HyperConverged object cluster-wide. VM, VMI, DataSource and StorageProfile resource types absent; HCO/KubeVirt/CDI operator-level CRDs exist. | Missing configured platform prerequisite, not proof of an RFE defect or a working virtualization runtime. Platform owner must assess activation cost and authorize any configuration separately; do not reinstall operator. No live retained VM configuration can be inspected while VM API is absent. |
| Pipelines | Operator `1.24.4` Succeeded, TektonConfig Ready/ComponentsReady=True. | Reuse. `clustertasks.tekton.dev` API absent, while current pipelines reference `git-clone` as ClusterTask. Workflow compatibility blocker requires a bounded implementation decision; do not install legacy APIs implicitly. |
| ODF/Ceph | ODF components `4.21.17-rhodf` Succeeded. CephCluster Ready but `HEALTH_WARN`; recent daemon crashes and insecure-auth-key warnings, previous health `HEALTH_ERR`. Storage Argo Application Synced/Progressing. | Reuse existing platform-owned storage only after owner disposition of health warnings. Raw available bytes are not guaranteed provisionable workload space. |
| Block/filesystem provisioning | Default `ocs-storagecluster-ceph-rbd`, Immediate, expansion=true; CephFS Immediate, expansion=true. CSI drivers present. `localblock-odf` has no dynamic provisioner, WaitForFirstConsumer. | RBD is existing default candidate. Observed RBD PVCs use RWO/RWOP Filesystem. CephFS supported access modes and virtualization StorageProfiles are unverified. Do not select local ODF disks for application claims. SC has no allowedTopologies; this does not establish every volume's placement or clone compatibility. |
| Storage capacity/usage | 62 PVCs, all Bound, no Pending/Lost. No RFE, Nexus, HTTPD or RHEL8 source PVC matched. Quay databases: 2 × 50 GiB RWO; NooBaa DB replicas: 2 × 50 GiB RWOP, all RBD Filesystem. Ceph reports 24,004,787,208,192 total / 21,740,130,172,928 available raw bytes. No CSIStorageCapacity objects; drivers report storageCapacity=false. | Physical capacity appears ample for chart-sized claims, subject to replication, pool quotas, reserve and health. Filesystem bytes used/free per PVC, object bucket quotas/usage and thin-provisioned commitments were not measured. Bound size is not used bytes. |
| Object storage | NooBaa Ready; `openshift-storage.noobaa.io` and Ceph RGW bucket SCs present. | Reuse externally provisioned, explicitly scoped buckets/accounts. Endpoint reachability, bucket ownership and credentials remain unverified; no bucket creation or Secret reads. |
| Registry | Quay Available=True at `quay.apps.galleon.lab.rezzell.com`; also RolloutBlocked=True due to unsupported redis resource override. Integrated registry service and default route exist. | Reuse one explicitly selected registry endpoint. Resolve/disposition Quay rollout warning with platform owner. Repository permissions and push/pull credentials are unknown. A route is not an authenticated push/pull test. |
| Nexus / HTTP serving | No matching Nexus/HTTPD service, route or PVC in the inventory. No `rfe` or `rfe-gitops` namespace. | Missing/unconfirmed connection prerequisites; external services may exist elsewhere. Do not infer an endpoint or install a replacement. Managed HTTPD is a later explicit option. |

Existing cluster Argo Applications for `openshift-cnv`, `openshift-pipelines`, `openshift-storage`,
`openshift-local-storage` and `quay` point to `git@github.com:solarmicrobe/openshift-galleon.git`
at `HEAD`, under `clusters/galleon/namespaces/...`. These are observed platform GitOps ownership
boundaries, not RFE-owned dependencies. Argo Healthy for `openshift-cnv` covers the declared
operator objects and does not contradict the absence of a configured virtualization runtime.

## Requirements derived from current charts

| Increment | Repository requirement | Capacity conclusion |
| --- | --- | --- |
| Managed control plane only | `charts/argocd/templates/argocd.yaml` sets repo-server request 250m/256Mi and limit 1 CPU/1024Mi. Controller, server, Redis, Dex and other defaults are left to the existing operator. Namespaced RBAC, AppProject and Applications have no independent pod footprint. | Full managed footprint is unknown until operator defaults/admission are resolved. Do not treat 256Mi as the whole control plane or shrink operator defaults to fit. Existing cluster Argo's six core component pods request about 1.625 CPU/3.125 GiB, only a comparison, not a new-instance guarantee. |
| BYO cluster control smoke | Existing ArgoCD, external AppProject/permissions, no VM/HTTPD/workflows. | Lowest incremental compute candidate; existing controller/repo load can still grow. Project and namespace grants remain missing. Test modes serially. |
| Retained VM | `charts/image-builder-vm/values.yaml`: one guest, 2 vCPU, 6Gi memory, 150Gi root DataVolume from `rhel8` DataSource in `openshift-virtualization-os-images`; runStrategy Always. Template specifies guest memory request, not a 2-core pod request or full launcher overhead. DataSource storage delegates class/access/volume defaults to CDI. | No executable fit now: APIs/source/virt-node capability absent. Even after activation, only node a is a raw memory candidate; launcher overhead, import/clone pods, new platform pods and reserves must fit there. Do not reduce the guest below chart configuration to manufacture a pass. |
| Guest configuration | PostSync Ansible Job, no explicit resource requests/limits; 1800s deadline. Modern DataSource path avoids legacy downloader. | Enabling managed VM also enables guest configuration. Include job admission defaults and guest package/compose peaks before authorizing that stage. |
| Managed HTTPD | One replica requests/limits 500m CPU/512Mi; 100Gi RWO Filesystem PVC, default class. | Small steady workload, but image, storage health and writable serving boundary remain gates. RWO placement and rollout attachment need checking; do not assume multi-node shared writes. |
| One artifact workflow | Pipelines/Tasks are definitions until a PipelineRun starts. Current task steps have no explicit compute budgets. Example `examples/pipelines/volumeclaimtemplate.yaml` requests 3Gi RWO workspace. Parallel clone tasks may occur within one PipelineRun. | No defensible complete numeric workflow budget yet. 3Gi is an example, not proven ISO/compose scratch sufficiency. Resolve git-clone compatibility and budget runner/helper/sidecar/init resources, scratch and VM compose peaks before execution. |

A local-only `./setup/init.sh --render --values <control-only-overlay>` succeeded with every
workflow false and virtualization/ODF/Pipelines/registry/Nexus/VM/HTTPD disabled. It emitted the
managed ArgoCD and administrative/application layers; no workload pod/PVC was directly emitted.
The initializer also validates local descendant charts. This proves render acceptance only;
it does not qualify operator defaults, application synchronization, images or live authorization.
The [procedure](0008-galleon-read-only-assessment.md#local-control-only-candidate) contains that overlay.

## Proposed boundaries and bounded stages

The following choices are **proposed**, not ratified environment configuration. Shared components
remain platform-owned/BYO. Prefer the modern managed namespace ArgoCD path once its footprint and
operator watch boundary are known; use BYO cluster mode first only if the user selects that lower
incremental-cost route. Do not silently replace the selected default with another mode.

Proposed dedicated control namespace `rfe-gitops` and workload namespace `rfe` do not exist.
The platform owner must create/approve the workload namespace, quotas/LimitRanges, controller
watch/access boundary and required credentials. Managed initialization owns only its new control
namespace and dedicated ArgoCD; its least-privilege runtime grants and Applications-only grant
must be reviewed. Workload ArgoCD must not gain RBAC-management or unrelated cluster access.
BYO modes retain external AppProject and permission ownership by default; no object creation flags
are enabled merely to make tests pass. The existing admin credential used for assessment is not
the proposed runtime identity.

| Stage | Entry gate | Acceptance / stop condition |
| --- | --- | --- |
| 0. Assessment and plan (this stage) | Authorized read-only access | Identity and bounded baseline recorded; missing evidence explicit; procedure and roadmap verified. No cluster changes. Complete. |
| 1. Control/application smoke (proposed) | Explicit mutation authorization; selected mode; pre-existing workload namespace; verified operator watch and full per-pod footprint or external BYO grants/project; reviewed, source-pinned environment values and complete rendered inventory | Exactly one control mode, no VM/HTTPD/workflows/operators. Actual controller ready and expected Applications reconcile; runtime identity can access only intended namespaces/resources. No unrelated reconciliation/prune. Stop on pressure, Pending/eviction/OOM, unexpected resources or authorization failure. |
| 2. Retained VM (proposed) | Platform-owned HCO/runtime/DataSource ready; served VM API/version compatible with chart; eligible node with guest + overhead + hooks/import budget and owner-approved reserve; 150Gi clone/storage fit; usable runner and approved RHSM/SSH Secret references | One DataSource-backed VM ready; expected root volume/source and guest resources; bounded guest configuration succeeds, SSH/composer/RHSM checked under separate operational authorization. No artifact compose yet. Stop and classify failure before retry. |
| 3. Artifact qualification (proposed) | git-clone ClusterTask compatibility resolved; valid runner/HTTPD images and publication endpoints; scoped credentials; per-run resource/storage budget and cleanup inventory reviewed | Start with existing-artifact stage/publication to isolate endpoint behavior, then one compose/publish, kickstart and ISO path sequentially. Record input/output digests, endpoints, guest/task status, peaks and produced-artifact retrieval. Render success is never runtime acceptance. |
| 4. Both BYO modes (proposed) | Capacity/access gates met; externally owned AppProjects/controller identities verified for each instance; workload ownership transferred or isolated to prevent competing controllers | Qualify byo-rfe-argocd and byo-cluster-argocd one at a time; no operator/instance reinstall, no unintended BYO mutation, no overlapping ownership. Reuse prior dedicated instance for BYO only with explicit ownership transfer. |

Safe proposed concurrency is **one qualification stage and at most one PipelineRun/compose at a
time**, with one VM. No overlap with imports, VM activation or control-mode transition. This is
a ceiling, not a capacity approval: intra-run parallel tasks and platform background work still
need budget. Do not run the reference full stack, HA/failover, concurrent composes or duplicate
registries/storage stacks before the upgrade and a new assessment.

Before any later mutation, record a resource inventory and cleanup owner. RFE owns only explicitly
created test Applications, namespaced grants, workload definitions, VM/root PVC, HTTPD PVC and
workspace/artifacts selected for cleanup. Retain produced artifacts and VM disk until user disposition;
review Argo prune/self-heal and finalizers before removal. Platform owner retains shared operators,
ArgoCD in BYO mode, ODF/buckets/accounts, registry/Nexus services and external grants. No cleanup
is authorized by this assessment, and deleting a control namespace must not be used as generic cleanup.

## Feasible now, blockers and upgrade recheck

**Feasible now:** further read-only admission/watch/storage investigations, exact environment values
preparation, render review and a bounded fix proposal for ClusterTask compatibility. A small
control-only runtime smoke is conditionally plausible, pending the stage-1 gates and authorization.

**Missing prerequisites:** configured Virtualization runtime, RHEL8 DataSource and eligible nodes;
chart-compatible git-clone task resolution; RFE namespace/AppProject/access; usable images,
registry/Nexus/HTTP connections and credential references; complete managed Argo and task budgets.
Ceph warnings and Quay RolloutBlocked require platform-owner disposition. These are distinct from
an RFE implementation defect; the task reference mismatch is a concrete implementation compatibility
candidate, and needs its own bounded change/review rather than a capacity retry.

**After capacity upgrade:** repeat the identity, version and full baseline; recheck all node roles,
taints, selectors, allocatable/requested/actual resources and historical peaks; establish explicit
reserve and failure-domain policy. Recheck HCO/KubeVirt/CDI versions, served VM API (the chart uses
`kubevirt.io/v1alpha3`), KVM device capacity and schedulable nodes, DataSource readiness/size/clone
permissions, StorageProfile defaults and access modes. Reassess per-node VM+overhead+import+hook
fit, managed Argo defaults, workflow helper pods, workspace growth and guest disk usage. Verify
Ceph health/replication/pool quotas and PVC usage; Quay rollout state and authenticated endpoints;
Tekton task compatibility and namespace/SCC/network/RBAC boundaries. Re-run the smallest smoke
before VM/artifact stages. An upgrade does not automatically clear missing configuration or defects.

Defer concurrent/HA/failover and stress tests until this recheck supports them. A runnable RHEL 9
profile and a separate bootc/image-mode target/build-location/privilege/first-artifact decision
remain roadmap proposals, not Plan 0008 commitments. No current vendor-support claim is inferred
from Plans 0005/0006's historical research.

Next bounded action: prepare and review the chosen control-only environment overlay, establish
the operator/default-resource and namespace/access gates with platform ownership, then obtain
explicit authorization for that concrete stage. This assessment does not authorize apply.

### Control-only preparation checkpoint (2026-12-02)

The [control-only overlay and gate assessment](0008-galleon-control-only-gates.md) now supersedes
the earlier next-action wording above. The managed-mode candidate and four-object initializer
review manifest are prepared; resource and placement settings are now wired directly from the
overlay into the ArgoCD chart. Watch scope is statically resolved:
no operator change is proposed. Capacity has a provisional per-node fit with an explicit reserve
proposal; access records the operator-native control-namespace admin boundary rather than claiming
an Applications-only Kubernetes identity. Both need the documented operational gate decisions.

This narrower smoke disables even leaf Applications and targets only `rfe-gitops`; the absent
`rfe` workload namespace is therefore deferred to later component stages. It emits no workload
grants or resources. The initializer now consumes all resource and placement settings directly;
the separate patch has been removed. Default chart behavior is preserved when settings are omitted.
Disposition remains `route` for live execution. No cluster mutation is authorized or performed.

### Capacity and access decision checkpoint (2026-12-03)

The [control-only decision record](0008-galleon-control-only-approval-gates.md) refreshes live
identity, per-node accounting, normal init resources, admission selectors and static caller RBAC.
Node-a request space is now 13.813Gi. The current caller has verified group-to-cluster-admin RBAC;
user permission to mutate is separate and absent. Existing core init containers add no request
peak. Historical monitoring and exact installed-build source provenance remain unavailable through
existing authenticated read paths. Explicit capacity-risk (C1), namespace-privilege (A1) and
operational mutation (O1) decisions are recorded as pending, with preflight thresholds, later
read-only runtime checks and cleanup boundaries. No code/overlay changed and no cluster write ran.

### Passed smoke and retained-VM preparation (2026-12-03)

Explicit user acceptance closes the historical Tekton access stop and records the bounded
control-only smoke as passed. The [retained-VM qualification preparation](0008-galleon-retained-vm-qualification.md)
now owns the next-stage prerequisite/access/capacity gates. It records absent configured
Virtualization/DataSource APIs, tight per-node headroom and concrete local hook/RBAC/trust/source
readiness gaps. No VM, credential, namespace or platform configuration was deployed in preparation.

## Local retained-VM repair checkpoint (2026-12-05)

The [local repair receipt](0008-retained-vm-local-repairs.md) records separate boot-only and guest
configuration controls, artifact-independent runtime SA/RBAC, explicit entitlement export,
public CA inputs, Job budgets/retries and verified commit checkout. No cluster command or workload
deployment ran. The passed control-only render is unchanged. VM execution remains gated by
platform readiness, actual inputs, capacity, runtime validation and explicit authorization.

## Initial assessment verification receipt

The control-only render exited zero. Local Markdown link targets exist and `git diff --check`
passed; the initial document-only assessment did not require the implementation regression suite. The two
pre-existing user files still match their starting SHA-256 values (`9daf618f…c0a28` and
`88f1327e…18a`, respectively). Changes from this stage are limited to this plan, its read-only
procedure and the roadmap. No code, operational values or cluster resources changed. No live
deployment, image pull/push, guest execution or artifact test was performed.

The subsequent initializer wiring changed the ArgoCD chart, its default values and isolated
initializer tests. All 76 isolated checks passed, including direct budget/placement forwarding,
unchanged defaults, boolean false handling and invalid settings failing before stub API calls.
Direct initializer output equals the previously reviewed four-object proposal without a patch.
The generated review manifest and gate documentation now describe this supported path. No real
cluster operation ran during this implementation or verification.
