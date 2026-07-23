# One-command bootstrap of the whole platform on a local machine.
# Requires: docker, terraform, kubectl, helm, kind.

CLUSTER := platform-lab
IMAGE   := platform-lab-service:dev

.PHONY: up infra ingress monitoring build load deploy smoke down

up: infra ingress monitoring build load deploy smoke ## full bootstrap

infra: ## provision the kind cluster + LocalStack + AWS resources
	cd terraform && terraform init && terraform apply -auto-approve

ingress: ## install the nginx ingress controller
	kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
	kubectl -n ingress-nginx wait --for=condition=ready pod \
		--selector=app.kubernetes.io/component=controller --timeout=180s

monitoring: ## install kube-prometheus-stack (Prometheus + Grafana)
	helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
	helm repo update
	helm upgrade --install kube-prometheus-stack \
		prometheus-community/kube-prometheus-stack \
		--namespace monitoring --create-namespace --wait

build: ## build the service image
	docker build -t $(IMAGE) app

load: ## load the local image into the kind cluster
	kind load docker-image $(IMAGE) --name $(CLUSTER)

deploy: ## deploy the service via Helm
	helm upgrade --install platform-lab helm/app \
		--set image.repository=platform-lab-service \
		--set image.tag=dev

smoke: ## verify the service answers through the ingress
	@echo "add '127.0.0.1 platform-lab.localhost' to /etc/hosts, then:"
	@echo "  curl http://platform-lab.localhost/healthz"

down: ## tear everything down
	cd terraform && terraform destroy -auto-approve
