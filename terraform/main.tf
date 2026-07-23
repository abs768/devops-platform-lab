# ── Local Kubernetes cluster (kind) ───────────────────────────────────────────
# Provisions a throwaway single-control-plane cluster with a worker node,
# exposing ports 80/443 on the host so an ingress controller can serve traffic.
resource "kind_cluster" "this" {
  name           = var.cluster_name
  wait_for_ready = true

  kind_config {
    kind        = "Cluster"
    api_version = "kind.x-k8s.io/v1alpha4"

    node {
      role = "control-plane"

      # Let the nginx ingress controller bind host ports 80/443.
      kubeadm_config_patches = [
        "kind: InitConfiguration\nnodeRegistration:\n  kubeletExtraArgs:\n    node-labels: \"ingress-ready=true\"\n"
      ]
      extra_port_mappings {
        container_port = 80
        host_port      = 80
      }
      extra_port_mappings {
        container_port = 443
        host_port      = 443
      }
    }

    node {
      role = "worker"
    }
  }
}

# ── LocalStack: emulate the AWS control plane locally, for free ───────────────
resource "docker_image" "localstack" {
  name = "localstack/localstack:3"
}

resource "docker_container" "localstack" {
  name  = "localstack"
  image = docker_image.localstack.image_id

  ports {
    internal = 4566
    external = 4566
  }
  env = ["SERVICES=s3,iam,ec2", "DEBUG=0"]
}

# ── AWS resources, created against LocalStack (not real AWS) ──────────────────
# The provider is pointed at LocalStack, so `terraform apply` exercises the real
# AWS APIs (S3, IAM) with no account and no cost.
provider "aws" {
  region                      = "us-east-1"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  endpoints {
    s3  = var.localstack_endpoint
    iam = var.localstack_endpoint
    ec2 = var.localstack_endpoint
  }
}

resource "aws_s3_bucket" "artifacts" {
  bucket     = var.artifacts_bucket
  depends_on = [docker_container.localstack]
}

# A least-privilege IAM policy the CI role would use to read/write artifacts.
resource "aws_iam_policy" "artifacts_rw" {
  name        = "platform-lab-artifacts-rw"
  description = "Read/write access to the build-artifacts bucket"
  depends_on  = [docker_container.localstack]

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:GetObject", "s3:PutObject", "s3:ListBucket"]
      Resource = [
        "arn:aws:s3:::${var.artifacts_bucket}",
        "arn:aws:s3:::${var.artifacts_bucket}/*",
      ]
    }]
  })
}
