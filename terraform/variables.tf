variable "cluster_name" {
  description = "Name of the local kind cluster"
  type        = string
  default     = "platform-lab"
}

variable "localstack_endpoint" {
  description = "Endpoint where LocalStack emulates the AWS APIs"
  type        = string
  default     = "http://localhost:4566"
}

variable "artifacts_bucket" {
  description = "S3 bucket (emulated by LocalStack) for build artifacts"
  type        = string
  default     = "platform-lab-artifacts"
}
