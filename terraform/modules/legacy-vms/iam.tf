# The VMs' "badge": what they are allowed to do in AWS.

resource "aws_iam_role" "vm" {
  name = "${var.name}-legacy-vm"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# Lets us open a shell with SSM Session Manager: no SSH keys, no open ports.
resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.vm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Read the jars from S3 and the DB settings from Parameter Store. Nothing else.
resource "aws_iam_role_policy" "artifacts_and_params" {
  name = "read-artifacts-and-params"
  role = aws_iam_role.vm.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:ListBucket"]
        Resource = ["arn:aws:s3:::${var.artifacts_bucket}", "arn:aws:s3:::${var.artifacts_bucket}/*"]
      },
      {
        Effect   = "Allow"
        Action   = ["ssm:GetParameter", "ssm:GetParameters", "ssm:GetParametersByPath"]
        Resource = "${var.ssm_parameter_arn_prefix}/*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "vm" {
  name = "${var.name}-legacy-vm"
  role = aws_iam_role.vm.name
}
