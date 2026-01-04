#!/bin/bash

##############################################
# Complete Deployment Script for Flask-MongoDB on Kubernetes
# This script automates the entire deployment process
##############################################

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored messages
print_message() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# Check prerequisites
check_prerequisites() {
    print_step "Checking prerequisites..."
    
    # Check if kubectl is installed
    if ! command -v kubectl &> /dev/null; then
        print_error "kubectl is not installed. Please install it first."
        exit 1
    fi
    
    # Check if minikube is installed
    if ! command -v minikube &> /dev/null; then
        print_error "minikube is not installed. Please install it first."
        exit 1
    fi
    
    # Check if docker is installed
    if ! command -v docker &> /dev/null; then
        print_error "docker is not installed. Please install it first."
        exit 1
    fi
    
    print_message "All prerequisites are installed ✓"
}

# Start Minikube
start_minikube() {
    print_step "Starting Minikube..."
    
    if minikube status | grep -q "Running"; then
        print_message "Minikube is already running ✓"
    else
        print_message "Starting Minikube cluster..."
        minikube start --cpus=4 --memory=4096
        print_message "Minikube started successfully ✓"
    fi
}

# Enable metrics-server
enable_metrics_server() {
    print_step "Enabling metrics-server addon..."
    
    if minikube addons list | grep -q "metrics-server.*enabled"; then
        print_message "metrics-server is already enabled ✓"
    else
        minikube addons enable metrics-server
        print_message "metrics-server enabled ✓"
    fi
    
    # Wait for metrics-server to be ready
    print_message "Waiting for metrics-server to be ready..."
    kubectl wait --for=condition=available --timeout=120s deployment/metrics-server -n kube-system
    print_message "metrics-server is ready ✓"
}

# Deploy MongoDB
deploy_mongodb() {
    print_step "Deploying MongoDB..."
    
    # Apply MongoDB resources
    print_message "Creating MongoDB secret..."
    kubectl apply -f k8s/mongodb-secret.yaml
    
    print_message "Creating storage resources..."
    kubectl apply -f k8s/mongodb-pv.yaml
    kubectl apply -f k8s/mongodb-pvc.yaml
    
    print_message "Deploying MongoDB StatefulSet..."
    kubectl apply -f k8s/mongodb-statefulset.yaml
    
    print_message "Creating MongoDB service..."
    kubectl apply -f k8s/mongodb-service.yaml
    
    # Wait for MongoDB to be ready
    print_message "Waiting for MongoDB to be ready (this may take a few minutes)..."
    kubectl wait --for=condition=ready pod -l app=mongodb --timeout=300s
    
    print_message "MongoDB deployed successfully ✓"
}

# Deploy Flask application
deploy_flask() {
    print_step "Deploying Flask application..."
    
    # Check if image needs to be updated
    print_warning "Make sure you have updated the image name in k8s/flask-deployment.yaml"
    print_warning "Current image should be: yourusername/flask-mongodb-app:latest"
    read -p "Have you updated the image name? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_error "Please update the image name in k8s/flask-deployment.yaml and run again"
        exit 1
    fi
    
    # Apply Flask resources
    print_message "Creating Flask ConfigMap..."
    kubectl apply -f k8s/flask-configmap.yaml
    
    print_message "Deploying Flask application..."
    kubectl apply -f k8s/flask-deployment.yaml
    
    print_message "Creating Flask service..."
    kubectl apply -f k8s/flask-service.yaml
    
    # Wait for Flask to be ready
    print_message "Waiting for Flask pods to be ready..."
    kubectl wait --for=condition=ready pod -l app=flask-app --timeout=300s
    
    print_message "Flask application deployed successfully ✓"
}

# Deploy HPA
deploy_hpa() {
    print_step "Deploying Horizontal Pod Autoscaler..."
    
    kubectl apply -f k8s/flask-hpa.yaml
    
    print_message "HPA deployed successfully ✓"
}

# Display status
display_status() {
    print_step "Deployment Status"
    echo ""
    
    print_message "Pods:"
    kubectl get pods
    echo ""
    
    print_message "Services:"
    kubectl get svc
    echo ""
    
    print_message "HPA:"
    kubectl get hpa
    echo ""
    
    print_message "PV and PVC:"
    kubectl get pv,pvc
    echo ""
}

# Get access URL
get_access_url() {
    print_step "Getting access URL..."
    
    FLASK_URL=$(minikube service flask-service --url)
    
    echo ""
    print_message "================================================"
    print_message "Flask application is accessible at:"
    echo -e "${GREEN}${FLASK_URL}${NC}"
    print_message "================================================"
    echo ""
    
    print_message "Test endpoints:"
    echo "  - Welcome: curl ${FLASK_URL}/"
    echo "  - Health: curl ${FLASK_URL}/health"
    echo "  - Insert data: curl -X POST ${FLASK_URL}/data -H 'Content-Type: application/json' -d '{\"name\":\"test\"}'"
    echo "  - Get data: curl ${FLASK_URL}/data"
    echo ""
}

# Main deployment flow
main() {
    echo ""
    print_message "================================================"
    print_message "Flask-MongoDB Kubernetes Deployment Script"
    print_message "================================================"
    echo ""
    
    check_prerequisites
    start_minikube
    enable_metrics_server
    deploy_mongodb
    deploy_flask
    deploy_hpa
    display_status
    get_access_url
    
    print_message "================================================"
    print_message "Deployment completed successfully! 🎉"
    print_message "================================================"
}

# Run main function
main
