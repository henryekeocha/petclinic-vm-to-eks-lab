# module: eks

**Status:** built. **Phase(s):** 4

Hand-written (not community module) so viewers see every piece: cluster, access entries, managed node group, launch template, add-ons.

**Files:** main.tf, iam.tf, nodegroup.tf, addons.tf, access.tf, variables.tf, outputs.tf. Add-ons: vpc-cni, kube-proxy, eks-pod-identity-agent, coredns (`bootstrap_self_managed_addons = false`).
