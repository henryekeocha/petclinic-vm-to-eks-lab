# module: argocd-bootstrap

**Status:** built. **Phase(s):** 5

Installs Argo CD via Helm and creates the single root Application through the `argocd-apps` chart (no kubernetes provider needed); after that, Git is the source of truth.

**Files:** main.tf, variables.tf, outputs.tf
