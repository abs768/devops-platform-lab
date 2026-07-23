# platform-lab

A hands-on platform that takes a service from source to a running, observable
deployment on Kubernetes — **provisioned by Terraform, released by CI/CD, and
monitored with Prometheus and Grafana** — all on a local machine at zero cloud
cost.

Built to practice and demonstrate the core DevOps stack end to end.

## What it sets up

```
Terraform  ─▶  kind cluster (Kubernetes)  +  LocalStack (AWS S3/IAM/EC2, emulated)
Helm       ─▶  the service: Deployment, Service, Ingress, HPA, ServiceMonitor
nginx      ─▶  ingress / load balancing into the cluster
GitHub CI  ─▶  test, lint (helm + terraform), build image, push to GHCR, deploy
Prometheus ─▶  scrapes the service's /metrics
Grafana    ─▶  request rate, p95 latency, error rate, ready replicas
```

The service itself (`app/`) is a small FastAPI app instrumented with Prometheus
metrics and liveness/readiness probes — deliberately tiny, because the platform
is the point.

## Stack

| Concern | Tool |
|---|---|
| Infrastructure as code | Terraform (kind, docker, aws providers) |
| Cloud (emulated, free) | LocalStack — S3 bucket + least-privilege IAM policy |
| Container orchestration | Kubernetes (kind) |
| Packaging / releases | Helm |
| Load balancing / routing | nginx ingress |
| CI/CD | GitHub Actions to GHCR |
| Observability | Prometheus + Grafana (kube-prometheus-stack) |

## Run it

Requires `docker`, `terraform`, `kubectl`, `helm`, and `kind`.

```bash
make up      # provision, install ingress + monitoring, build, deploy, smoke-test
# add: 127.0.0.1 platform-lab.localhost  to /etc/hosts
curl http://platform-lab.localhost/healthz
make down    # tear it all down
```

See [`docs/RUNBOOK.md`](docs/RUNBOOK.md) for deploy, rollback, scaling, and
incident-triage procedures.

## Layout

```
app/                    instrumented FastAPI service + Dockerfile + tests
terraform/              kind cluster + LocalStack + S3/IAM (versions/main/vars/outputs)
helm/app/               Helm chart: deployment, service, ingress, hpa, servicemonitor
observability/grafana/  Grafana dashboard JSON
.github/workflows/      test, lint, build/push, deploy pipeline
docs/RUNBOOK.md         operational runbook
Makefile                one-command bootstrap
```
