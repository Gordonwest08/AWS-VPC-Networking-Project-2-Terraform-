locals {
  common_tags = {
    Project     = "prod"
    Environment = "var.environment"
    ManagedBy   = "Terraform"
  }
}