# outputs.tf: what Terraform prints at the end. Part 5 copies these into GitHub.
# Read one later with: terraform output -raw <name>

output "region" {
  value = var.region
}

output "site_url" {
  description = "Open this in your browser"
  value       = "http://${aws_instance.web.public_ip}" # the server's public address
}

output "instance_id" {
  description = "The server's ID (the pipeline sends commands to it)"
  value       = aws_instance.web.id # e.g. i-0abc123def4567890
}

output "ecr_repository_url" {
  description = "Where images are pushed and pulled"
  value       = aws_ecr_repository.app.repository_url
}

output "deploy_role_arn" {
  description = "The role GitHub Actions takes on"
  value       = aws_iam_role.deploy.arn
}
