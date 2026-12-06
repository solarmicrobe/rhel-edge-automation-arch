{{- define "argocd.deploymentMode" -}}
{{- $deployment := default dict .Values.deployment -}}
{{- default "managed-rfe-argocd" (get $deployment "mode") -}}
{{- end -}}

{{- define "argocd.permissionsMode" -}}
{{- $permissions := default dict .Values.permissions -}}
{{- default "auto" (get $permissions "mode") -}}
{{- end -}}

{{- define "argocd.validatePlan0007" -}}
{{- $deploymentMode := include "argocd.deploymentMode" . -}}
{{- if not (has $deploymentMode (list "managed-rfe-argocd" "byo-cluster-argocd" "byo-rfe-argocd" "reference-full-stack")) -}}
{{- fail "deployment.mode must be one of: managed-rfe-argocd, byo-cluster-argocd, byo-rfe-argocd, reference-full-stack" -}}
{{- end -}}
{{- $gitopsMode := include "argocd.gitopsMode" . -}}
{{- $expectedMode := ternary "byo" "managed" (has $deploymentMode (list "byo-cluster-argocd" "byo-rfe-argocd")) -}}
{{- if and (ne $gitopsMode "disabled") (ne $gitopsMode $expectedMode) -}}
{{- fail "components.gitops.mode must agree with deployment.mode" -}}
{{- end -}}
{{- if eq $gitopsMode "byo" -}}
{{- range $field := list "namespace" "project" "server" -}}
{{- if not (dig "gitops" "connection" $field "" (default dict $.Values.components)) -}}
{{- fail (printf "components.gitops.connection.%s is required for BYO GitOps" $field) -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- $permissionsMode := include "argocd.permissionsMode" . -}}
{{- if not (has $permissionsMode (list "auto" "managed" "external")) -}}
{{- fail "permissions.mode must be one of: auto, managed, external" -}}
{{- end -}}
{{- end -}}

{{- define "argocd.gitopsMode" -}}
{{- $deploymentMode := include "argocd.deploymentMode" . -}}
{{- dig "gitops" "mode" (ternary "byo" "managed" (has $deploymentMode (list "byo-cluster-argocd" "byo-rfe-argocd"))) (default dict .Values.components) -}}
{{- end -}}

{{- define "argocd.renderControlPlane" -}}
{{- if eq (include "argocd.gitopsMode" .) "managed" -}}true{{- else -}}false{{- end -}}
{{- end -}}

{{/* Validate optional managed-instance budgets before the initializer can reach the API. */}}
{{- define "argocd.validateControlPlaneSettings" -}}
{{- range $key := list "resources" "nodePlacement" "ha" "applicationSet" -}}
{{- if not (kindIs "map" (get $.Values.argocd $key)) -}}
{{- fail (printf "argocd.%s must be an object" $key) -}}
{{- end -}}
{{- end -}}
{{- range $key := list "ha" "applicationSet" -}}
{{- $settings := get $.Values.argocd $key -}}
{{- range $field, $value := $settings -}}
{{- if or (ne $field "enabled") (not (kindIs "bool" $value)) -}}
{{- fail (printf "argocd.%s only supports a boolean enabled setting" $key) -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- range $component, $resources := .Values.argocd.resources -}}
{{- if not (has $component (list "controller" "applicationSet" "repo" "server" "redis" "dex")) -}}
{{- fail (printf "unsupported argocd.resources component %s" $component) -}}
{{- end -}}
{{- if not (kindIs "map" $resources) -}}{{- fail (printf "argocd.resources.%s must be an object" $component) -}}{{- end -}}
{{- range $field, $quantities := $resources -}}
{{- if or (not (has $field (list "requests" "limits"))) (not (kindIs "map" $quantities)) -}}
{{- fail (printf "argocd.resources.%s only supports requests and limits objects" $component) -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- range $key, $value := .Values.argocd.nodePlacement -}}
{{- if eq $key "nodeSelector" -}}
{{- if not (kindIs "map" $value) -}}{{- fail "argocd.nodePlacement.nodeSelector must be an object" -}}{{- end -}}
{{- range $label, $selection := $value -}}
{{- if not (kindIs "string" $selection) -}}{{- fail "argocd.nodePlacement.nodeSelector values must be strings" -}}{{- end -}}
{{- end -}}
{{- else if eq $key "tolerations" -}}
{{- if not (kindIs "slice" $value) -}}{{- fail "argocd.nodePlacement.tolerations must be an array" -}}{{- end -}}
{{- else -}}
{{- fail (printf "unsupported argocd.nodePlacement field %s" $key) -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "argocd.resolvedPermissionsMode" -}}
{{- $permissionsMode := include "argocd.permissionsMode" . -}}
{{- if ne $permissionsMode "auto" -}}
{{- $permissionsMode -}}
{{- else -}}
{{- $deploymentMode := include "argocd.deploymentMode" . -}}
{{- if has $deploymentMode (list "byo-cluster-argocd" "byo-rfe-argocd") -}}external{{- else -}}managed{{- end -}}
{{- end -}}
{{- end -}}

{{- define "argocd.renderLegacyClusterAdmin" -}}
{{- $deploymentMode := include "argocd.deploymentMode" . -}}
{{- $permissionsMode := include "argocd.resolvedPermissionsMode" . -}}
{{- if and (eq (include "argocd.gitopsMode" .) "managed") .Values.argocd.clusterAdmin.create (eq $deploymentMode "reference-full-stack") (ne $permissionsMode "external") -}}true{{- else -}}false{{- end -}}
{{- end -}}
