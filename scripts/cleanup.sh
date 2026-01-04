#!/bin/bash

##############################################
# Cleanup Script - Removes all Kubernetes resources
##############################################

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_message() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

echo ""
print_warning "This will delete all deployed resources!"
read -p "Are you sure? (y/n) " -n 1 -r
echo

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_message "Cleanup cancelled"
    exit 0
fi

print_message "Deleting Kubernetes resources..."

# Delete in reverse order
kubectl delete -f k8s/flask-hpa.yaml --ignore-not-found
kubectl delete -f k8s/flask-service.yaml --ignore-not-found
kubectl delete -f k8s/flask-deployment.yaml --ignore-not-found
kubectl delete -f k8s/flask-configmap.yaml --ignore-not-found
kubectl delete -f k8s/mongodb-service.yaml --ignore-not-found
kubectl delete -f k8s/mongodb-statefulset.yaml --ignore-not-found
kubectl delete -f k8s/mongodb-pvc.yaml --ignore-not-found
kubectl delete -f k8s/mongodb-pv.yaml --ignore-not-found
kubectl delete -f k8s/mongodb-secret.yaml --ignore-not-found

print_message "All resources deleted successfully ✓"

read -p "Do you want to stop Minikube? (y/n) " -n 1 -r
echo

if [[ $REPLY =~ ^[Yy]$ ]]; then
    print_message "Stopping Minikube..."
    minikube stop
    print_message "Minikube stopped ✓"
fi

echo ""
print_message "Cleanup completed!"
