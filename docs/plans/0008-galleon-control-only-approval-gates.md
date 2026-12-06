# Plan 0008: Control-only Capacity and Access Decision Record

**Control-only smoke PASSED after explicit acceptance of the observed Tekton platform baseline.**
The [runtime receipt](0008-galleon-control-only-smoke-receipt.md) preserves preflight/execution
and the historical access stop. The user accepted the observed grants on December 3 and requested
retained-VM preparation without additional workload deployment. Resources are retained; no grant
change, cleanup or VM execution is authorized by that acceptance.
The preparation evidence below closes the
static caller-RBAC, current placement, normal init-container and known admission-selection
questions. Capacity is suitable for consideration as a bounded initial smoke, subject to the
explicit decisions below. Historical monitoring and exact installed-build source provenance
remain unavailable. These gaps are not silently treated as successful checks.

This receipt supersedes the older capacity/access next-action statements in the
[control-only gate assessment](0008-galleon-control-only-gates.md). The user explicitly stated
“I approve all 3,” accepting C1/A1/O1 and authorizing the bounded control-only smoke after its
preflight gates pass. Approval was recorded at `2026-12-03T22:58:10Z` (16:58 CST).
The recommended cleanup disposition is retained: leave created resources for inspection, with
no automatic deletion, permission widening or retry. This is not authorization for later workloads.

## Current evidence — December 3, 2026

Reads began at `2026-12-03T22:25:12Z` (16:25 CST); node-a filesystem/memory and operator settings
were checked at `22:28:47Z`. Explicit access remained `/Users/russell/.kube/config`, context
`galleon/kubeadmin`, with a bounded request timeout on every call. Identity was revalidated:

- API `https://api.galleon.lab.rezzell.com:6443`, infrastructure `galleon-9rtp4`.
- Cluster ID `ceb9029d-a6fb-438a-9157-bccfa8f7c224`, version `4.21.36`.
- Operator digest remains `sha256:410eb30a39ca34f42dd892e3876031a7689e6035ea2a8060212656fd7b926fd3`.
  OperatorGroup still watches all namespaces; `ARGOCD_CLUSTER_CONFIG_NAMESPACES` remains only
  `openshift-gitops`. No operator change is proposed.
- Neither `rfe-gitops` nor `rfe` exists. There is no existing target namespace or instance to
  adopt, overwrite or clean up.

Repository branch/HEAD remain `custom` / `e4def9f36060500785a76d21d0691ef294fa5a65`.
Pending code, configuration and documentation changes were preserved. A fresh local initializer
render equals the [reviewed four-object manifest](evidence/0008-galleon-control-only-review.yaml).
No implementation changed in this investigation, so the previously passed 76 isolated checks
were not repeated. The new verification was identity/evidence reads, render equality, links and whitespace.

## Capacity gate

Memory is GiB; CPU is cores. The resource calculation is the one recorded in the
[read-only assessment procedure](0008-galleon-read-only-assessment.md).

| Node | Allocatable CPU / GiB | Requests CPU / GiB | Limits GiB | Actual CPU / GiB | Request space GiB |
| --- | --- | --- | --- | --- | --- |
| a | 47.500 / 59.669 | 17.392 / 45.855 | 58.789 | 4.918 / 42.650 | **13.813** |
| b | 47.500 / 59.668 | 19.837 / 55.947 | 57.879 | 2.992 / 47.094 | 3.721 |
| c | 47.500 / 59.672 | 23.769 / 55.044 | 72.779 | 6.785 / 41.562 | 4.628 |

Node a has less request space than the earlier 14.938 GiB snapshot because workload placement
changed. All nodes remain Ready, schedulable and untainted, with Memory/Disk/PIDPressure=False.
Node-a pressure conditions last transitioned on December 1 at `01:13:20Z`; this is condition
history, not a peak-memory or OOM history. The retained warning-event window contains no
Evicted/OOMKilling/SystemOOM/FailedScheduling or selected pressure warnings. Event retention
prevents treating that empty result as proof of long-term absence.

At `22:28:39Z`, node-a kubelet stats reported approximately 20.425 GiB memory available and
182.851 GiB filesystem available, with memory PSI averages zero. These are different measurements
from scheduler allocatable/request space and the earlier metrics sample; do not add them together.
No disk claim, artifact compose or large workspace is part of this smoke. New image availability
and image-pull scratch usage remain runtime checks.

### Startup and rollout accounting

The overlay's six single-replica components request **1.625 CPU / 3.125 GiB** and have limits
of **6.5 CPU / 6.75 GiB**, all selected onto node a.

Observed matching core ArgoCD pods under the same operator:

| Component | Ordinary init container | Effective scheduling consequence |
| --- | --- | --- |
| Repo server | `copyutil`, requests 250m/256Mi, limits 1 CPU/1Gi | Equal to main container; max(init, app) does not increase its budget |
| Dex | `copyutil`, requests 250m/128Mi, limits 500m/256Mi | Equal to main container; no additional peak |
| Controller, ApplicationSet, server, Redis | None observed | No additional observed init budget |

No core pod has RuntimeClass overhead, a sidecar, or a retained OOM termination; each has zero
container restarts. The existing namespace's two unrelated platform Jobs are not part of the
six-component footprint and must not be copied into this smoke.

The examined [Redis initialization source](https://github.com/argoproj-labs/argocd-operator/blob/fbe713f7edcd/controllers/argocd/secret.go)
creates the initial password Secret in reconciliation; no separate Redis initialization Job is
established by this source/live evidence. This corrects the earlier generic startup-job concern.
Live existing pods are supporting evidence, not proof of new-instance admission results.

The five observed Deployments use RollingUpdate with maxSurge=25% and maxUnavailable=25%.
At one replica that permits one surge pod per Deployment. The controller StatefulSet uses
RollingUpdate and normally replaces its single pod sequentially. An illustrative simultaneous
five-Deployment surge is **2.75 CPU / 4.25 GiB requested**, with **11 CPU / 9.5 GiB limits**.
Terminating pods can prolong overlap; this is not an enforced ceiling or an HA test budget.
The proposed initial smoke deliberately performs no planned rollout, tuning or reinstallation.

Keep the earlier conservative **3.25 CPU / 6.25 GiB request allowance** for unexpected startup
overlap, plus a **4 GiB unused request reserve**. On the current sample:

- Request-space gate: 13.813 − 6.25 − 4 = **3.563 GiB** margin.
- Supporting actual-use gate: 59.669 − 42.650 − 9.5 − 4 = **3.519 GiB** margin using the
  illustrative rollout limits above. It is not a promise that existing use will remain fixed.
- Existing limits plus even steady candidate limits exceed node allocatable. Limit overcommit
  and unrequested workload growth remain real risks despite those arithmetic margins.

### Admission and evidence gaps

No ClusterResourceQuota exists. No VPA currently targets the existing core instance or absent
RFE namespaces. VPA admission matches pod creation broadly, so new-pod resources must still be
checked after admission. The other observed pod mutators require DevWorkspace or Tekton labels
that the candidate does not request. The protected-ServiceAccount admission policies consult
`openshift-logging/clo-protected-serviceaccounts`; a keys-only check found no `sa_rfe-gitops_`
entries. No unrelated ConfigMap values or Secret values were retained.

An existing-monitoring GET probe through
`/api/v1/namespaces/openshift-monitoring/services/https:thanos-querier:9091/proxy/api/v1/query`
returned a backend authentication error. No token was extracted, login attempted or credential
replaced. Historical peak usage, time-series OOM/eviction counts and historical headroom are
therefore still unknown. This is an evidence gap, not a capacity failure or an RFE defect.

Reading the installed operator image metadata using existing registry authentication returned
`unauthorized` from `registry.redhat.io`. No login or pull-Secret retrieval followed. Public
release-source inspection cannot be asserted to match that installed build exactly; current
operator digest and live operand evidence bound the proposal, with generated objects checked later.

## Access gate

GET `/apis/user.openshift.io/v1/users/~` identifies the existing caller as `kube:admin`, including
group `system:cluster-admins`. GET-based RBAC inspection found binding `cluster-admins` maps that
group to ClusterRole `cluster-admin`, whose rules allow all resource and non-resource verbs.
**Caller Kubernetes RBAC authority is statically established.** This does not constitute user
authorization to act and does not prove admission or reconciliation success. No impersonation,
SelfSubjectAccessReview, create request or server-side dry run was used.

The expected runtime controller is
`system:serviceaccount:rfe-gitops:rfe-argocd-argocd-application-controller`.
The installed Kubernetes `admin` role includes namespace Secret access, pod exec/attach,
ServiceAccount impersonation and Roles/RoleBindings management. The examined downstream
operator hook adds that role's rules to the generated controller Role in managed namespaces.
For this smoke that means the isolated **control namespace**, not `rfe` or other workload namespaces.
The AppProject's Applications-only allowlist and Argo user `role:readonly` do not remove those
Kubernetes rights. They must not be used as a claim of an Applications-only runtime identity.

Public [cluster-role reconciliation source](https://github.com/argoproj-labs/argocd-operator/blob/fbe713f7edcd/controllers/argocd/role.go)
does not create a new default instance ClusterRole when its namespace is outside the configured
cluster-instance list. No dedicated RFE ClusterRole is currently present. Exact generated
bindings must be verified after creation, including inherited authenticated-user access.

The operator will create internal ServiceAccounts, Roles/RoleBindings, ConfigMaps, Services,
pods/workload controllers, route and internal TLS/session/admin/Redis Secrets. These indirect
effects belong in any later approval even though the initializer renders only four objects.
The examined [OpenShift OAuth/Dex source](https://github.com/argoproj-labs/argocd-operator/blob/fbe713f7edcd/controllers/argocd/dex.go)
uses the Dex ServiceAccount and its OAuth redirect annotation. No standalone OAuthClient
creation is established by that path; unexpected cluster-scoped registration or grants are a stop condition.
No external publisher, RHSM, Nexus or SSH credentials are needed for this empty smoke.

## Decisions required before apply

All three recommended options below are **explicitly approved by the user**. The alternatives
remain unselected. The final preflight thresholds and stop conditions still apply.

| ID | Decision and recommendation | Alternative / impact |
| --- | --- | --- |
| C1 | Accept one initial, single-node control smoke with the 6.25Gi request allowance, 4Gi reserve, existing overcommit and explicit missing-history/build-provenance gaps. Use the recheck thresholds below. | Require monitoring history/exact-build provenance first or defer until upgrade; do not proceed while that requirement remains unsatisfied. |
| A1 | Accept operator-native admin-derived rights inside the new isolated `rfe-gitops` namespace and operator-generated internal resources. Preserve no RFE workload access, no cluster-instance elevation and the Applications-only AppProject. | Require strict Kubernetes Applications-only control rights; design/review an operator-compatible restricted-role or BYO approach first. Do not silently choose BYO or edit shared operator roles. |
| O1 | Separately authorize the four reviewed initializer resources and their expected operator children for a bounded smoke, using the current overlay/render and verified Galleon identity. | Keep read-only. Current authority remains this option until explicit authorization. C1/A1 acceptance alone is not permission to apply. |

Any O1 authorization should identify cleanup disposition. Recommended default: retain the new
control namespace and owned resources on completion or failure for inspection; perform no automatic
deletion, uninstall, permission widening or retry loop. Removing the namespace, ArgoCD or its
generated Secrets needs a separate explicitly scoped cleanup authorization. Nothing shared is owned
by RFE or eligible for cleanup.

## Recheck and stop rules for a later authorized run

Before the first write, revalidate identity, operator digest/watch settings, overlay/render equality,
target-name absence and node-a readiness/taints/pressure. Request space must remain at least
**6.25 + 4 = 10.25 GiB** and **3.25 CPU**; sampled node-a working-set use plus **9.5 + 4 GiB**
must not exceed allocatable memory. Missing current metrics, a new VPA/quota/protected-account
rule or reduced placement eligibility requires reassessment, not an automatic override.

The reviewed initializer creates namespace and ArgoCD, waits for the configured controller, then
creates the AppProject and empty Application. Its `300s` default timeout gates controller readiness;
it does **not** certify the other five components, RBAC or application health. After authorized
creation, inspect those explicitly with GET-only checks within a proposed ten-minute smoke window:

1. Six expected single-replica core components Ready on node a, expected images, resource budgets,
   init resources and placement; no additional/unbudgeted pod, job, PVC, runtime overhead or sidecar.
2. No generated cross-namespace binding, cluster-instance elevation or unexpected ClusterRoleBinding;
   expected own-namespace roles and Dex OAuth annotations. Inspect references/rules without reading
   credentials or Secret values. Treat the known admin-derived rights as accepted only if A1 was approved.
3. AppProject restrictions intact, one empty `rfe-automation` Application Synced/Healthy, and zero
   descendant workloads. No VM, HTTPD, PipelineRun, storage or artifact operation.
4. No new pressure/OOM/eviction/unschedulable event. Stop further writes on any footprint or access
   mismatch, request allowance exceedance, reserve loss, unexpected resource, timeout or image/auth failure.

Stopping means no tuning, retry, deletion or extra workload without new scope/authorization;
the operator may continue reconciling the already-created CR. Report retained state and request
the required recovery decision. A later authorized smoke cannot turn this read-only receipt into
proof that a deployment already passed.

C1/A1/O1 decisions were approved and the authorized smoke was attempted. The
[runtime receipt](0008-galleon-control-only-smoke-receipt.md) supersedes execution-pending wording:
the historical access stop was closed by explicit user acceptance of the observed Tekton grants.
Further workload changes require their own decision and scope.
