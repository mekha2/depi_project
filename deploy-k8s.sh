#!/bin/bash
set -e

if command -v minikube >/dev/null 2>&1 && minikube status >/dev/null 2>&1; then
    echo "1. Enabling metrics-server and building image inside Minikube..."
    minikube addons enable metrics-server
    eval $(minikube docker-env -u)
    docker build -t depi_project-traffic-app:latest ./app && minikube image load depi_project-traffic-app:latest
else
    echo "1. Building local Docker image (non-Minikube cluster)..."
    docker build -t depi_project-traffic-app:latest ./app && minikube image load depi_project-traffic-app:latest
fi

echo "2. Applying Kubernetes Secret..."
if [ -f k8s/secret.yaml ]; then
    kubectl apply -f k8s/secret.yaml
else
    kubectl apply -f k8s/secret.yaml.example
fi

echo "3. Deploying application manifests..."
kubectl apply -f k8s/

echo "4. Waiting for rollout..."
kubectl rollout status deployment/traffic-app-deployment --timeout=90s

echo "Done! Checking pods, service, and HPA..."
kubectl get pods,svc,hpa
