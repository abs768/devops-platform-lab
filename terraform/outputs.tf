output "cluster_name" {
  description = "kind cluster name"
  value       = kind_cluster.this.name
}

output "kubeconfig_path" {
  description = "Path to the generated kubeconfig for kubectl/helm"
  value       = kind_cluster.this.kubeconfig_path
}

output "artifacts_bucket" {
  description = "LocalStack S3 bucket for build artifacts"
  value       = aws_s3_bucket.artifacts.bucket
}

output "localstack_endpoint" {
  description = "AWS API endpoint served by LocalStack"
  value       = var.localstack_endpoint
}
