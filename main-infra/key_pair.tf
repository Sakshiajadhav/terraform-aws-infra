# Register our public key with AWS so we can SSH into EC2 instances
resource "aws_key_pair" "main" {
  key_name   = "${var.project_name}-key"
  public_key = file("~/.ssh/terraform-aws-infra-key.pub")
}
