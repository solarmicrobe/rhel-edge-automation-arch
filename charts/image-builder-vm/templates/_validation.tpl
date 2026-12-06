{{- define "imageBuilderVM.lifecycleValidate" -}}
{{- $consumer := or (dig "composeImage" "enabled" true (default dict .Values.workflows)) (dig "publishIso" "enabled" true (default dict .Values.workflows)) -}}
{{- $component := dig "imageBuilderVM" dict (default dict .Values.components) -}}
{{- if eq (dig "mode" "managed" $component) "managed" -}}
{{- $config := .Values.imageBuilderVM.configuration -}}
{{- if not (kindIs "map" $config) -}}{{- fail "imageBuilderVM.configuration must be an object" -}}{{- end -}}
{{- if not (kindIs "bool" $config.enabled) -}}{{- fail "imageBuilderVM.configuration.enabled must be boolean" -}}{{- end -}}
{{- if $config.enabled -}}
{{- if and (hasKey $config "exportEntitlements") (not (kindIs "bool" $config.exportEntitlements)) -}}{{- fail "imageBuilderVM.configuration.exportEntitlements must be boolean" -}}{{- end -}}
{{- if not (has $config.restartPolicy (list "Never" "OnFailure")) -}}{{- fail "imageBuilderVM.configuration.restartPolicy must be Never or OnFailure" -}}{{- end -}}
{{- if not (regexMatch "^[0-9]+$" (toString $config.backoffLimit)) -}}{{- fail "imageBuilderVM.configuration.backoffLimit must be a non-negative integer" -}}{{- end -}}
{{- if not (kindIs "string" $config.sourceRevision) -}}{{- fail "imageBuilderVM.configuration.sourceRevision must be a string" -}}{{- end -}}
{{- if and $config.sourceRevision (not (regexMatch "^[a-f0-9]{40}$" $config.sourceRevision)) -}}{{- fail "imageBuilderVM.configuration.sourceRevision must be a full lowercase commit SHA" -}}{{- end -}}
{{- if not (kindIs "map" $config.resources) -}}{{- fail "imageBuilderVM.configuration.resources must be an object" -}}{{- end -}}
{{- range $kind, $quantities := $config.resources -}}
{{- if or (not (has $kind (list "requests" "limits"))) (not (kindIs "map" $quantities)) -}}{{- fail "imageBuilderVM.configuration.resources requires requests/limits objects" -}}{{- end -}}
{{- end -}}
{{- if not (kindIs "map" $config.trust) -}}{{- fail "imageBuilderVM.configuration.trust must be an object" -}}{{- end -}}
{{- if not (has $config.trust.mode (list "cluster" "provided")) -}}{{- fail "imageBuilderVM.configuration.trust.mode must be cluster or provided" -}}{{- end -}}
{{- if eq $config.trust.mode "provided" -}}
{{- if not (regexMatch "^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$" $config.trust.configMapName) -}}{{- fail "provided trust requires imageBuilderVM.configuration.trust.configMapName" -}}{{- end -}}
{{- if not (regexMatch "^[A-Za-z0-9._-]+$" $config.trust.configMapKey) -}}{{- fail "provided trust requires a valid configMapKey" -}}{{- end -}}
{{- end -}}
{{- else if ne .Values.imageBuilderVM.dataVolumeSource "datasource" -}}
{{- fail "boot-only configuration requires the modern DataSource path" -}}
{{- end -}}
{{- end -}}
{{- if not (has (dig "mode" "managed" $component) (list "managed" "byo" "disabled")) -}}{{- fail "components.imageBuilderVM.mode must be one of: managed, byo, disabled" -}}{{- end -}}
{{- $connection := default dict $component.connection -}}
{{- range $field := list "host" "sshSecretName" -}}
{{- if and $consumer (eq (get $component "mode") "byo") (empty (get $connection $field)) -}}{{- fail (printf "components.imageBuilderVM.connection.%s is required for BYO Image Builder VM" $field) -}}{{- end -}}
{{- if hasKey $connection $field -}}
{{- $value := get $connection $field -}}
{{- if not (kindIs "string" $value) -}}{{- fail (printf "components.imageBuilderVM.connection.%s must be a DNS name" $field) -}}{{- end -}}
{{- $pattern := "^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)*$" -}}
{{- if eq $field "host" -}}{{- $pattern = "^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?(\\.[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?)*$" -}}{{- end -}}
{{- if or (gt (len $value) 253) (not (regexMatch $pattern $value)) -}}{{- fail (printf "components.imageBuilderVM.connection.%s must be a DNS name" $field) -}}{{- end -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- define "imageBuilderVM.validate" -}}
{{- $vm := .Values.imageBuilderVM -}}
{{- $sourceMode := $vm.dataVolumeSource | default "datasource" -}}
{{- $virtualization := .Values.components.virtualization -}}
{{- if eq $virtualization.mode "disabled" -}}
{{- fail "components.virtualization.mode=disabled cannot support the managed Image Builder VM" -}}
{{- end -}}
{{- $connectionSource := $virtualization.connection.dataSource | default dict -}}
{{- if and (eq $virtualization.mode "byo") (eq $sourceMode "datasource") -}}
{{- range $field := list "name" "namespace" -}}
{{- if empty (get $connectionSource $field) -}}
{{- fail (printf "components.virtualization.connection.dataSource.%s is required for BYO virtualization with imageBuilderVM.dataVolumeSource=datasource" $field) -}}
{{- end -}}
{{- end -}}
{{- end -}}
{{- $dataSource := mergeOverwrite (deepCopy ($vm.dataSource | default dict)) $connectionSource -}}
{{- $legacyPvcSource := $vm.legacyPvcSource | default dict -}}
{{- $legacyPvcEnabled := $legacyPvcSource.enabled | default false -}}
{{- $target := .Values.rhelTarget | default dict -}}
{{- $targetMajor := toString ($target.major | default "8") -}}
{{- $architecture := $target.architecture | default "" -}}
{{- $imageBuilder := $target.imageBuilder | default dict -}}
{{- $imageMode := $target.imageMode | default dict -}}
{{- if eq $targetMajor "10" -}}
{{- fail "rhelTarget.major=10 is not supported by the current Image Builder VM runtime; RHEL 10 requires a future image-mode/bootc implementation" -}}
{{- end -}}
{{- if not (has $targetMajor (list "8" "9")) -}}
{{- fail "rhelTarget.major must be one of: 8, 9" -}}
{{- end -}}
{{- if empty $architecture -}}
{{- fail "rhelTarget.architecture is required" -}}
{{- end -}}
{{- if $imageMode.enabled -}}
{{- fail "rhelTarget.imageMode.enabled=true is unsupported until a future bootc/image-mode workflow is implemented" -}}
{{- end -}}
{{- if and (hasKey $imageBuilder "enabled") (not $imageBuilder.enabled) -}}
{{- fail "rhelTarget.imageBuilder.enabled=false is unsupported while the Image Builder VM remains the artifact runtime" -}}
{{- end -}}
{{- if empty .Values.rhel.version -}}
{{- fail "rhel.version is required for Image Builder VM KubeVirt metadata" -}}
{{- end -}}
{{- if not (hasPrefix $targetMajor (toString .Values.rhel.version)) -}}
{{- fail (printf "rhel.version must match rhelTarget.major=%s" $targetMajor) -}}
{{- end -}}
{{- if eq (len ($imageBuilder.repositories | default list)) 0 -}}
{{- fail "rhelTarget.imageBuilder.repositories must include at least one RHSM repository for Image Builder VM configuration" -}}
{{- end -}}
{{- range $repo := ($imageBuilder.repositories | default list) -}}
{{- if and (ne $targetMajor "8") (contains "rhel-8-" $repo) -}}
{{- fail (printf "rhelTarget.imageBuilder.repositories contains RHEL 8 repository %q but rhelTarget.major=%s" $repo $targetMajor) -}}
{{- end -}}
{{- if and (ne $targetMajor "9") (contains "rhel-9-" $repo) -}}
{{- fail (printf "rhelTarget.imageBuilder.repositories contains RHEL 9 repository %q but rhelTarget.major=%s" $repo $targetMajor) -}}
{{- end -}}
{{- end -}}
{{- if not (has $sourceMode (list "datasource" "pvc")) -}}
{{- fail "imageBuilderVM.dataVolumeSource must be one of: datasource, pvc" -}}
{{- end -}}
{{- if not (ge ($vm.replicas | int) 1) -}}
{{- fail "imageBuilderVM.replicas must be greater than or equal to 1!" -}}
{{- end -}}
{{- if eq $sourceMode "datasource" -}}
{{- if empty $dataSource.name -}}
{{- fail "imageBuilderVM.dataSource.name is required when imageBuilderVM.dataVolumeSource=datasource" -}}
{{- end -}}
{{- if empty $dataSource.namespace -}}
{{- fail "imageBuilderVM.dataSource.namespace is required when imageBuilderVM.dataVolumeSource=datasource" -}}
{{- end -}}
{{- if and (ne $targetMajor "8") (eq $dataSource.name "rhel8") -}}
{{- fail "imageBuilderVM.dataSource.name=rhel8 does not match rhelTarget.major; set an explicit DataSource for the selected RHEL target" -}}
{{- end -}}
{{- if and (ne $targetMajor "9") (eq $dataSource.name "rhel9") -}}
{{- fail "imageBuilderVM.dataSource.name=rhel9 does not match rhelTarget.major; set an explicit DataSource for the selected RHEL target" -}}
{{- end -}}
{{- if and (ne $targetMajor "8") (contains "rhel8" $vm.machine.type) -}}
{{- fail "imageBuilderVM.machine.type contains rhel8 and does not match rhelTarget.major; set explicit VM machine metadata for the selected RHEL target" -}}
{{- end -}}
{{- if and (ne $targetMajor "9") (contains "rhel9" $vm.machine.type) -}}
{{- fail "imageBuilderVM.machine.type contains rhel9 and does not match rhelTarget.major; set explicit VM machine metadata for the selected RHEL target" -}}
{{- end -}}
{{- if $legacyPvcEnabled -}}
{{- fail "imageBuilderVM.legacyPvcSource.enabled=true requires imageBuilderVM.dataVolumeSource=pvc" -}}
{{- end -}}
{{- end -}}
{{- if eq $sourceMode "pvc" -}}
{{- if not $legacyPvcEnabled -}}
{{- fail "imageBuilderVM.dataVolumeSource=pvc is legacy and requires imageBuilderVM.legacyPvcSource.enabled=true" -}}
{{- end -}}
{{- if empty $legacyPvcSource.repositoryUrl -}}
{{- fail "imageBuilderVM.legacyPvcSource.repositoryUrl is required when imageBuilderVM.dataVolumeSource=pvc" -}}
{{- end -}}
{{- end -}}
{{- end -}}
