# RHEL for Edge Automation Architecture

## Introduction

RHEL for Edge (RFE) introduces a new model for building and deploying RHEL. This repository contains necessary documentation and automation to support a GitOps approach to building and delivering RFE content at scale.

## Areas of Focus

Our design will focus on the following topics:

* Deployment of Image Builder(s)
* Management of Blueprint Definitions
* Building RFE Images
* Managing/Hosting RFE Artifacts
  * Kickstarts
  * RFE OSTree Content
* CI/CD Tooling/Process
* End to End Installation/Update of RFE Deployments
* Managing RFE Deployments at Scale
  * Aggregating Logging/Metrics Collection
  * Deploying Containerized Workloads

## Architecture

The overall architecture is still being defined. We have split out "Above Site" components (things like RFE build orchestration and CI/CD tooling) and "Below Site" (the actual RFE deployments). All Above Site components will be hosted on OpenShift.

The modernization direction for this fork is documented in [ADR 0001: Modern RFE Architecture Direction](docs/adr/0001-modern-rfe-architecture.md), with current implementation assumptions tracked in the [current-state inventory](docs/current-state-inventory.md). Modernization slices and goal prompts are tracked under [docs/plans](docs/plans/), including [Plan 0007: Deployment Modes, Component Lifecycle, and Permissions](docs/plans/0007-deployment-modes-component-lifecycle-permissions.md).

![Overall Architecture](/images/overall-architecture.png)

## Above Site Components

OpenShift is used to host all of the above site components. These components include:

* Helm/Argo CD for GitOps based deployment and configuration
* OpenShift Virtualization for RHEL Image Builder
  * Ability to deploy multiple Image Builder VMs to support parallel pipelines (composes)
* OpenShift Pipelines driving Ansible playbooks
* Nexus for artifact storage
* OpenShift Data Foundation (NooBaa only) for general object storage
* Red Hat Quay to host RFE OSTree content

## Deploying Above Site Components

[Helm](https://helm.sh) and [Argo CD](https://argoproj.github.io/argo-cd/) are used to deploy and manage project components. Helm is used to dynamically generate an app of apps pattern in Argo CD, which in turn will pull in all the necessary Helm charts to deploy the specific components needed in the target environment.

Before beginning, make sure you have the latest versions of `oc`/`kubectl`, `git`, `tkn` and `helm` clients installed. You will also need to generate an SSH key pair for the Image Builder VMs (example using `ssh-keygen` documented below).

### Modern initialization (preferred)

Use Bash 3.2+, Ruby 2.6+ (standard libraries only), and Helm 3. Applying also requires
`kubectl`, an explicit kubeconfig and administrative rights for the rendered access layer.
No gems or chart repository downloads are needed: dependencies are copied from local
`file://` charts into a private temporary directory and cleaned up on exit.

Start with a render, replace the dummy inputs in a local overlay, and inspect every phase:

```shell
./setup/init.sh --render --values my-environment.yaml > /tmp/rfe-review.yaml
./setup/init.sh --values my-environment.yaml --timeout 300s
```

The default is `managed-rfe-argocd`. The existing OpenShift GitOps operator must already
watch the selected control namespace. Initialization creates only that owned control
namespace and its namespace ArgoCD. The workload namespace must already exist.
For existing ArgoCD instances use either of these modes:

```shell
./setup/init.sh --mode byo-rfe-argocd --values my-environment.yaml --render
./setup/init.sh --mode byo-cluster-argocd --values my-environment.yaml --render
```

BYO never installs the operator or ArgoCD and never updates the existing target
Namespace, even when it is also the workload namespace. Its AppProject and permissions
are external by default. The platform owner must provide the configured project,
controller identity, namespace access, and Applications access, or explicitly opt into
`argocd.appProject.create` and/or `permissions.mode: managed`. Initialization applies
runtime RBAC, the Applications-only control grant, and Bootstrap administrative grants
before workload Applications. The workload ArgoCD is not given RBAC management rights.

The base inputs are `setup/values-modern.yaml` plus the corresponding BYO overlay.
Repeated `--values FILE` arguments merge in order, with the last value winning. Root
values are authoritative and are explicitly forwarded into Bootstrap aliases and the
nested workload charts. A supplied `deployment.mode` selects the profile; an explicit
`--mode` must agree with it. Conflicting alias ownership is rejected. Namespace flags
`--target-namespace` and `--workload-namespace` override root values; otherwise the target
uses `components.gitops.connection.namespace`, then `argocd.target.namespace`, while the
workload uses `namespaceOverride`. Defaults are profile-specific control namespaces and
`rfe` for workloads. Root controller identity and images are used by the administrative
and actual workload layers. Invalid inputs or any invalid emitted local descendant
chart stop initialization before its first cluster operation. `--render` makes zero
cluster calls, including discovery and readiness checks. Readiness waits are bounded
by `--timeout`. Controller readiness discovers StatefulSets and Deployments using the configured controller
ServiceAccount in the target namespace and waits for every matching actual rollout,
in kind/name order, with one shared deadline for discovery and all matching rollouts.
A missing matching controller times out. Reference mode preserves the historical
`argocd` release/CR and `argocd-argocd-application-controller` ServiceAccount; its
operator watches the selected target namespace. Modern managed mode retains
`rfe-argocd` and `rfe-argocd-argocd-application-controller`.
The timeout accepts a positive integer with `s`, `m`, or `h`; default `300s`.

Managed ArgoCD settings can be supplied in the initializer values file:
`argocd.resources` accepts per-component requests/limits for `controller`, `applicationSet`,
`repo`, `server`, `redis` and `dex`; `argocd.nodePlacement` accepts `nodeSelector` and
`tolerations`. Optional `argocd.ha.enabled` and `argocd.applicationSet.enabled` preserve explicit
`false` values. Omitted settings retain the previous chart/operator behavior. The
[Galleon control-only overlay](setup/values-galleon-control-only.yaml) supplies all six budgets
and placement through this path; its [operational gates](docs/plans/0008-galleon-control-only-gates.md)
still apply. Review it locally with
`./setup/init.sh --render --values setup/values-galleon-control-only.yaml`.

The supplied modern profile requires existing Virtualization and Pipelines operators,
the RHEL 8 DataSource, storage classes, bucket/storage connections, registry and Nexus
endpoints. Create the referenced registry publisher/pull, Nexus publisher, RHSM portal,
and Image Builder SSH Secrets in the configured namespaces before applying. Replace
`registry.example.com` runner/HTTPD images and endpoints with usable existing images
and services. Review the complete profile for exact connection and Secret names.
The retained VM uses the DataSource model. Root `gitRepository`/`gitBranch` and
`pipelines.repos.tooling` configure the actual guest and runtime clones; set the nested
Application-manager `common.repoURL`/`targetRevision` values for its source charts too.
The supplied fork sources use `solarmicrobe/...` at `custom`; pin all chart and runtime
sources to a verified commit before live use. External permission owners remain
responsible for all required runtime grants. Local render checks do not verify live
operator reconciliation, runtime authorization, images, guests, or Secret contents.

### Historical reference environment

The following instructions describe the broader legacy reference stack. They are
optional and require explicit `reference-full-stack` selection; modern installations
should use the initialization commands above.

### Bootstrapping Environment

First clone the repository by running the following command:

```shell
git clone https://github.com/redhat-cop/rhel-edge-automation-arch.git
```

#### Prepare Values File & SSH Keypair

Several secrets are created during the deployment. We will need to provide values for those as part of the bootstrap process. A table of the specific components are laid out below:

| Component                    | Description                                                             |
|:-----------------------------|:------------------------------------------------------------------------|
| SSH Key                      | Use to support key based authentication to the Image Builder VM         |
| Red Hat Portal Username      | Username to subscribe Image Builder VM                                  |
| Red Hat Portal Password      | Password to subscribe Image Builder VM                                  |
| Pool ID                      | Red Hat Subscription Manager Pool ID use to map the appropriate subscription to the Image Builder VM |
| Red Hat Portal Offline Token | Token used to access the Red Hat API and download RHEL images           |

To generate the SSH keypair, run the following command:

```shell
ssh-keygen -t rsa -b 4096 -C cloud-user@image-builder -f ~/.ssh/image-builder
```

From the root of the repository, create symlinks to the key pair you just created:

```shell
ln -s ~/.ssh/image-builder charts/bootstrap/files/ssh/image-builder-ssh-private-key
ln -s ~/.ssh/image-builder.pub charts/bootstrap/files/ssh/image-builder-ssh-public-key
```

The rest of the values will be defined in a Helm values file. In the root of the repository, make the following directory:

```shell
mkdir -p examples/values/local
```

Copy the example `rhsm.yaml` values file from `examples/values/deployment` to `examples/values/local` as shown:

```shell
cp examples/values/deployment/rhsm.yaml examples/values/local/rhsm.yaml
```

Edit `examples/values/local/rhsm.yaml` and change the values of `offlineToken`, `poolId`, `username`, and `password` to match the details for your account. If you are not sure how to generate an offline token for the Red Hat API, it is documented [here](https://access.redhat.com/articles/3626371#bgenerating-a-new-offline-tokenb-3).

After editing, values in `rhsm.portal` should look similar to the following:

```yaml

rhsm:
  ...
  portal:
    secretName: redhat-portal-credentials
    offlineToken: "Opij2qw3eCf890ujjwec8j..."
    password: "changeme"
    poolId: "ssa77eke7ahs0123djsdf92340p9okjd"
    username: "alice"
  ...
```

#### Deploy OpenShift GitOps Operator and Argo CD

Once the SSH keypair and values file are in place, inspect the explicit reference initialization render below. Remove `--render` only after review to install the OpenShift GitOps Operator and Argo CD. This preserves the historical operator/control-plane initialization; the reference Bootstrap deployment remains a separate step.

```shell
./setup/init.sh --mode reference-full-stack --render
```

### Deploying

To deploy a reference environment in an empty OpenShift cluster, run the following command:

```shell
helm upgrade -i -n rfe-gitops bootstrap charts/bootstrap/ -f examples/values/deployment/application-manager.yaml -f examples/values/local/rhsm.yaml
```

The default installation will deploy and configure all of the managed components on the cluster. An HTPasswd identity provider is configured for 5 users (`user{1-5}`) with `openshift` as the password.

You can track the progress of the deployment on the Argo CD dashboard. To get the URL run the following command:

```shell
oc get route argocd-server -n rfe-gitops -ojsonpath='https://{.spec.host}'
```

The parent application is `rfe-automation`. To verify everything is deployed, `rfe-automation` should show Sycned/Healthy:

```shell
$ oc get application rfe-automation -n rfe-gitops
NAME             SYNC STATUS   HEALTH STATUS
rfe-automation   Synced        Healthy
```

### Customizing the Deployment

Helm and Argo CD are used to deploy and manage all of the project components. From a high level, a Helm chart called [application-manager](https://github.com/redhat-cop/rhel-edge-automation-arch/main/helm-migration/charts/application-manager) is used to dynamically build a nested app of apps pattern in Argo CD. Each application in Argo CD is a pointer to a Helm chart that installs and configures a specific project component. When bootstrapping the deployment, a Helm values file is used to tell the application manager which components should be deployed and how they should be configured. Using this pattern gives us a significant amount of flexibility when tailoring deployments to specific environments.

The default Values file is stored in `examples/values/deployment/application-manager.yaml`. If you want to make changes, we recommend copying this file to `examples/values/local/application-manager.yaml` first. Make your changes and then deploy with the following command:

```shell
helm upgrade -i -n rfe-gitops bootstrap charts/bootstrap/ -f examples/values/local/application-manager.yaml -f examples/values/local/rhsm.yaml
```

#### Targeting an Existing Argo CD

The `custom` branch separates Argo CD installation from Argo CD targeting. Use `charts/argocd-integration` when this
repository should create a restrictive `AppProject` or explicit Argo CD access grants for an existing control plane.
Use `argocd.target` values in `charts/application-manager` to render `Application` resources into that control-plane
namespace while keeping each application's destination namespace separate.

Focused examples are available in:

* `examples/values/argocd-integration-byo-cluster.yaml`
* `examples/values/argocd-integration-rfe-argocd.yaml`
* `examples/values/application-manager-argocd-target.yaml`
* `examples/values/bootstrap-byo-cluster-argocd.yaml`

#### Image Builder VM DataSource

`imageBuilderVM.configuration.enabled=false` selects boot-only qualification: the DataSource VM
and Service render without the configuration Job or guest credential/token disks. With configuration
enabled, `resources`, `backoffLimit`, `restartPolicy` and `sourceRevision` control its Job. A full
commit SHA is fetched and verified before checkout; empty retains legacy branch behavior.
`exportEntitlements` defaults off for modern modes and on for `reference-full-stack`.
For modern guest configuration, use `trust.mode: provided` with an existing public CA ConfigMap
(`configMapName`, `configMapKey`) rather than granting cluster certificate Secret reads.
See the [VM qualification controls and remaining gates](docs/plans/0008-retained-vm-local-repairs.md)
before preparing a live profile. Neither review profile authorizes VM deployment.
The retained-VM playbook/roles use `kubernetes.core` 6.3.0 (ansible-core >=2.16), declared in
`ansible/collections/requirements.yaml`. Qualify the runner's Python and Kubernetes client too;
local syntax success does not validate guest or cluster execution. Other legacy playbooks still
use their separately retained `community.kubernetes` requirement.

The modern Image Builder VM path boots the VM root disk from an OpenShift Virtualization `DataSource`. The default chart
values use `imageBuilderVM.dataSource.name: rhel8` and
`imageBuilderVM.dataSource.namespace: openshift-virtualization-os-images`.

To override the source image, set:

```yaml
imageBuilderVM:
  dataVolumeSource: datasource
  dataSource:
    name: rhel8
    namespace: openshift-virtualization-os-images
```

A focused example is available in `examples/values/image-builder-vm-datasource.yaml`.

The older PVC/Nexus base-image staging path is retained only as explicit legacy/reference behavior. Modern renders do
not create the `redhat-image-downloader-ansible-job`, do not reference `rfe-rhel-media`, and do not require Nexus to
boot the Image Builder VM. Nexus may still be used by artifact publication workflows.

#### RHEL Target Boundary

The current workflow defaults are explicitly RHEL 8-oriented Image Builder defaults. The retained runtime uses an
Image Builder VM, `osbuild-composer`, `composer-cli`, OSTree publication, kickstarts, and autoboot ISO generation.
RHEL 10 image-mode and bootc are not implemented by the current charts and fail Helm validation when selected.

Focused examples are available in:

* `examples/values/rhel-target-image-builder-rhel8.yaml`
* `examples/values/rhel-target-image-mode-unsupported.yaml`

#### Disabling Components

If you want to disable the deployment/management of certain components (for example, if you want to bring your own cluster that has ODF already installed), set `disabled: true` in the chart's values file. For example, to disable ODF, modify `examples/values/local/application-manager.yaml` and disable the deployment of the operator and the application (example shows only relevant fields):

```yaml
# Dynamically Generated Charts
application-manager:
  charts:
    # Top Level RFE App of App Chart
    rfe-automation:
      values:
        charts:
          # Cluster Configuration App of App Chart
          cluster-configs:
            values:
              charts:
                # OpenShift Data Foundations
                odf:
                  disabled: true
                  # Operators App of App Chart
                operators:
                  values:
                    charts:
                      odf-operator:
                        disabled: true
```

Currently only ODF and OpenShift Virtualization are supported for `disabled: true`.

## Basic Walkthrough

A basic walkthrough to demonstrate the end to end flow of building RHEL for Edge content and using it to create a RHEL for Edge instance can be found below:

* [Basic Walkthrough](docs/basic-walkthrough.md)

## MicroShift Example

A more advanced example of building a MicroShift image that uses additional Image Builder content sources can be found here:

* [MicroShift Example](docs/microshift.md)
