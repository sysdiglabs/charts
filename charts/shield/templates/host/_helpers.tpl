{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "host.fullname" -}}
    {{- printf "%s-host" (include "shield.fullname" . | trunc 57 | trimSuffix "-") }}
{{- end }}

{{- define "host.windows.fullname" -}}
    {{- printf "%s-host-windows" (include "shield.fullname" . | trunc 50 | trimSuffix "-") }}
{{- end }}

{{- define "host.proxy_config" -}}
  {{- $proxy := dict -}}
  {{- if (include "common.proxy.https_proxy_value" .) -}}
    {{- $_ := set $proxy "https_proxy" (include "common.proxy.https_proxy_value" .) -}}
  {{- end -}}
  {{- if (include "common.proxy.http_proxy_value" .) -}}
    {{- $_ := set $proxy "http_proxy" (include "common.proxy.http_proxy_value" .) -}}
  {{- end -}}
  {{- if .Values.proxy.no_proxy_existing_secret -}}
    {{- $secret := lookup "v1" "Secret" .Release.Namespace .Values.proxy.no_proxy_existing_secret -}}
    {{- if $secret -}}
        {{- $_ := set $proxy "no_proxy" (printf "%s" (index $secret.data "no_proxy" | b64dec)) -}}
    {{- else -}}
        {{- fail (printf "Secret '%s' not found" .Values.proxy.no_proxy_existing_secret) -}}
    {{- end -}}
  {{- else -}}
  {{- $_ := set $proxy "no_proxy" (include "common.proxy.no_proxy" .) -}}
  {{- end -}}
  {{- $proxy | toYaml -}}
{{- end -}}

{{- /* Shared host-shield.yaml sysdig_endpoint copy. No credentials. */ -}}
{{- define "host.shield_config.sysdig_endpoint" -}}
{{- $ep := pick (deepCopy .Values.sysdig_endpoint) "region" "api_url" "collector" -}}
{{- $ep | toYaml -}}
{{- end -}}

{{- /* Shared host-shield.yaml ssl. Input: dict "ctx" <root> "CACertsPath" <path> */ -}}
{{- define "host.shield_config.ssl" -}}
{{- $ssl := dict "verify" .ctx.Values.ssl.verify -}}
{{- if (include "common.custom_ca.enabled" .ctx) -}}
  {{- $path := include "common.custom_ca.path" (merge (dict) .ctx (dict "CACertsPath" .CACertsPath)) -}}
  {{- $_ := set $ssl "ca" (dict "cert_path" $path) -}}
{{- end -}}
{{- $ssl | toYaml -}}
{{- end -}}

{{- define "host.dragent_proxy_config" -}}
{{- if (include "common.proxy.enabled" . ) -}}
    {{- $proxyConfig := dict -}}
    {{- $parsedProxyConfig := urlParse (coalesce
      (include "common.proxy.https_proxy_value" .)
      (include "common.proxy.http_proxy_value" .)
    ) -}}
    {{- $_ := set $proxyConfig "ssl" (eq "https" $parsedProxyConfig.scheme) -}}
    {{- if $parsedProxyConfig.userinfo -}}
        {{- $userInfo := split ":" $parsedProxyConfig.userinfo -}}
        {{- $_ := set $proxyConfig "proxy_user" $userInfo._0 -}}
        {{- $_ := set $proxyConfig "proxy_password" $userInfo._1 -}}
    {{- end -}}
    {{- $host := split ":" $parsedProxyConfig.host -}}
    {{- $_ := set $proxyConfig "proxy_host" $host._0 -}}
    {{- $_ := set $proxyConfig "proxy_port" $host._1 -}}
    {{- if (include "common.custom_ca.enabled" .) }}
      {{- $_ = set $proxyConfig "ca_certificate" (include "common.custom_ca.path" (merge (dict) . (dict "CACertsPath" "certificates/"))) }}
    {{- end }}
    {{- $proxyConfig | toYaml -}}
{{- end -}}
{{- end -}}

{{- define "host.tag_separator" -}}
  {{- if (hasPrefix "sha256:" .Values.host.image.tag) -}}
    @
  {{- else -}}
    :
  {{- end -}}
{{- end }}

{{- define "host.service_account_name" -}}
{{- default (include "host.fullname" .) .Values.host.rbac.service_account_name }}
{{- end }}

{{/*
RBAC sub-toggle wrappers. Each delegates to common.rbac.sub_toggle_enabled so
the inheritance logic lives in a single place.
*/}}
{{- define "host.rbac.service_account.create" -}}
{{- include "common.rbac.sub_toggle_enabled" (dict "rbac" .Values.host.rbac "key" "service_account") -}}
{{- end }}

{{- define "host.rbac.cluster_role.create" -}}
{{- include "common.rbac.sub_toggle_enabled" (dict "rbac" .Values.host.rbac "key" "cluster_role") -}}
{{- end }}

{{- define "host.rbac.role.create" -}}
{{- include "common.rbac.sub_toggle_enabled" (dict "rbac" .Values.host.rbac "key" "role") -}}
{{- end }}

{{- define "host.config_override" -}}
{{ .Values.host.additional_settings | toYaml }}
{{- end -}}

{{- define "host.has_priority_class" -}}
{{- if or .Values.host.priority_class.create .Values.host.priority_class.name }}
{{- true -}}
{{- end -}}
{{- end }}

{{- define "host.priority_class_name" -}}
{{- default (include "host.fullname" .) .Values.host.priority_class.name }}
{{- end }}

{{- define "host.node_selector" -}}
{{- $nodeSelector := merge (dict) .Values.node_selector .Values.host.node_selector -}}
{{- with $nodeSelector -}}
{{- . | toYaml -}}
{{- end -}}
{{- end -}}

{{- define "host.tolerations" -}}
{{- $tolerations := concat .Values.tolerations .Values.host.tolerations -}}
{{- with $tolerations -}}
{{- . | toYaml -}}
{{- end -}}
{{- end -}}

{{- define "host.affinity" -}}
{{- $affinity := merge (dict) .Values.affinity .Values.host.affinity -}}
{{- with $affinity -}}
{{- . | toYaml -}}
{{- end -}}
{{- end -}}

{{- define "host.kmodule_resources" }}
{{- with .Values.host.resources.kmodule }}
{{- . | toYaml }}
{{- end }}
{{- end }}

{{- define "host.resources" }}
{{- with .Values.host.resources.shield }}
{{- . | toYaml }}
{{- end }}
{{- end }}

{{- define "host.driver.is_ebpf" }}
{{- if or (include "host.driver.is_legacy_ebpf" .) (include "host.driver.is_universal_ebpf" .) }}
true
{{- else }}
{{- end }}
{{- end }}

{{- define "host.driver.is_legacy_ebpf" }}
{{- if and (eq "legacy_ebpf" .Values.host.driver) (not (include "common.cluster_type.is_gke_autopilot" .)) }}
true
{{- else }}
{{- end }}
{{- end }}

{{- define "host.driver.is_universal_ebpf" }}
{{- if or (eq "universal_ebpf" .Values.host.driver) (include "common.cluster_type.is_gke_autopilot" .) }}
true
{{- else }}
{{- end }}
{{- end }}

{{- define "host.is_host_shield" -}}
{{- if has .Values.host.image.shield_name (list "host-shield" "host-shield-fips") -}}
true
{{- end -}}
{{- end -}}

{{- /*
Whether the host shield reads Live Logs container logs through the kubelet's
fine-grained log endpoint.

Host shield >= 14.8.0 reads container logs from the kubelet `/logs/` endpoint, which the
kubelet authorizes with the `nodes/log` subresource. Earlier versions use
`/containerLogs/`, which maps to the broad `nodes/proxy` subresource.

Only a tag that parses as semver and is < 14.8.0 is treated as legacy; anything else
(digest pins, dev tags) is assumed to be a current image.
*/ -}}
{{- define "host.kubelet_log_access.is_fine_grained" -}}
{{- if (include "host.is_host_shield" .) -}}
true
{{- else if and (include "common.semver.is_valid" .Values.host.image.tag) (semverCompare "< 14.8.0" .Values.host.image.tag) -}}
{{- else -}}
true
{{- end -}}
{{- end -}}

{{- define "host.shield_image" }}
{{- .Values.host.image.registry -}} / {{- .Values.host.image.repository -}} / {{- .Values.host.image.shield_name -}} {{- include "host.tag_separator" . -}} {{- .Values.host.image.tag }}
{{- end }}

{{- define "host.kmodule_image" }}
{{- if hasPrefix "sha256" .Values.host.image.tag -}}
  {{- fail (printf "Image tag %s can't be speficied when not using universal_ebpf driver" .Values.host.image.tag ) }}
{{- end -}}
{{- .Values.host.image.registry -}} / {{- .Values.host.image.repository -}} / {{- .Values.host.image.kmodule_name -}} : {{- .Values.host.image.tag | regexFind "^[^@]+" }}
{{- end }}

{{- define "host.need_host_root" }}
{{- if or (eq (include "host.response_actions_enabled" .) "true") .Values.features.posture.host_posture.enabled .Values.features.vulnerability_management.host_vulnerability_management.enabled }}
{{- true -}}
{{- end }}
{{- end }}

{{- define "host.env" -}}
{{- $env := concat (default (list) .Values.env) (default (list) .Values.host.env) -}}
{{- with $env -}}
{{- . | toYaml -}}
{{- end -}}
{{- end -}}

{{- define "host.volumes" -}}
{{- $volumes := concat (default (list) .Values.volumes) (default (list) .Values.host.volumes) -}}
{{- with $volumes -}}
{{- . | toYaml -}}
{{- end -}}
{{- end -}}

{{- define "host.volume_mounts" -}}
{{- $volumeMounts := concat (default (list) .Values.volume_mounts) (default (list) .Values.host.volume_mounts) -}}
{{- with $volumeMounts -}}
{{- . | toYaml -}}
{{- end -}}
{{- end -}}

{{- define "host.capabilities" -}}
- DAC_READ_SEARCH
- KILL
- SETGID
- SETUID
- SYS_ADMIN
- SYS_CHROOT
- SYS_PTRACE
- SYS_RESOURCE
{{- if .Values.features.posture.host_posture.enabled }}
- AUDIT_READ
- NET_ADMIN
{{- end }}
{{- end -}}

{{- define "host.security_context" -}}
{{- if .Values.host.security_context }}
  {{- toYaml .Values.host.security_context -}}
{{- else if .Values.host.privileged }}
privileged: true
runAsNonRoot: false
runAsUser: 0
runAsGroup: 0
readOnlyRootFilesystem: false
allowPrivilegeEscalation: true
capabilities:
  drop:
    - ALL
{{- else }}
allowPrivilegeEscalation: false
seccompProfile:
  type: Unconfined
{{- if eq (include "host.response_actions_needs_higher_privileges" .) "true" }}
seLinuxOptions:
  type: control_t
{{- end }}
capabilities:
  drop:
    - ALL
  add:
    {{- include "host.capabilities" . | nindent 4 }}
{{- end }}
{{- end -}}

{{- define "host.respond_key" }}
{{- if hasKey . "responding" }}
{{- print "responding" }}
{{- else }}
{{- print "respond" }}
{{- end }}
{{- end }}

{{- define "host.rapid_response_enabled" }}
{{- with .Values.features }}
{{- if (dig (include "host.respond_key" .) "rapid_response" "enabled" false .) }}
true
{{- end }}
{{- end }}
{{- end }}

{{/*
  This function checks if the response_actions feature is enabled for the host.
  It first checks host.additional_settings.features.respond/responding, then features.respond/responding.
  If neither is found, it defaults to false.
*/}}
{{- define "host.response_actions_enabled" }}
{{- $respondKey := include "host.respond_key" .Values.features }}
{{- $additional_features := dig "features" (dict) .Values.host.additional_settings }}
{{- $additional_respond := dig $respondKey (dict) $additional_features }}
{{- $feature_respond := dig $respondKey (dict) .Values.features }}
{{- if hasKey $additional_respond "response_actions" }}
{{- dig "response_actions" "enabled" false $additional_respond -}}
{{- else if hasKey $feature_respond "response_actions" }}
{{- dig "response_actions" "enabled" false $feature_respond -}}
{{- end }}
{{- end }}

{{/*
  This function checks if response actions that need higher privileges are enabled.
  These include: file_acquire, file_quarantine, and get_logs.
  Returns true if response_actions is enabled AND at least one of these actions has trigger != "none".
  Checks host.additional_settings first, then features.
*/}}
{{- define "host.response_actions_needs_higher_privileges" }}
{{- if eq (include "host.response_actions_enabled" .) "true" }}
{{- $respondKey := include "host.respond_key" .Values.features }}
{{- $additional_features := dig "features" (dict) .Values.host.additional_settings }}
{{- $additional_respond := dig $respondKey (dict) $additional_features }}
{{- $feature_respond := dig $respondKey (dict) .Values.features }}
{{- $response_actions := dict }}
{{- if hasKey $additional_respond "response_actions" }}
  {{- $response_actions = get $additional_respond "response_actions" }}
{{- else if hasKey $feature_respond "response_actions" }}
  {{- $response_actions = get $feature_respond "response_actions" }}
{{- end }}
{{- $file_acquire_trigger := dig "file_acquire" "trigger" "all" $response_actions }}
{{- $file_quarantine_trigger := dig "file_quarantine" "trigger" "all" $response_actions }}
{{- $get_logs_trigger := dig "get_logs" "trigger" "all" $response_actions }}
{{- if or (ne $file_acquire_trigger "none") (ne $file_quarantine_trigger "none") (ne $get_logs_trigger "none") }}
{{- true -}}
{{- end }}
{{- end }}
{{- end }}

{{- define "host.rapid_response_password" }}
{{- $feature_respond := get .Values.features (include "host.respond_key" .Values.features) }}
{{- if (dig "rapid_response" "password" nil $feature_respond) }}
{{- $feature_respond.rapid_response.password }}
{{- else }}
{{- dig "rapid_response" "password" "" .Values.host.additional_settings }}
{{- end }}
{{- end }}

{{- define "host.host_scanner_enabled" }}
{{- if or .Values.features.vulnerability_management.host_vulnerability_management.enabled
          (dig "host_scanner" "enabled" false .Values.host.additional_settings) }}
true
{{- end }}
{{- end }}

{{- define "host.monitor_key" }}
{{- if hasKey . "monitoring" }}
{{- print "monitoring" }}
{{- else }}
{{- print "monitor" }}
{{- end }}
{{- end }}

{{- define "host.app_checks_enabled" }}
{{- if dig (include "host.monitor_key" .) "app_checks" "enabled" false . }}
true
{{- end }}
{{- end }}

{{- define "host.jmx_enabled" }}
{{- if dig (include "host.monitor_key" .) "java_mangement_extensions" "enabled" false . }}
true
{{- end }}
{{- end }}

{{- define "host.prometheus_enabled" }}
{{- if dig (include "host.monitor_key" .) "prometheus" "enabled" false . }}
true
{{- end }}
{{- end }}

{{- define "host.statsd_enabled" }}
{{- if dig (include "host.monitor_key" .) "statsd" "enabled" false . }}
true
{{- end }}
{{- end }}

{{/* Return the name of the local forwarder secret */}}
{{- define "host.local_forwarder_secret_name" }}
{{- include "host.fullname" . | trunc 46 | trimSuffix "-" | printf "%s-local-forwarder" }}
{{- end }}

{{/* GKE Autopilot AllowlistSynchronizer pre-install/pre-upgrade waiter helpers */}}
{{- define "host.allowlist_waiter.enabled" -}}
{{- if and (include "common.cluster_type.is_gke_autopilot" .) .Values.gke_autopilot.allowlist_waiter.enabled -}}
true
{{- end -}}
{{- end }}

{{- define "host.allowlist_waiter.fullname" -}}
{{- printf "%s-allowlist-waiter" (include "host.fullname" . | trunc 45 | trimSuffix "-") }}
{{- end }}

{{- define "host.allowlist_waiter.service_account_name" -}}
{{- default (include "host.allowlist_waiter.fullname" .) .Values.gke_autopilot.allowlist_waiter.service_account_name }}
{{- end }}

{{- define "host.allowlist_waiter.rbac.service_account.create" -}}
{{- include "common.rbac.sub_toggle_enabled" (dict "rbac" .Values.gke_autopilot.allowlist_waiter.rbac "key" "service_account") -}}
{{- end }}

{{- define "host.allowlist_waiter.rbac.cluster_role.create" -}}
{{- include "common.rbac.sub_toggle_enabled" (dict "rbac" .Values.gke_autopilot.allowlist_waiter.rbac "key" "cluster_role") -}}
{{- end }}

{{- define "host.allowlist_waiter.tag_separator" -}}
  {{- if (hasPrefix "sha256:" .Values.gke_autopilot.allowlist_waiter.image.tag) -}}
    @
  {{- else -}}
    :
  {{- end -}}
{{- end }}

{{- define "host.allowlist_waiter.image" -}}
{{- .Values.gke_autopilot.allowlist_waiter.image.registry -}} / {{- .Values.gke_autopilot.allowlist_waiter.image.repository -}} {{- include "host.allowlist_waiter.tag_separator" . -}} {{- .Values.gke_autopilot.allowlist_waiter.image.tag }}
{{- end }}
