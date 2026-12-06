# Plan 0008: Galleon Control-only Overlay and Gates

The user approved C1/A1/O1 and the bounded initializer run was completed. The
[runtime receipt](0008-galleon-control-only-smoke-receipt.md) is now authoritative for live state:
six Ready pods and a Synced/Healthy empty Application, now passed after explicit user acceptance
of the observed Tekton grants as Galleon platform baseline. Resources remain running for inspection. No corrective
mutation or cleanup is authorized. The preparation statements below describe the earlier gate
assessment and are superseded by the decision record and runtime receipt.

The managed control-only candidate is prepared and locally verified. **No cluster mutation is
authorized or performed.** Operator watch configuration supports the proposed namespace without
an operator change. Resources and access are now explicit review proposals; operational reserve,
operator-created permissions and final admission/reconciliation still need the gates below.

Inputs and review output:

- [Galleon overlay](../../setup/values-galleon-control-only.yaml)
- [Initializer-rendered review manifest](evidence/0008-galleon-control-only-review.yaml)

The initializer now consumes resource and placement settings directly from the overlay.
The separate resource patch has been removed. The ArgoCD chart exposes
`argocd.resources.{controller,applicationSet,repo,server,redis,dex}`, `argocd.nodePlacement`,
`argocd.ha.enabled` and `argocd.applicationSet.enabled`; defaults preserve the previous repo
budget and omit other optional settings. No generic spec or permission override is introduced.
The emitted four-object desired state equals the previous reviewed proposal. Live gates remain
open; this change does not authorize apply.

## Evidence and bounded scope

Repository remains `custom` at `e4def9f36060500785a76d21d0691ef294fa5a65`. Both user-owned goal
files retain their starting hashes. Live identity was revalidated with the existing explicit
kubeconfig/context: API `https://api.galleon.lab.rezzell.com:6443`, infrastructure `galleon-9rtp4`,
cluster ID `ceb9029d-a6fb-438a-9157-bccfa8f7c224`, OpenShift `4.21.36`.
Operator/access evidence began at `2026-12-03T04:00:22Z` (December 2, 22:00 CST);
capacity was refreshed at `2026-12-03T04:05:08Z`. See the [assessment procedure](0008-galleon-read-only-assessment.md)
for the identity gate and resource calculation.

The candidate preserves `managed-rfe-argocd`. Exactly four directly rendered objects remain:

| Object | Namespace / name | Owner and purpose |
| --- | --- | --- |
| Namespace | `rfe-gitops` | New dedicated control namespace, created only under later administrator authorization |
| ArgoCD | `rfe-gitops/rfe-argocd` | RFE-owned CR; existing platform operator owns its generated operand resources |
| AppProject | `rfe-gitops/rfe` | One exact source repository; only this namespace as destination; all cluster kinds denied; only Application kind allowed in namespaced sync |
| Application | `rfe-gitops/rfe-automation` | Empty application-manager smoke at exact source commit `e4def9f…a65` |

Every component other than GitOps and every artifact workflow is disabled. The three leaf
Applications are also explicitly disabled, so recursive rendering creates no workload objects.
For this bounded slice, even the empty manager destination is `rfe-gitops`; the future workload
namespace `rfe` remains absent and untouched. This is not a full deployment overlay or a change
to the proposed separate `rfe` workload boundary for later stages.

There are no rendered Secrets, Roles, RoleBindings, cluster grants, storage claims, operator
installs, VM objects, HTTPD, Tasks, Pipelines or runs. Inactive inherited runner/HTTPD placeholders
cannot launch pods in this candidate. The ArgoCD operator's own images are still needed; their
successful pull for a new instance has not been tested.

Chart sources are pinned in both manager layers. Prune and self-heal are false in the emitted
Application; automated sync remains present and will perform an initial sync after creation.
The application retry limit is finite (one retry). Initial synchronization of this empty manager
does not prove a descendant workload or artifact path. No guest/runtime clone is used, so its
inactive branch settings are not presented as an immutable runtime-source solution.

## Operator watch gate: statically resolved

Observed existing operator configuration:

- CSV `openshift-gitops-operator.v1.22.4` advertises only AllNamespaces installation as supported.
- OperatorGroup `openshift-gitops-operator-j756v` has no target namespace restriction;
  status namespaces is `[""]` (all namespaces).
- Running operator has no `WATCH_NAMESPACE` environment restriction or namespace-limiting args.
- Its ServiceAccount `openshift-gitops-operator-controller-manager` is bound to cluster roles
  granting reconciliation of ArgoCDs and operand resources, including namespaces and RBAC.
- `ARGOCD_CLUSTER_CONFIG_NAMESPACES` is exactly `openshift-gitops`.
- Operator image is pinned at digest
  `sha256:410eb30a39ca34f42dd892e3876031a7689e6035ea2a8060212656fd7b926fd3`.

The last environment variable chooses elevated cluster-configuration instances; it is not the
operator watch list. Do **not** add `rfe-gitops` there. This distinction is documented in
[Red Hat GitOps 1.22 cluster configuration](https://docs.redhat.com/en/documentation/red_hat_openshift_gitops/1.22/html/declarative_cluster_configuration/configuring-an-openshift-cluster-by-deploying-an-application-with-cluster-configurations).
No Subscription/OperatorGroup/operator Deployment edit or operator reinstall is needed for
watch scope on the observed configuration. Actual reconciliation remains a later runtime check.

## Resource gate: explicit proposal with arithmetic fit

The live cluster ArgoCD's resource configuration is not a default for custom instances. The
repository's default profile sets only repo-server resources. Installed CRD schemas do not default the omitted
budgets. Upstream release source was inspected to distinguish the default cluster instance's
`NewCR` sizing from custom-instance reconciliation:
[GitOps release source](https://github.com/redhat-developer/gitops-operator/blob/675afd84b12d347e380beb5229eb29150da65564/controllers/argocd/argocd.go),
[upstream controller resources](https://github.com/argoproj-labs/argocd-operator/blob/fbe713f7edcd/controllers/argocd/util.go).
This release-branch snapshot is not asserted to be the exact installed image build. Explicit
overlay budgets avoid depending on those inferred defaults.

The proposal copies the observed six core component budgets from the existing cluster instance,
including its larger 2 GiB controller request, without copying its elevated access or Applications.
These are selected starting budgets, not vendor minima or measured requirements of this smoke.

| Component (one each) | CPU / memory request | CPU / memory limit |
| --- | --- | --- |
| Application controller | 500m / 2Gi | 2 / 4Gi |
| ApplicationSet controller | 250m / 512Mi | 2 / 1Gi |
| Repo server | 250m / 256Mi | 1 / 1Gi |
| API server | 125m / 128Mi | 500m / 256Mi |
| Redis | 250m / 128Mi | 500m / 256Mi |
| Dex | 250m / 128Mi | 500m / 256Mi |
| Steady sum | **1.625 / 3.125Gi** | **6.5 / 6.75Gi** |

HA is explicitly false; no Redis HAProxy/replica set is budgeted. ApplicationSet is explicitly
enabled to avoid depending on its implicit default. The overlay selects node
`cse217-00-a.lab.rezzell.com` using its verified `kubernetes.io/hostname` label. No taint bypass,
new node label or scheduler change is proposed. This is a single-node test control plane, with
no availability or node-failure guarantee.

| Node | Alloc GiB | Requested GiB | Request space GiB | Actual GiB | Placement decision |
| --- | --- | --- | --- | --- | --- |
| a | 59.669 | 44.730 | 14.938 | 39.646 | Proposed only target |
| b | 59.668 | 55.947 | 3.721 | 46.846 | Excluded from this candidate |
| c | 59.672 | 56.169 | 3.503 | 42.369 | Excluded from this candidate |

CPU request space on node a is 30.708 cores; sampled usage is 3.574 cores. All three nodes
remain Ready, untainted and schedulable without pressure conditions. Resource requests and limits
are unchanged from the first baseline; usage samples are newer.

**Proposed gate:** reserve a conservative second steady footprint for startup/rollout overlap
(total 3.25 CPU / 6.25Gi requested) and leave an additional 4Gi of request space unused on node a.
That leaves approximately **4.688Gi** beyond this allowance and reserve in the sample. This
reserve is a planning proposal requiring operator acceptance, not an established platform policy.
Do not claim all replicas must exist simultaneously; the doubled footprint is a budget allowance.

The second footprint is not a measured upper bound for init containers, Redis initialization jobs,
admission-injected containers, ephemeral storage, or future operator version changes. Before
later mutation, resolve those generated pod specifications and account for them against this
allowance; stop if their peak exceeds it. No ClusterResourceQuota exists, and neither target
namespace exists, so namespace quotas/LimitRanges are not yet present. VPA's webhook matches
pod creation broadly; exact new-pod admission behavior is not proven by static schema checking.

Existing node-a limits already total 57.102Gi. Adding even steady candidate limits exceeds
allocatable memory; the cluster remains overcommitted. Sampled usage plus doubled candidate
limits is about 53.146Gi, but existing workloads can grow. Historical peaks, OOM/eviction history
and reserve acceptance remain open. Thus the **arithmetic fit is provisional**, not a live
capacity pass. Refresh placement, usage and pressure immediately before a later authorized run.

## Access gate: concrete boundary, operator privileges still material

Expected future controller identity:
`system:serviceaccount:rfe-gitops:rfe-argocd-argocd-application-controller`.
It does not exist yet. The operator watch identity is separate and already privileged.

The overlay disables repository namespace grants because this slice has no workload resources.
It also disables cluster capabilities and limits the AppProject to Applications in `rfe-gitops`.
The ArgoCD user default policy is `role:readonly`. These settings do not reduce the operator's
native Kubernetes grants. A managed namespace instance receives operator-generated access in
its own namespace, including an application-controller role derived from Kubernetes `admin`.
That can include RBAC management inside **the dedicated control namespace**. It must not be
described as an Applications-only Kubernetes identity. AppProject restrictions constrain Argo
sync behavior; they do not remove the ServiceAccount's underlying Kubernetes permissions.

The [versioned operator hook](https://github.com/redhat-developer/gitops-operator/blob/675afd84b12d347e380beb5229eb29150da65564/controllers/argocd/openshift/openshift.go)
and Red Hat's default-permissions documentation establish this expected boundary. The exact
generated roles remain unverified until the instance exists. No existing cluster ArgoCD role,
namespace label, cluster-config environment variable or external grant is broadened here.
No `managed-by` label is proposed on `rfe`, and no runtime access to it is needed for this slice.

An administrator must later authorize creation of the four reviewed resources, including the
namespace. Their ability to create the ArgoCD/AppProject/Application and the operator's resulting
OAuth/route/RBAC resources has not been tested via create/dry-run/impersonation/authorization-review
requests. Existing read access is not proof of write authority. The access gate requires explicit
acceptance of operator-native control-namespace privileges, or a separately reviewed design to
restrict them; this plan does not silently override the least-privilege intent of Plan 0007.

## Gate disposition and next slice

| Gate | Current result | Exact remaining closure |
| --- | --- | --- |
| Environment identity | Verified | Recheck before any future operation |
| Operator watch | Static configuration supports namespace-scoped instance | Confirm actual reconciliation only after authorization; no operator config change proposed |
| Rendered scope/source | Verified locally | Four objects, pinned source, no descendant workloads; re-render if checkout or inputs change |
| Resource specification | Initializer directly renders all six budgets and placement, matching the prior schema-checked proposal | Re-render with current chart and overlay before any later authorized operation; no separate patch required |
| Capacity/placement | Provisional arithmetic fit on node a | Accept reserve/overcommit tradeoff; inspect startup/admission footprint and historical pressure; refresh baseline |
| Access | Proposed grants and inherent operator boundary documented | Accept native control-namespace privileges or approve a narrower design; verify administrator write authority at the authorized operational gate |
| Mutation | **Not authorized** | User authorization for the concrete reviewed slice is mandatory |

Planning disposition remains **route** for live execution. The preparation work is complete;
the next bounded action is to close the capacity and access decisions above. The supported
initializer values path is implemented. Do not deploy VM/HTTPD/Pipelines,
create credentials, or repair shared services as part of the control smoke.

## Reproduction and verification

From repository root, render with no cluster calls:

```bash
./setup/init.sh --render --values setup/values-galleon-control-only.yaml > /tmp/galleon-control-review.yaml
```

No post-render transformation is needed. The committed review output contains only an additional
warning header before the initializer's YAML. Its Namespace, ArgoCD, AppProject and Application
were inventoried, and recursive rendering
of the emitted manager produced zero descendants. Render was repeated with failing `oc` and
`kubectl` stubs; no API tool was invoked and output matched. Every proposed ArgoCD spec field,
type and required field was checked offline against the installed served `v1beta1` schema.
This is structural checking, not full JSON Schema, admission, scheduling or reconciliation proof.
Local Markdown links and whitespace checks passed. No server-side dry run, Secret query, login,
apply, patch, reconciliation trigger, pod exec or workload test occurred.

All **76 isolated initialization checks passed** (real Helm, stub kubectl, dummy kubeconfig).
The suite now covers direct Galleon resource/placement forwarding,
later-file resource overrides, false HA/ApplicationSet settings, tolerations, unchanged default
sizing and invalid settings rejected before any stub API call. Its simulated apply-path checks
use only a dummy kubeconfig and local kubectl stub; they never access a cluster.
