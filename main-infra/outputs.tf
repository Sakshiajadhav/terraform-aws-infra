# Expose VPC ID so Phase 4 can reference it
output "vpc_id" {
  value = aws_vpc.main.id
}

# Expose public subnet IDs so ALB and EC2 can use them
output "public_subnet_ids" {
  value = [aws_subnet.public_1.id, aws_subnet.public_2.id]
}

# Expose ALB security group ID for Phase 4
output "alb_security_group_id" {
  value = aws_security_group.alb_sg.id
}

# Expose EC2 security group ID for Phase 4
output "ec2_security_group_id" {
  value = aws_security_group.ec2_sg.id
}
