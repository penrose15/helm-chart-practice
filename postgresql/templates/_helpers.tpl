{{/* <release>-<chart> */}}
{{- define "postgresql.fullname" -}}
{{- printf "%s-%s" .Release.Name .Chart.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/* 공통 라벨 */}}
{{- define "postgresql.labels" -}}
app.kubernetes.io/name: {{ .Chart.Name}}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{/* selector 라벨 (변경 불가 필드에 쓰이므로 최소한으로) */}}
{{- define "postgresql.selectorsLabels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}