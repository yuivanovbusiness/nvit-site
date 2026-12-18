# variables.tf: the settings of this project.
# A variable with a default may be changed in terraform.tfvars;
# a variable without a default MUST be given there.

variable "region" {
  description = "AWS region for everything"
  type        = string      # text
  default     = "us-east-1" # N. Virginia
}

variable "project" {
  description = "Name used for every resource"
  type        = string
  default     = "nvit-site" # resources become nvit-site-vpc, nvit-site-web, ...
}

variable "instance_type" {
  description = "Size of the server"
  type        = string
  default     = "t3.micro" # 2 vCPUs, 1 GB memory: plenty for a static site
}

variable "github_owner" {
  description = "Your GitHub user name"
  type        = string # no default: you give it in terraform.tfvars
}

variable "github_repo" {
  description = "Your repository name"
  type        = string
  default     = "nvit-site"
}

variable "create_oidc_provider" {
  description = "false if this AWS account already trusts GitHub (CDOPS 103)"
  type        = bool # true or false
  default     = true
}
