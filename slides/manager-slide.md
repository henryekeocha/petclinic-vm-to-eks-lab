# Manager slide: "Moving PetClinic off VMs: all at once, safely"

One slide, four quadrants. Render full screen (shot 8.04). Numbers come from `COST_ESTIMATE.md` and the phase 7 demo.

---

## Moving PetClinic off VMs: all at once, safely

| **1. Everything moves in one move** | **2. Risk: data first** |
|---|---|
| All 8 services move together, not one per quarter. Partial moves mean months of two platforms, two runbooks, and cross-platform calls. | The only real state is the database, so it moved **first**, to managed RDS, before any traffic. |
| **Argo CD "app of apps":** one root app in Git creates every service. Start order is enforced (config → discovery → the rest). One sync, one review. | Old VMs and new pods read the **same** DB address from **one** SSM parameter. No split data, no sync jobs. |
| Same jars, no code changes. Everything is code: Terraform for AWS, Git for the cluster. | Fixed on the way: plain-text DB password (now generated, in SSM), hard-coded hosts (now Kubernetes Services), single DB VM (now RDS). |
| **3. Rollback: one dial** | **4. Cost** |
| Traffic moves by load-balancer weight: **0 → 10 → 50 → 100%**, watching errors at each step. | Lab, end to end (4 recording sessions, torn down after each): **≈ $18 expected** (range $8–$41; plan $22 with 20% contingency). |
| Rollback = set the dial to 0. **About 30 seconds. No data loss** (shared DB). **Tested live** with a deliberately broken release. | Lab target stack: **≈ $0.38/hour** (EKS + 2 nodes + NAT + ALB + small RDS). |
| Old VMs are powered off, not deleted, for 24 h. | *Illustrative only:* that lab-sized stack left on 24/7 ≈ $280/month at list price. A production build (multi-AZ DB, more nodes, backups, TLS, logs) costs several times more and must be sized from real usage. The migration-only cost is the **overlap** while both platforms run; the dial keeps that to days. |

**Ask:** approve the pattern (DB first, shared config, weighted cutover, tested rollback) as the default for the next VM-to-Kubernetes move.

---

## Speaker notes (Henry)

Here's the one slide I'd show my manager.

Top left. We moved all eight services at once. That sounds scary, but the slow way is riskier than it looks. You run two platforms for months, and half your calls cross between them. With Argo CD's app of apps, one root app in Git creates every service, in the right order. So "all at once" is one change that you can review.

Top right. The real risk in a migration is the data. So we moved the database first, to RDS, before a single user hit Kubernetes. Then both the old VMs and the new pods read the database address from one setting in SSM. One database, so there's nothing to split and nothing to sync back. We also fixed three things from the assessment on the way.

Bottom left. Rollback is one number. We moved traffic ten percent, then fifty, then a hundred. And we broke it on purpose at fifty and set the dial back to zero. About thirty seconds, no lost data. You saw it happen.

Bottom right. The whole lab cost about eighteen dollars. The full target stack runs about thirty-eight cents an hour. Please don't read that as a production budget. A real setup is bigger, and you'd size it from real traffic. What I'd point out is the overlap. Running two platforms side by side is the migration tax, and the dial lets you keep that to days, not months.

My ask: let's make this pattern our default. Data first. Shared config. A dial. And a rollback we've actually tested.
