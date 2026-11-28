{{/* Every child app syncs itself and repairs drift. */}}
{{- define "apps.syncPolicy" -}}
syncPolicy:
  automated:
    prune: true       # deleted from Git -> deleted from the cluster
    selfHeal: true    # changed by hand -> changed back
  syncOptions:
    - CreateNamespace=true
  retry:
    limit: 10
    backoff: { duration: 10s, factor: 2, maxDuration: 3m }
{{- end }}
