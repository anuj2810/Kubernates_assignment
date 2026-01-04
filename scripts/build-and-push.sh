#!/bin/bash

##############################################
# Build and Push Docker Image Script
# Builds Flask application and pushes to Docker Hub
##############################################

set -e  # Exit on any error

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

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

# Get Docker Hub username
get_docker_username() {
    read -p "Enter your Docker Hub username: " DOCKER_USERNAME
    
    if [ -z "$DOCKER_USERNAME" ]; then
        print_error "Docker Hub username cannot be empty"
        exit 1
    fi
    
    export DOCKER_USERNAME
}

# Get image version
get_image_version() {
    read -p "Enter image version (default: v1.0): " IMAGE_VERSION
    
    if [ -z "$IMAGE_VERSION" ]; then
        IMAGE_VERSION="v1.0"
    fi
    
    export IMAGE_VERSION
}

# Build Docker image
build_image() {
    print_step "Building Docker image..."
    
    IMAGE_NAME="flask-mongodb-app"
    
    print_message "Building ${IMAGE_NAME}:${IMAGE_VERSION}..."
    docker build -t ${IMAGE_NAME}:${IMAGE_VERSION} .
    
    if [ $? -eq 0 ]; then
        print_message "Image built successfully ✓"
    else
        print_error "Failed to build image"
        exit 1
    fi
}

# Tag Docker image
tag_image() {
    print_step "Tagging Docker image..."
    
    IMAGE_NAME="flask-mongodb-app"
    
    # Tag with version
    docker tag ${IMAGE_NAME}:${IMAGE_VERSION} ${DOCKER_USERNAME}/${IMAGE_NAME}:${IMAGE_VERSION}
    print_message "Tagged as ${DOCKER_USERNAME}/${IMAGE_NAME}:${IMAGE_VERSION} ✓"
    
    # Tag as latest
    docker tag ${IMAGE_NAME}:${IMAGE_VERSION} ${DOCKER_USERNAME}/${IMAGE_NAME}:latest
    print_message "Tagged as ${DOCKER_USERNAME}/${IMAGE_NAME}:latest ✓"
}

# Login to Docker Hub
login_docker() {
    print_step "Logging in to Docker Hub..."
    
    docker login
    
    if [ $? -eq 0 ]; then
        print_message "Logged in successfully ✓"
    else
        print_error "Failed to login to Docker Hub"
        exit 1
    fi
}

# Push Docker image
push_image() {
    print_step "Pushing Docker image to Docker Hub..."
    
    IMAGE_NAME="flask-mongodb-app"
    
    # Push versioned image
    print_message "Pushing ${DOCKER_USERNAME}/${IMAGE_NAME}:${IMAGE_VERSION}..."
    docker push ${DOCKER_USERNAME}/${IMAGE_NAME}:${IMAGE_VERSION}
    
    # Push latest
    print_message "Pushing ${DOCKER_USERNAME}/${IMAGE_NAME}:latest..."
    docker push ${DOCKER_USERNAME}/${IMAGE_NAME}:latest
    
    print_message "Images pushed successfully ✓"
}

# Update Kubernetes manifest
update_k8s_manifest() {
    print_step "Updating Kubernetes manifest..."
    
    IMAGE_NAME="flask-mongodb-app"
    MANIFEST_FILE="k8s/flask-deployment.yaml"
    
    if [ -f "$MANIFEST_FILE" ]; then
        # Backup original file
        cp ${MANIFEST_FILE} ${MANIFEST_FILE}.backup
        
        # Update image name (macOS compatible)
        if [[ "$OSTYPE" == "darwin"* ]]; then
            # macOS
            sed -i '' "s|image:.*flask-mongodb-app.*|image: ${DOCKER_USERNAME}/${IMAGE_NAME}:${IMAGE_VERSION}|g" ${MANIFEST_FILE}
        else
            # Linux
            sed -i "s|image:.*flask-mongodb-app.*|image: ${DOCKER_USERNAME}/${IMAGE_NAME}:${IMAGE_VERSION}|g" ${MANIFEST_FILE}
        fi
        
        print_message "Updated ${MANIFEST_FILE} with new image ✓"
        print_warning "Backup saved as ${MANIFEST_FILE}.backup"
    else
        print_warning "Manifest file not found: ${MANIFEST_FILE}"
    fi
}

# Display summary
display_summary() {
    echo ""
    print_message "================================================"
    print_message "Build Summary"
    print_message "================================================"
    echo ""
    echo "Docker Hub Username: ${DOCKER_USERNAME}"
    echo "Image Version: ${IMAGE_VERSION}"
    echo ""
    echo "Images:"
    echo "  - ${DOCKER_USERNAME}/flask-mongodb-app:${IMAGE_VERSION}"
    echo "  - ${DOCKER_USERNAME}/flask-mongodb-app:latest"
    echo ""
    print_message "================================================"
    echo ""
    print_message "Next Steps:"
    echo "1. Verify image in Docker Hub: https://hub.docker.com/r/${DOCKER_USERNAME}/flask-mongodb-app"
    echo "2. Deploy to Kubernetes: ./deploy.sh"
    echo ""
}

# Main function
main() {
    echo ""
    print_message "================================================"
    print_message "Docker Build and Push Script"
    print_message "================================================"
    echo ""
    
    get_docker_username
    get_image_version
    build_image
    tag_image
    login_docker
    push_image
    update_k8s_manifest
    display_summary
    
    print_message "Build and push completed successfully! 🎉"
}

# Run main function
main
