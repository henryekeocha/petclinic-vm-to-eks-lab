# ------------------------------------------------------------------
# argocd-bootstrap: the LAST thing Terraform does in the cluster.
# 1. install Argo CD   2. hand it ONE root app.
# After this, Git (not Terraform) decides what runs in the cluster.
# ------------------------------------------------------------------

resource "helm_release" "argocd" {
  name             = "argocd"
  namespace        = "argocd"
  create_namespace = true
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_chart_version # pinned: same install every time
  values           = [file(var.argocd_values_file)]
}

# The root "app of apps". It points at argocd/apps in our repo,
# which creates one Argo app per service and per tool.
resource "helm_release" "root_app" {
  name       = "root-app"
  namespace  = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argocd-apps"
  version    = var.argocd_apps_chart_version

  values = [yamlencode({
    applications = {
      root = {
        namespace = "argocd"
        project   = "default"
        source = {
          repoURL        = var.repo_url        # the public repo (a fork works too)
          targetRevision = var.target_revision # branch or tag
          path           = "argocd/apps"
          helm = {
            # Facts only Terraform knows (cluster name, ALB target group...)
            # are passed down to every child app from here.
            valuesObject = var.app_values
          }
        }
        destination = { server = "https://kubernetes.default.svc", namespace = "argocd" }
        syncPolicy = {
          automated = { prune = true, selfHeal = true } # Git changes -> cluster changes, automatically
        }
      }
    }
  })]

  depends_on = [helm_release.argocd]
}
