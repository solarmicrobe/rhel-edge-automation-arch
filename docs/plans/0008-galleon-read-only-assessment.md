# Plan 0008: Rerunnable Galleon Read-only Assessment

Use with [Plan 0008](0008-galleon-modern-deployment-operational-qualification.md). These commands
read the cluster; they do not authorize activation, credential replacement or workload execution.
Run from a trusted terminal with existing `oc` authentication. Do not print kubeconfig contents,
Secret objects, pod environment variables or unrelated application data. Keep only the sanitized
capacity/identity/service conclusions in durable evidence.

## Identity gate

```bash
galleon_read() {
  oc --kubeconfig /Users/russell/.kube/config \
    --context galleon/kubeadmin --request-timeout=20s "$@"
}
date -u '+%Y-%m-%dT%H:%M:%SZ'
galleon_read config view --minify -o jsonpath='{.clusters[0].cluster.server}{"\n"}'
galleon_read get infrastructure cluster \
  -o jsonpath='{.status.infrastructureName}{"\t"}{.status.apiServerURL}{"\t"}{.status.platformStatus.type}{"\n"}'
galleon_read get clusterversion version \
  -o jsonpath='{.spec.clusterID}{"\t"}{.status.desired.version}{"\n"}'
```

Compare all three identity results with Plan 0008 before further queries. Stop on mismatch,
untrusted TLS, DNS/authentication failure or unavailable tools. Do not change current context,
automatically log in, replace credentials, substitute an IP or bypass certificate validation.
The initial sandbox DNS failure in this assessment was resolved by approved outside-sandbox
execution of the same query, not by modifying cluster access.

## Bounded cluster and capacity reads

```bash
galleon_read get clusterversion version \
  -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{" "}{.reason}{"\n"}{end}'
galleon_read get clusteroperators
galleon_read get nodes -o custom-columns='NAME:.metadata.name,ROLES:.metadata.labels,UNSCHEDULABLE:.spec.unschedulable,TAINTS:.spec.taints,ALLOCATABLE:.status.allocatable,CONDITIONS:.status.conditions'
galleon_read get scheduler cluster -o jsonpath='{.spec}{"\n"}'
galleon_read get --raw /apis/metrics.k8s.io/v1beta1/nodes
galleon_read get pods -A -o jsonpath='{range .items[*]}{.metadata.namespace}{"/"}{.metadata.name}{"\t"}{.spec.nodeName}{"\t"}{.status.phase}{"\t"}{.spec.containers[*].resources}{"\t"}{range .spec.initContainers[*]}{.restartPolicy}{":"}{.resources}{";"}{end}{"\t"}{.spec.overhead}{"\t"}{.spec.resources}{"\n"}{end}'
galleon_read get pods -A --field-selector=status.phase=Pending \
  -o custom-columns='NAMESPACE:.metadata.namespace,NAME:.metadata.name,NODE:.spec.nodeName,CONDITIONS:.status.conditions,WAITING:.status.containerStatuses[*].state.waiting.reason'
galleon_read get events -A --field-selector=reason=FailedScheduling \
  -o custom-columns='LAST:.lastTimestamp,COUNT:.count,NAMESPACE:.metadata.namespace,REASON:.reason,MESSAGE:.message'
galleon_read get namespace rfe rfe-gitops \
  -o custom-columns='NAME:.metadata.name,NODESELECTOR:.metadata.annotations.openshift\.io/node-selector'
galleon_read get resourcequota,limitrange -n rfe
```

Use only resource and scheduling fields for accounting. Do not save full pod specs. For each
assigned pod except Succeeded/Failed, calculate CPU and memory separately for requests and limits:

1. Sum ordinary containers. Walk init containers in order, accumulating restartable init
   (`restartPolicy: Always`) resources; each ordinary init peak includes preceding restartable init resources.
2. Effective pod resource = max(ordinary-container sum + all restartable-init resources,
   largest init peak) + pod overhead. Sum by assigned node. Missing fields are zero *declared*
   resources, and must be called out. If pod-level resource budgets or resize allocations are
   introduced, account for their scheduler semantics before reusing this calculation.
3. Show allocatable, effective requests, effective limits, metrics usage, and allocatable minus
   requests separately. Include unassigned Pending demand separately; compare eligible-node fit,
   not just totals. Normalize CPU m/n units and binary memory Ki/Mi/Gi correctly.
4. Record timestamps/windows and missing metrics. Require a peak-history and reserve decision
   before calling any difference reliable operational headroom.

Events have finite retention. Empty FailedScheduling results and Ready nodes are not historical
capacity guarantees. Stop the assessment rather than repeatedly querying an inaccessible API.

## Storage and platform prerequisites

```bash
galleon_read get storageclasses \
  -o custom-columns='NAME:.metadata.name,PROVISIONER:.provisioner,BINDING:.volumeBindingMode,EXPANSION:.allowVolumeExpansion,ANNOTATIONS:.metadata.annotations,TOPOLOGY:.allowedTopologies'
galleon_read get csidrivers
galleon_read get csistoragecapacities -A
galleon_read get pvc -A -o custom-columns='NAMESPACE:.metadata.namespace,NAME:.metadata.name,PHASE:.status.phase,SC:.spec.storageClassName,REQUEST:.spec.resources.requests.storage,CAPACITY:.status.capacity.storage,MODES:.spec.accessModes,VOLUME:.spec.volumeMode'
galleon_read get pv -o custom-columns='NAME:.metadata.name,PHASE:.status.phase,SC:.spec.storageClassName,CAPACITY:.spec.capacity.storage,AFFINITY:.spec.nodeAffinity'
galleon_read get cephclusters.ceph.rook.io -n openshift-storage \
  -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.phase}{"\t"}{.status.ceph.health}{"\t"}{.status.ceph.capacity}{"\t"}{.status.ceph.details}{"\n"}{end}'
galleon_read get noobaas.noobaa.io -n openshift-storage \
  -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.phase}{"\n"}{end}'
galleon_read get clusterserviceversions -A \
  -o custom-columns='NAMESPACE:.metadata.namespace,NAME:.metadata.name,PHASE:.status.phase'
galleon_read get hyperconvergeds.hco.kubevirt.io -A
galleon_read get deployments,daemonsets,statefulsets -n openshift-cnv
galleon_read get crds -o name | rg 'kubevirt|cdi|hyperconverged'
galleon_read get virtualmachines.kubevirt.io -A
galleon_read get virtualmachineinstances.kubevirt.io -A
galleon_read get datasources.cdi.kubevirt.io -n openshift-virtualization-os-images
galleon_read get storageprofiles.cdi.kubevirt.io
galleon_read get tektonconfigs.operator.tekton.dev \
  -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.conditions}{"\n"}{end}'
galleon_read get clustertasks.tekton.dev -o name
```

Missing resource types are prerequisite evidence; do not install them. If virtualization later
exists, inspect only VM CPU/memory, node placement, DataVolume source/storage and readiness
fields; avoid cloud-init and Secret material. Check served VM versions against the chart.
Use existing approved monitoring for PVC used/free bytes and historical peaks if available;
this assessment did not establish those metrics. Do not use pod exec or a new metrics workload.

## Shared ownership and access evidence

```bash
galleon_read get argocds.argoproj.io -A \
  -o custom-columns='NAMESPACE:.metadata.namespace,NAME:.metadata.name,PHASE:.status.phase,CONTROLLER:.spec.controller.resources,REPO:.spec.repo.resources'
galleon_read get statefulset openshift-gitops-application-controller -n openshift-gitops \
  -o jsonpath='{.spec.template.spec.serviceAccountName}{"\n"}'
galleon_read get appprojects.argoproj.io -n openshift-gitops -o name
galleon_read get applications.argoproj.io -n openshift-gitops \
  -o custom-columns='NAME:.metadata.name,REPO:.spec.source.repoURL,PATH:.spec.source.path,REVISION:.spec.source.targetRevision,SYNC:.status.sync.status,HEALTH:.status.health.status' \
  | rg 'NAME|cnv|storage|pipelines|quay|nexus|rfe'
galleon_read get quayregistries.quay.redhat.com -n quay \
  -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.conditions}{"\n"}{end}'
galleon_read get services,routes -A \
  -o custom-columns='KIND:.kind,NAMESPACE:.metadata.namespace,NAME:.metadata.name,PORTS:.spec.ports,HOST:.spec.host,TARGET:.spec.to.name' \
  | rg 'KIND|rfe|nexus|quay|noobaa|image-registry|httpd'
date -u '+%Y-%m-%dT%H:%M:%SZ'
```

Inspect only the GitOps operator's watch-related environment names when establishing watch
coverage; do not dump all environment variables. These queries establish inventory and ownership,
not authenticated endpoint tests or runtime controller authorization. Review named role rules
and bindings separately when stage-1 identities and namespaces are selected. No `auth can-i`
review requests, impersonation or permission changes were used in the initial baseline.

## Local control-only candidate

The following temporary overlay was accepted by the existing initializer in render mode. It is
an assessment candidate, not a Galleon apply profile. It deliberately leaves the modern managed
GitOps default intact. Keep it outside the repository's operational values until the selected
mode, immutable source strategy, project/namespace grants and operator footprint are resolved.

```yaml
workflows:
  composeImage: {enabled: false}
  stageImage: {enabled: false}
  publishOstree: {enabled: false}
  publishIso: {enabled: false}
  serveKickstarts: {enabled: false}
components:
  virtualization: {mode: disabled}
  odf: {mode: disabled}
  pipelines: {mode: disabled}
  registry: {mode: disabled}
  nexus: {mode: disabled}
  imageBuilderVM: {mode: disabled}
  httpd: {mode: disabled}
```

Save this as a temporary file, then from the repository root run only:

```bash
./setup/init.sh --render --values /tmp/rfe-control-only.yaml > /tmp/rfe-control-only-render.yaml
```

Inspect all phases and descendant values. Verify that VM/HTTPD/operator installs and workflow
execution are absent. Do not remove `--render`. Before any later apply, pin chart/runtime sources
with a strategy each actual clone entry point supports, and review automatic prune/self-heal.
This render was checked on the Plan 0008 baseline; no live smoke is implied.

## December 3 capacity/access gate follow-up

The [decision record](0008-galleon-control-only-approval-gates.md) contains the newer evidence,
approval choices and pre-apply thresholds. After the identity gate above, these additional GETs
reproduce the relevant read-only checks without authorization-review requests:

```bash
galleon_read get --raw '/apis/user.openshift.io/v1/users/~' \
  | python3 -c 'import json,sys; x=json.load(sys.stdin); print({"name":x["metadata"]["name"],"groups":x.get("groups")})'
galleon_read get clusterrolebinding cluster-admins \
  -o jsonpath='{.roleRef}{"\t"}{.subjects}{"\n"}'
galleon_read get clusterrole cluster-admin -o jsonpath='{.rules}{"\n"}'
galleon_read get clusterrole admin -o jsonpath='{.rules}{"\n"}'
galleon_read get pods -n openshift-gitops \
  -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.nodeName}{"\t"}{.spec.containers[*].resources}{"\t"}{.spec.initContainers[*].resources}{"\t"}{.spec.overhead}{"\t"}{.status.containerStatuses[*].restartCount}{"\t"}{.status.containerStatuses[*].lastState.terminated.reason}{"\n"}{end}'
galleon_read get deployments,statefulsets -n openshift-gitops \
  -o custom-columns='NAME:.metadata.name,REPLICAS:.spec.replicas,STRATEGY:.spec.strategy,UPDATE:.spec.updateStrategy'
galleon_read get verticalpodautoscalers.autoscaling.k8s.io -n rfe-gitops
galleon_read get clusterresourcequotas
galleon_read get --raw '/api/v1/nodes/cse217-00-a.lab.rezzell.com/proxy/stats/summary' \
  | python3 -c 'import json,sys; n=json.load(sys.stdin)["node"]; print({k:n.get(k) for k in ["nodeName","memory","fs","runtime"]})'
galleon_read get --raw '/api/v1/namespaces/openshift-monitoring/services/https:thanos-querier:9091/proxy/api/v1/query?query=count%28node_memory_MemAvailable_bytes%29'
```

Do not treat a missing new-namespace VPA or empty output as a guarantee of future admission.
Inspect pod-mutator object/namespace selectors and relevant ValidatingAdmissionPolicy bindings;
check only whether their parameters mention future RFE accounts, without dumping unrelated
ConfigMap values. The recorded caller/group binding must be re-evaluated if the identity changes.
Kubelet node stats and Prometheus metrics have different semantics; neither replaces requested
capacity accounting. The monitoring probe returned an authentication error in this follow-up:
stop that path and record the gap, without extracting a token, querying a Secret or logging in.
