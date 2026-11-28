# One private image repository per service.

locals {
  services = [
    "config-server", "discovery-server", "api-gateway", "admin-server",
    "customers-service", "vets-service", "visits-service", "genai-service",
  ]
}

resource "aws_ecr_repository" "svc" {
  for_each             = toset(local.services)
  name                 = "${var.name}/${each.value}" # e.g. petclinic/customers-service
  image_tag_mutability = "MUTABLE"                   # lets us move the "lab" tag
  force_delete         = true                        # teardown may delete repos that still hold images

  image_scanning_configuration {
    scan_on_push = true # free basic vulnerability scan
  }
}

# Keep only the newest 3 images per repo: storage costs money.
resource "aws_ecr_lifecycle_policy" "keep_3" {
  for_each   = aws_ecr_repository.svc
  repository = each.value.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "keep last 3 images"
      selection    = { tagStatus = "any", countType = "imageCountMoreThan", countNumber = 3 }
      action       = { type = "expire" }
    }]
  })
}
