# Plan 0008: Authorized Galleon Control-only Smoke Receipt

**Result: PASSED for the bounded control-only scope, with the observed Tekton grants accepted as Galleon platform baseline.** The approved initializer
completed, and six correctly budgeted ArgoCD pods became Ready on node a. Platform Tekton
automation added an initially unanticipated account and grants, including a cluster binding.
The user subsequently accepted these observed grants and directed that the smoke be recorded
as passed. Acceptance was recorded at `2026-12-03T23:26:16Z` (17:26 CST). No further
writes, retries, permission changes or cleanup were performed after discovery. Resources remain
running for inspection, as approved. This is not a full deployment qualification or artifact test.
The [sanitized execution summary](evidence/0008-galleon-control-only-smoke-result.json) retains
the preflight figures, four apply timestamps and final status without credentials or Secret values.

## Authorization and preflight

The user explicitly approved all three [C1/A1/O1 decisions](0008-galleon-control-only-approval-gates.md).
Approval was recorded at `2026-12-03T22:58:10Z` (December 3, 16:58 CST), including the bounded
capacity risk, isolated ArgoCD namespace privileges and four-resource initial smoke. Cleanup
disposition is retain on completion/failure; no deletion or shared-platform changes are authorized.

Repository remained `custom` at `e4def9f36060500785a76d21d0691ef294fa5a65`, with existing pending
changes preserved. No branch switch, commit or push occurred. The
[overlay](../../setup/values-galleon-control-only.yaml) and
[reviewed render](evidence/0008-galleon-control-only-review.yaml) had SHA-256 values
`efcd85339de838bd892079163b26e4179679bf8d7e743653d8108bfce144c3bc` and
`bbdaa122f9c8a7658634922850c5c54dba66b28eccd2ce69c0c6378570ab0467` respectively.
A fresh initializer render matched the reviewed four objects exactly.

Preflight at `22:58:39Z` passed:

- Identity: Galleon infrastructure `galleon-9rtp4`, cluster ID
  `ceb9029d-a6fb-438a-9157-bccfa8f7c224`, API `https://api.galleon.lab.rezzell.com:6443`, version `4.21.36`.
- Explicit kubeconfig `/Users/russell/.kube/config`, context `galleon/kubeadmin`; no global context change.
- Node a: 59.669Gi allocatable, 45.855Gi requested, **13.813Gi request space**, 30.108 CPU request space.
  Sampled memory was 43.009Gi, leaving **3.160Gi** beyond the approved 9.5Gi illustrative limit
  allowance and 4Gi reserve. Ready, schedulable, untainted, no pressure conditions.
- Namespace/name collisions absent, caller administrator RBAC verified, operator digest/watch settings
  unchanged, no new VPA/quota/protected-account or pod-admission configuration change detected.
- No selected pressure/OOM/eviction/scheduling warning was present in the retained event window.
  Historical monitoring and exact installed-build source gaps remained explicitly accepted under C1.

## Execution and direct writes

The existing initializer ran once with the approved overlay and `--timeout 300s`. A temporary
kubectl wrapper fixed kubeconfig/context on every call and rejected any apply body not contained
in the exact reviewed manifest. The wrapper allowed only the initializer's apply/get/wait/rollout
surface. It did not replace credentials or change the global context.

| UTC time, December 3 | Direct operation |
| --- | --- |
| 22:59:46 | Readiness check for existing ArgoCD CRD; create Namespace `rfe-gitops` |
| 22:59:47 | Create ArgoCD `rfe-gitops/rfe-argocd` |
| 22:59:48–23:00:08 | Discover/wait for the configured controller rollout |
| 23:00:08 | Create AppProject `rfe-gitops/rfe` and Application `rfe-gitops/rfe-automation` |

Initializer exit code was zero. These four applies were the only direct mutations performed by
this run. Existing operators continued their own reconciliation and namespace bootstrap behavior.
No operator install, shared-service configuration, workload `rfe` namespace, VM, HTTPD, PVC,
PipelineRun, artifact workflow, pod exec, Secret-value read or external credential provisioning occurred.

## Observed runtime checks

At `23:00:33Z`, ArgoCD was Available with Reconciled=True and all component statuses Running.
The following six single-replica pods were Ready on `cse217-00-a.lab.rezzell.com`:

| Component | CPU / memory request | CPU / memory limit |
| --- | --- | --- |
| Application controller | 500m / 2Gi | 2 / 4Gi |
| ApplicationSet controller | 250m / 512Mi | 2 / 1Gi |
| Repo server | 250m / 256Mi | 1 / 1Gi |
| Server | 125m / 128Mi | 500m / 256Mi |
| Redis | 250m / 128Mi | 500m / 256Mi |
| Dex | 250m / 128Mi | 500m / 256Mi |

All budgets matched the initializer input exactly. Repo and Dex `copyutil` init resources matched
their main-container budgets; no RuntimeClass overhead or sidecar appeared. No pod restart, Job,
PVC or namespace warning event was observed in this snapshot. Image digests and placement were
checked against the approved existing-operator expectations.

Post-create node-a accounting was 48.980Gi requested and **10.688Gi request space**, a measured
increase of the expected 3.125Gi request footprint. Limits rose from 58.789Gi to 65.539Gi, as
anticipated by the accepted overcommit risk. Sampled use was 42.182Gi; pressure conditions
remained false. This is a short smoke observation, not peak or reliability qualification.

The `rfe` AppProject exactly matched the reviewed repository, destination and resource restrictions.
No instance-specific ArgoCD ClusterRole or cross-namespace binding to an RFE ServiceAccount was
found. Operator-created own-namespace admin-derived roles were present, as accepted under A1.
The operator also created its normal default AppProject and monitoring-read resources; the
application uses the restricted `rfe` project.

## Access stop: independent Tekton namespace bootstrap

The first access inventory found objects that the RFE render neither emitted nor requested:

| Observed object | Effective additional access | Ownership evidence |
| --- | --- | --- |
| ServiceAccount `rfe-gitops/pipeline` | New platform Pipeline identity | OwnerReference `TektonConfig/config` |
| RoleBinding `rfe-gitops/openshift-pipelines-edit` | ClusterRole `edit`, scoped to the control namespace, for `pipeline` | OwnerReference `TektonInstallerSet/rhosp-rbac-zm6gm` |
| RoleBinding `rfe-gitops/pipelines-scc-rolebinding` | `use` of SCC `pipelines-scc`, for `pipeline` | Same TektonInstallerSet |
| Existing ClusterRoleBinding `openshift-pipelines-clusterinterceptors` gained the `rfe-gitops/pipeline` subject | Cluster-wide `get/list/watch` on `triggers.tekton.dev/clusterinterceptors` | Same TektonInstallerSet; referenced ClusterRole has only these interceptor read verbs |

The SCC disallows privileged containers, host directories/network/PID/IPC/ports and privilege
escalation. It nevertheless permits RunAsAny UID/supplemental groups and capability SETFCAP,
so it must not be described as equivalent to the expected restricted ArgoCD pod policy.
No PipelineRun was created, and the six ArgoCD pods do not use this Pipeline ServiceAccount.

This is a shared-platform namespace-reconciliation side effect, not an RFE chart installing
Pipelines or an ArgoCD controller escaping its namespace. It is still an **unexpected grant**
under O1's approved stop rules. Broad namespace watch and absence of a prior RFE namespace meant
the exact automatic bootstrap was not visible in preflight. The documented admission/VPA checks
do not cover all namespace controllers.

Further writes were stopped when this was discovered. The existing binding was not edited,
the auto-created account was not deleted, and shared Tekton configuration was not changed.
Deleting these objects without addressing their platform owner would not be an approved remedy.

## Application status and remaining runtime gap

The initial commentary prematurely described the Application as Synced/Healthy; this was corrected
after inspecting its sync field. At `23:03:28Z`, `rfe-automation` was **Healthy / sync Unknown**,
at the pinned revision, with zero managed child resources. A ComparisonError recorded at
`23:00:09Z` reported a connection refusal to the repo-server service on port 8081 during startup.
No sync operation had completed. The later repo-server EndpointSlice was Ready/Serving, and its
pod was Ready. This suggests an initial startup timing issue but does not prove recovery or
exclude a persistent connection problem.

At `23:05:16Z` (17:05 CST), a final GET-only observation recorded natural recovery to
**Synced/Healthy**, the expected pinned revision and zero child resources, with no remaining
Application condition. No refresh annotation, resync, pod restart, retry or configuration fix
was issued. The initial ComparisonError was transient in this observed run. Healthy alone was
not used as synchronization acceptance; the final sync field provides that evidence.

## Accepted disposition and next slice

**Passed; retain resources.** The user explicitly accepted the observed Pipeline account's
namespace edit rights, use of `pipelines-scc` and cluster-interceptor read access as Galleon's
platform baseline. This closes the historical access stop without changing any grant. It is not
blanket acceptance of different future grants, nor authorization for VM or artifact execution.

The control-plane readiness/resource and empty-Application checks passed. Existing operators and
all created control resources remain in place, with no cleanup performed. The
[retained-VM qualification preparation](0008-galleon-retained-vm-qualification.md) is the next
bounded planning slice; the user expressly prohibited further workload deployment during it.
