
############################
# Outputs
############################

output "instance_id" {
  value = aws_instance.test.id
}

output "instance_public_ip" {
  value = aws_instance.test.public_ip
}

output "ssm_start_session_command" {
  value = "aws ssm start-session --target ${aws_instance.test.id} --region ${var.aws_region}"
}

output "firewall_endpoint_id" {
  value = local.firewall_endpoint_id
}

output "allow_domains" {
  value = var.allow_domains
}

