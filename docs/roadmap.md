# Modern Deployment Roadmap

Galleon is the selected operational testbed. Qualify incrementally, reuse platform services and
separate capacity/prerequisite failures from implementation defects. No dates or new RHEL target
are committed by this roadmap.

## Completed local modernization

Plans [0001](plans/0001-argocd-targeting-appproject-access.md),
[0002](plans/0002-image-builder-datasource-modernization.md),
[0003](plans/0003-buildconfig-inventory-retirement.md),
[0004](plans/0004-artifact-publication-endpoint-modernization.md),
[0005](plans/0005-no-vm-artifact-workflow-evaluation.md),
[0006](plans/0006-rhel-target-runtime-boundary.md) and
[0007](plans/0007-deployment-modes-component-lifecycle-permissions.md) are implemented.
Plan 0007 closes the accepted local implementation, rendering, independent review and publication
scope. These completions do not establish live cluster deployment or artifact workflow success.
Canonical architecture remains [ADR 0001](adr/0001-modern-rfe-architecture.md).

## Now: active Plan 0008

The authorized [control-only smoke](plans/0008-galleon-control-only-smoke-receipt.md) reached six
Ready ArgoCD pods and a Synced/Healthy empty Application. The user accepted the observed Tekton
grants as Galleon platform baseline and the bounded smoke is passed; resources are retained.
[Retained-VM qualification preparation](plans/0008-galleon-retained-vm-qualification.md) is next,
with no further workload deployment authorized.
The [December 5 local repairs](plans/0008-retained-vm-local-repairs.md) provide boot/configuration,
runtime RBAC, trust, export and source controls; review/publication and live prerequisite/capacity
gates remain before VM execution.
The [December 6 boot-only handoff](plans/0008-galleon-boot-only-handoff.md) now pins the published
repair. Fresh live assessment is blocked by rejected existing Galleon credentials; authentication,
platform/capacity and least-privilege workload enrollment must close before any VM approval.

[Galleon Modern Deployment Operational Qualification](plans/0008-galleon-modern-deployment-operational-qualification.md)
owns the read-only baseline, capacity/readiness matrix, ownership boundaries and gated stages.
Its [repeatable procedure](plans/0008-galleon-read-only-assessment.md) avoids cluster mutation.

The first assessment found constrained per-node memory, an installed but unconfigured Virtualization
platform, missing VM/DataSource and ClusterTask APIs, storage warnings and a Quay rollout warning.
The next candidate is one retained VM after platform, per-node capacity, storage and runtime
lifecycle/hook/access gates close and execution is explicitly authorized. Exact environment values, compatible task resolution,
usable images and external publication connections must precede broader runtime qualification.
Retain the current RHEL 8 DataSource-backed Image Builder VM model.

## After capacity upgrade and prerequisite closure

Repeat Plan 0008's post-upgrade checks; capacity expansion alone does not configure virtualization,
create a DataSource, repair incompatible task references or establish publication permissions.
Qualify one retained VM and sequential artifact workflows, then both BYO ArgoCD modes as gates
permit. Multi-compose, concurrency, failover/HA and stress tests remain deferred until measured
per-node resources, storage health and recovery reserves support them. Do not duplicate shared
operators or deploy the reference full stack by default.

## Later proposals and architecture decisions

- **Runnable, explicitly qualified RHEL 9 profile:** follow [Plan 0006](plans/0006-rhel-target-runtime-boundary.md).
  Select coherent DataSource, repositories, refs, images and examples; render and run the chosen
  artifacts on a qualified runtime. Modelled continuity is not a verified runnable profile or a
  change to the default. Refresh current primary vendor support documentation when making that decision.
- **Separate bootc/image-mode decision:** follow [Plan 0005](plans/0005-no-vm-artifact-workflow-evaluation.md)
  and Plan 0006. Decide target version, build location (cluster, external builder or prebuilt
  image), privilege/security boundary and first artifact before implementation. Do not silently
  translate composer/rpm-ostree workflows or commit bootc as Plan 0008 scope. Recheck vendor
  support and entitlement/redistribution constraints at decision time; historical research is
  not a current support assertion.

Later proposals require their own bounded plan and authorization. Shared-service ownership and
the existing target/runtime boundary remain in force until an explicit decision changes them.
