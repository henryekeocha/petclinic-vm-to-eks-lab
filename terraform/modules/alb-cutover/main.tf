# ------------------------------------------------------------------
# alb-cutover: THE dial for the migration.
# One load balancer, two target groups:
#   legacy-vm  -> the old nginx VM
#   k8s-pods   -> the api-gateway pods in EKS
# var.k8s_weight (0..100) decides how much traffic goes to Kubernetes.
# ------------------------------------------------------------------

resource "aws_security_group" "alb" {
  name        = "${var.name}-alb"
  description = "Who may talk to the load balancer"
  vpc_id      = var.vpc_id
  tags        = { Name = "${var.name}-alb" }
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  for_each          = toset(var.allowed_cidrs)
  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = each.value # who may visit (default: everyone)
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "to_vpc" {
  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = var.vpc_cidr # the ALB may only call things inside our VPC
  ip_protocol       = "-1"
}

resource "aws_lb" "this" {
  name               = "${var.name}-alb"
  load_balancer_type = "application"
  internal           = false # internet-facing
  subnets            = var.public_subnet_ids
  security_groups    = [aws_security_group.alb.id]
}

# Target group #1: the OLD world. Targets are VMs (instances).
resource "aws_lb_target_group" "legacy" {
  name                 = "${var.name}-legacy-vm"
  port                 = 80
  protocol             = "HTTP"
  target_type          = "instance"
  vpc_id               = var.vpc_id
  deregistration_delay = 15 # finish old requests for 15 s, then let go

  health_check {
    path    = "/actuator/health" # nginx passes this to the api-gateway
    matcher = "200"
  }
}

resource "aws_lb_target_group_attachment" "web" {
  count            = var.attach_legacy ? 1 : 0 # no VM after decommission
  target_group_arn = aws_lb_target_group.legacy.arn
  target_id        = var.web_instance_id
  port             = 80
}

# Target group #2: the NEW world. Targets are pod IPs.
# Kubernetes fills it in later (TargetGroupBinding in the Helm chart).
resource "aws_lb_target_group" "k8s" {
  name                 = "${var.name}-k8s-pods"
  port                 = 8080
  protocol             = "HTTP"
  target_type          = "ip"
  vpc_id               = var.vpc_id
  deregistration_delay = 15

  health_check {
    path    = "/actuator/health"
    matcher = "200"
  }
}

# The listener is where the traffic split happens.
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "forward"

    forward {
      target_group {
        arn    = aws_lb_target_group.legacy.arn
        weight = 100 - var.k8s_weight # the old world gets the rest
      }

      target_group {
        arn    = aws_lb_target_group.k8s.arn
        weight = var.k8s_weight # 0 = all VMs, 100 = all Kubernetes
      }

      stickiness {
        enabled  = false # every request rolls the dice again
        duration = 60
      }
    }
  }
}
