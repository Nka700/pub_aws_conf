
############################
# Outputs
############################

output "instance_id" {
  value = module.infrastructure.instance_id
}

output "instance_public_ip" {
  value = module.infrastructure.instance_public_ip
}

output "ssm_start_session_command" {
  value = module.infrastructure.ssm_start_session_command
}

output "firewall_endpoint_id" {
  value = module.infrastructure.firewall_endpoint_id
}

output "allow_domains" {
  value = module.infrastructure.allow_domains
}

