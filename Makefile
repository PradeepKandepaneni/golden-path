IMAGE ?= golden-path:local
CLUSTER ?= golden-path

.PHONY: help run test image kind-up load deploy smoke up down clean

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN{FS=":.*?## "}{printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}'

run: ## Run the service locally (no container, no cluster)
	go run .

test: ## Run unit tests
	go test ./... -v

image: ## Build the container image
	docker build -t $(IMAGE) --build-arg VERSION=$$(git rev-parse --short HEAD 2>/dev/null || echo local) .

kind-up: ## Create the local kind cluster
	kind create cluster --config kind/kind-config.yaml

load: ## Load the local image into kind (no registry needed)
	kind load docker-image $(IMAGE) --name $(CLUSTER)

deploy: ## Apply manifests + local NodePort, wait for rollout
	kubectl apply -f k8s/
	kubectl apply -f kind/nodeport.yaml
	kubectl rollout status deployment/golden-path --timeout=90s

smoke: ## Hit the running service
	@echo "GET localhost:8080/ ->"; curl -s --max-time 5 localhost:8080/ ; echo

up: kind-up image load deploy smoke ## Zero-to-running: the whole golden path in one command

down: ## Delete the kind cluster
	kind delete cluster --name $(CLUSTER)

clean: down ## Alias for down
