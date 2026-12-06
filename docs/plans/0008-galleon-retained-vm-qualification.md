# Plan 0008: Retained Image Builder VM Qualification Preparation

**Prepared for review; not ready or authorized for deployment.** The control-only smoke is now
passed with the user's explicit acceptance of the observed Tekton grants as Galleon platform
baseline. This next slice retains one RHEL 8 DataSource-backed Image Builder VM, but platform,
capacity, runtime-access and guest-side-effect gates remain open. No new cluster object was
created or changed during this preparation.

Latest continuation: the [December 6 boot-only handoff](0008-galleon-boot-only-handoff.md) pins
the published repair and renders the complete initializer/descendant inventory. Fresh cluster
assessment is blocked by rejected existing credentials; no platform/capacity/access pass or
workload apply is claimed. Read the handoff before using the review-only values below.

December 5 update: the [local repair receipt](0008-retained-vm-local-repairs.md) supersedes the
initial hook/RBAC/trust/source implementation gaps described below. Boot-only and configured
review profiles are now separate, with narrow runtime grants and explicit trust/export/source
controls. Platform, input, capacity and execution-approval gates remain open. The original
three-object/empty-RBAC inventory below is retained as the pre-repair reproduction.

## Authority and fresh evidence

On December 3, 2026 the user accepted the observed Tekton namespace edit, `pipelines-scc` use and
cluster-interceptor read grants, requested the smoke be recorded as passed, and authorized VM
**preparation without further workload deployment**. This acceptance closes the prior smoke stop;
it is not permission to activate Virtualization, provision storage/credentials, launch a VM,
run its hook, or expand the ArgoCD/runtime access boundary.

The [smoke receipt](0008-galleon-control-only-smoke-receipt.md) remains the execution evidence;
[ADR 0001](../adr/0001-modern-rfe-architecture.md) and
[Plan 0006](0006-rhel-target-runtime-boundary.md) retain the target/runtime boundary. RHEL 9 and
bootc remain separate roadmap proposals. No new vendor-support claim or RHEL target was selected.

Read-only checks on `2026-12-03T23:27:15Z` (17:27 CST) revalidated Galleon infrastructure
`galleon-9rtp4`, cluster ID `ceb9029d-a6fb-438a-9157-bccfa8f7c224`, API
`https://api.galleon.lab.rezzell.com:6443`, OpenShift `4.21.36`, using explicit kubeconfig/context.
The retained `rfe-automation` Application was still Synced/Healthy with zero child resources.
Repository branch/HEAD remain `custom` / `e4def9f36060500785a76d21d0691ef294fa5a65`; user changes
and the live control-only configuration were preserved.

| Gate | Current observed state | Required closure before execution |
| --- | --- | --- |
| Configured Virtualization | No HyperConverged, KubeVirt or CDI custom resource; operators alone are not an active runtime | Platform owner must approve/configure the existing platform and budget its pods; no operator reinstall |
| Served APIs | VM, DataSource and StorageProfile APIs absent; no served VM/DataVolume/DataSource CRD versions found | Re-read served versions after platform activation; current chart uses VM `kubevirt.io/v1alpha3`, inventory code uses VMI `kubevirt.io/v1`; prove compatibility or make a bounded local fix |
| Boot source | `rhel8` in `openshift-virtualization-os-images` cannot be inspected because its API is absent | Ready, usable RHEL8/x86_64 DataSource, source size, access and cross-namespace clone permissions verified |
| Workload isolation | `rfe` namespace absent; smoke AppProject permits only Applications in `rfe-gitops` | Approve a separate `rfe` namespace and scoped workload management; do not put the VM in the control namespace |
| Storage | RBD default, Immediate binding, expansion enabled; Ceph Ready/HEALTH_WARN with recent-crash and insecure-auth warnings | Platform-owner health disposition, pool/replication/reserve and clone/storage defaults verified; no new ODF installation |
| Runtime inputs | No runner image or RHSM/SSH Secret references have been qualified for this slice | Select an existing usable runner by immutable digest and externally owned credential references; no Secret-value reads or credential creation in preparation |

Ceph reports 21,685,676,224,512 raw available bytes of 24,004,787,208,192 total at this snapshot.
Raw bytes do not establish provisionable PVC space, clone compatibility or pool quota. The modern
DataVolume template requests 150Gi but delegates storage class/access mode/volume mode to CDI;
the chart's legacy volume-mode field is not an explicit modern storage override. StorageProfile
defaults and actual binding must be checked after the platform exists.

## Per-node capacity gate

| Node | Allocatable GiB | Requested GiB | Request space GiB | Actual GiB |
| --- | --- | --- | --- | --- |
| a | 59.669 | 48.980 | **10.688** | 40.806 |
| b | 59.668 | 55.947 | 3.721 | 47.602 |
| c | 59.672 | 55.044 | 4.628 | 41.765 |

The retained control plane remains included in these requests. The VM chart defaults are
**one VM, 2 vCPU, 6Gi guest-memory request, 150Gi root DataVolume**, runStrategy Always.
Guest vCPU count is not a guaranteed pod CPU request. No node advertises a proven virtualization
scheduling capability in the current assessment; eligibility and KVM resources must be rechecked.

Only node a has raw request space for the 6Gi guest. With a proposed 4Gi reserve, that leaves just
**0.688Gi before launcher overhead, CDI clone/import pods, the configuration hook and newly activated
platform pods**. Nodes b/c cannot host the guest request. The cluster's 19.037Gi aggregate request
space cannot qualify this placement. Do not inherit the control smoke's risk acceptance or startup
allowance as a VM capacity approval, lower the guest resources, or enable emulation to manufacture a pass.

Required budget: eligible-node allocatable minus existing effective requests must cover guest
memory + observed launcher overhead + concurrent CDI/hook resources + incremental platform pods
that can land there + an explicitly accepted reserve. Add CPU allocation, ephemeral/import scratch,
pressure/history and storage constraints. The hook currently declares no resource requests/limits;
a bounded execution profile must be supplied through supported values or a reviewed implementation
before it can be budgeted. Capacity upgrade or freed capacity may be necessary; no usable fit is
claimed until the complete per-node calculation passes.

## Offline render and concrete implementation gaps

The [review values](evidence/0008-galleon-retained-vm-review-values.yaml) are **only for the VM chart**,
not an initializer profile or a live overlay. They keep all five artifact workflows false, use BYO
Virtualization and retain the default VM size/DataSource. The runner is explicitly an unresolved
placeholder. Source-only temporary staging and real Helm produced:

| Kind | Namespace / name | Side effect if later executed |
| --- | --- | --- |
| VirtualMachine | `rfe/image-builder-000` | Automatically running guest, embedded root DataVolume and credential/token volumes |
| Service | `rfe/image-builder-000` | ClusterIP ports 22, 80 and 443 |
| Job | `rfe/image-builder-vm-ansible-job` | Automatic PostSync guest configuration, 1800s deadline, restartPolicy OnFailure |

No legacy downloader, shared operator, PipelineRun or other artifact workload rendered. This is
render evidence only; the VM cannot currently be admitted because its API is absent.
The [sanitized preparation summary](evidence/0008-galleon-retained-vm-preparation.json) retains
the prerequisite results, arithmetic and empty-RBAC counterexample without credentials.

To reproduce the VM render without chart downloads, repository dependency-cache changes or API
calls, stage the VM chart and its only dependency in a temporary directory:

```bash
rfe_vm_review_dir=$(mktemp -d /tmp/rfe-vm-charts.XXXXXX)
trap 'rm -rf "$rfe_vm_review_dir"' EXIT
cp -R charts/image-builder-vm "$rfe_vm_review_dir/vm"
rm -rf "$rfe_vm_review_dir/vm/charts"
mkdir -p "$rfe_vm_review_dir/vm/charts"
cp -R charts/common "$rfe_vm_review_dir/vm/charts/common"
helm template image-builder-vm "$rfe_vm_review_dir/vm" -n rfe \
  -f docs/plans/evidence/0008-galleon-retained-vm-review-values.yaml
```

This independent real-Helm render matched the initializer-helper's source-only staged render.
Rendering the RBAC chart with the same review values independently confirmed the zero-object
runtime-RBAC case below. No implementation suite rerun was needed: code was not changed here.

Four local readiness gaps must be resolved without enabling unrelated workflows:

1. **Runtime SA/RBAC lifecycle.** Rendering `charts/rbac` with the same all-workflows-off values
   emits zero objects because `rbac.owned` depends on an artifact workflow being enabled. The VM
   and hook still reference `rfe-automation`. Do not turn on compose/publish workflows just to
   obtain that account. Add a bounded VM-runtime ownership path or have the platform owner
   provide an explicitly reviewed external SA/grant set before execution.
2. **Hook and guest effects.** VM managed mode emits its hook even with workflows disabled.
   `ansible/playbooks/configure-image-builder.yaml` registers the guest with RHSM, configures
   repositories, installs/starts composer, Cockpit, firewall and guest HTTPD packages/services,
   and then exports RHSM entitlement/config/CA material into namespace Secrets for S2I. Disabling
   BuildConfig does not gate this export block. A boot-only first test needs a supported hook/volume
   boundary; a boot-and-configure test must explicitly accept or remove the unnecessary export.
   The current render must not be described as a harmless boot-only smoke.
3. **Guest trust/access boundary.** `ansible/roles/image-builder/tasks/main.yaml` reads
   `openshift-ingress-operator/router-ca`, Proxy/cluster, optional openshift-config trusted CA,
   IngressControllers and possibly ingress certificate Secrets. Modern RBAC excludes the old
   reference cross-namespace grants. Review scoped external access or a public-certificate input
   design; do not restore blanket Secret access or the reference-full-stack mode. RBAC cannot
   grant only a certificate field inside a Secret, so the trust-source decision is material.
4. **Immutable runtime source and budgets.** The hook uses `git clone -b`, so setting its branch
   value to a commit SHA is not a supported pinning strategy. Choose a verified immutable ref or
   implement compatible checkout-by-commit behavior; also bound hook resources and dynamic
   Ansible collection inputs. Pin all eventual chart and runner inputs coherently.

No chart, playbook, permission or live configuration was changed to hide these gaps. The
namespace `pipeline` account accepted as platform baseline is not a substitute for the distinct
VM/runtime `rfe-automation` identity. The VM's service-account disk and mounted RHSM/SSH material
also need explicit credential/token exposure and lifetime review before guest execution.

## Proposed bounded qualification sequence

These stages remain proposals; this preparation authorizes none of their mutations.

1. **Prerequisite and local repair review.** Platform owner prepares an approved HCO/KubeVirt/CDI
   configuration and ready RHEL8 source. Resolve the four local gaps above, served API/machine-type
   compatibility and a complete resource/storage budget. Preserve the passed control profile.
2. **Exact execution handoff.** Prepare a new coherent initializer/Application overlay targeting
   the existing owned ArgoCD and separate `rfe`, with only the VM component enabled and artifact
   workflows still off. Review the AppProject expansion and controller/runtime grants. The current
   Applications-only project and no-workload-grant smoke profile cannot manage a VM in `rfe`.
   Inspect automatic sync, hook restart behavior and finalizers; pin sources and review every
   direct/descendant resource. Do not reuse the chart-only review values as that handoff.
3. **Explicit operational approval.** Obtain approval for any platform activation separately
   from the VM/150Gi disk/import, namespace/access changes, runner hook, guest subscription/package
   operations and credential exposure/export decision. Set finite time/retry budgets, one VM and
   one configuration attempt. Retain the root disk and credentials by default; no automatic cleanup.
4. **Runtime qualification after approval.** Verify DataSource-backed clone and PVC binding,
   served VM API, Ready VMI on an eligible node, actual pod resources/overhead and guest disk size.
   For an approved configure stage, verify SSH and composer/socket readiness, expected RHSM/repos
   and bounded hook completion without exposing credentials. No compose, publication or PipelineRun.
   A persistence/restart check is a separately scoped follow-up, not implicit in initial creation.

Acceptance requires actual runtime receipts for each check; rendering or a passed control smoke
does not establish VM readiness. Stop on unexpected grants, wrong source/storage, pressure,
admission/image/auth failure, unbudgeted pods, timeout or credential-scope drift. Do not widen
permissions, restart/retry, provision extra VMs or delete the retained disk to get past a failure.

## Disposition

Planning result: **route**. Preparation and offline inventory are complete. Next bounded work is
the local VM-runtime lifecycle/hook/trust/source repair design plus a platform-owned prerequisite
and capacity decision, with the four gaps treated as explicit readiness conditions. Deployment
and qualification execution remain unauthorized. No new ticket or separate Plan 0009 is invented.
