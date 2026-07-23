# Runbook — platform-lab-service

Operational procedures for the sample service running on the local Kubernetes
platform. Written the way an on-call engineer would use it.

## Deploy a new version

```bash
docker build -t platform-lab-service:$(git rev-parse --short HEAD) app
kind load docker-image platform-lab-service:$(git rev-parse --short HEAD) --name platform-lab
helm upgrade --install platform-lab helm/app --set image.tag=$(git rev-parse --short HEAD)
kubectl rollout status deploy/platform-lab-service
```

## Roll back a bad release

```bash
helm history platform-lab                 # find the last good revision
helm rollback platform-lab <REVISION>     # roll back
kubectl rollout status deploy/platform-lab-service
```

## Scale

Autoscaling is on (HPA, CPU target 70%). To inspect or override:

```bash
kubectl get hpa platform-lab-service
kubectl scale deploy/platform-lab-service --replicas=4   # manual override
```

## Triage: service returning 5xx

1. Check pods and recent restarts:
   ```bash
   kubectl get pods -l app.kubernetes.io/name=platform-lab-service
   kubectl describe pod <pod>
   ```
2. Tail logs:
   ```bash
   kubectl logs -l app.kubernetes.io/name=platform-lab-service --tail=100 -f
   ```
3. Check the Grafana "Error rate" and "p95 latency" panels (dashboard in
   `observability/grafana/`) to see whether it is all pods or one, and when it
   started.
4. If a bad deploy, roll back (above). If resource pressure, check the HPA and
   node capacity.

## Triage: ingress not routing

```bash
kubectl -n ingress-nginx get pods
kubectl get ingress platform-lab-service
curl -H "Host: platform-lab.localhost" http://localhost/healthz
```
Confirm `127.0.0.1 platform-lab.localhost` is in `/etc/hosts`.

## Access dashboards

```bash
kubectl -n monitoring port-forward svc/kube-prometheus-stack-grafana 3000:80
# Grafana at http://localhost:3000  (import observability/grafana/service-dashboard.json)
```

## Tear down

```bash
make down    # terraform destroy: removes the cluster and LocalStack
```
