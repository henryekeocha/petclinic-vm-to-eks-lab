{{/* Labels every object gets. */}}
{{- define "svc.labels" -}}
app.kubernetes.io/name: {{ .Values.name }}
app.kubernetes.io/part-of: petclinic
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "svc.selector" -}}
app.kubernetes.io/name: {{ .Values.name }}
{{- end }}

{{/* registry/name:tag, unless a full repository is given. */}}
{{- define "svc.image" -}}
{{- if .Values.image.repository -}}
{{ .Values.image.repository }}:{{ .Values.image.tag }}
{{- else -}}
{{ required "image.registry is required" .Values.image.registry }}/{{ required "image.name is required" .Values.image.name }}:{{ .Values.image.tag }}
{{- end -}}
{{- end }}

{{/* One probe definition, reused for startup/readiness/liveness. */}}
{{- define "svc.probe" -}}
{{- if eq .Values.probe.type "tcp" }}
tcpSocket:
  port: http
{{- else }}
httpGet:
  path: {{ .Values.probe.path }}
  port: http
{{- end }}
{{- end }}
