# module: alb-cutover

**Status:** built. **Phase(s):** 1,7

THE cutover dial: public ALB, listener with weighted forward to two target groups (legacy-vm, k8s-pods). `k8s_weight` 0..100 is the only thing that changes during traffic shifting and rollback.

**Files:** main.tf (aws_lb, aws_lb_listener with weighted forward), variables.tf, outputs.tf
