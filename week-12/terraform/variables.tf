variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Capstone resource name prefix"
  type        = string
  default     = "propertylite-capstone"
}

variable "vpc_cidr" {
  description = "VPC CIDR block"
  type        = string
  default     = "10.1.0.0/16"
}

variable "availability_zones" {
  description = "Availability zones"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "container_port" {
  description = "PropertyLite application port"
  type        = number
  default     = 8080
}

variable "image_tag" {
  description = "Immutable container image tag"
  type        = string
  default     = "bootstrap-v1"
}

variable "blue_desired_count" {
  description = "Number of Blue ECS tasks"
  type        = number
  default     = 0
}

variable "green_desired_count" {
  description = "Number of Green ECS tasks"
  type        = number
  default     = 0
}

variable "alert_email" {
  description = "Email address for CloudWatch alarm notifications"
  type        = string
}
