@echo off
REM ############################################
REM Complete Deployment Script for Flask-MongoDB on Kubernetes (Windows)
REM This script automates the entire deployment process
REM ############################################

echo.
echo ================================================
echo Flask-MongoDB Kubernetes Deployment Script
echo ================================================
echo.

REM Check prerequisites
echo [STEP] Checking prerequisites...

where kubectl >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] kubectl is not installed. Please install it first.
    exit /b 1
)

where minikube >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] minikube is not installed. Please install it first.
    exit /b 1
)

where docker >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] docker is not installed. Please install it first.
    exit /b 1
)

echo [INFO] All prerequisites are installed
echo.

REM Start Minikube
echo [STEP] Starting Minikube...
minikube status | findstr /C:"Running" >nul
if %ERRORLEVEL% EQU 0 (
    echo [INFO] Minikube is already running
) else (
    echo [INFO] Starting Minikube cluster...
    minikube start --cpus=4 --memory=4096
    echo [INFO] Minikube started successfully
)
echo.

REM Enable metrics-server
echo [STEP] Enabling metrics-server addon...
minikube addons enable metrics-server
echo [INFO] Waiting for metrics-server to be ready...
kubectl wait --for=condition=available --timeout=120s deployment/metrics-server -n kube-system
echo [INFO] metrics-server is ready
echo.

REM Deploy MongoDB
echo [STEP] Deploying MongoDB...
echo [INFO] Creating MongoDB secret...
kubectl apply -f k8s/mongodb-secret.yaml

echo [INFO] Creating storage resources...
kubectl apply -f k8s/mongodb-pv.yaml
kubectl apply -f k8s/mongodb-pvc.yaml

echo [INFO] Deploying MongoDB StatefulSet...
kubectl apply -f k8s/mongodb-statefulset.yaml

echo [INFO] Creating MongoDB service...
kubectl apply -f k8s/mongodb-service.yaml

echo [INFO] Waiting for MongoDB to be ready (this may take a few minutes)...
kubectl wait --for=condition=ready pod -l app=mongodb --timeout=300s
echo [INFO] MongoDB deployed successfully
echo.

REM Deploy Flask application
echo [STEP] Deploying Flask application...
echo [WARNING] Make sure you have updated the image name in k8s/flask-deployment.yaml
echo [WARNING] Current image should be: yourusername/flask-mongodb-app:latest
set /p CONFIRM="Have you updated the image name? (y/n): "
if /i not "%CONFIRM%"=="y" (
    echo [ERROR] Please update the image name in k8s/flask-deployment.yaml and run again
    exit /b 1
)

echo [INFO] Creating Flask ConfigMap...
kubectl apply -f k8s/flask-configmap.yaml

echo [INFO] Deploying Flask application...
kubectl apply -f k8s/flask-deployment.yaml

echo [INFO] Creating Flask service...
kubectl apply -f k8s/flask-service.yaml

echo [INFO] Waiting for Flask pods to be ready...
kubectl wait --for=condition=ready pod -l app=flask-app --timeout=300s
echo [INFO] Flask application deployed successfully
echo.

REM Deploy HPA
echo [STEP] Deploying Horizontal Pod Autoscaler...
kubectl apply -f k8s/flask-hpa.yaml
echo [INFO] HPA deployed successfully
echo.

REM Display status
echo [STEP] Deployment Status
echo.
echo [INFO] Pods:
kubectl get pods
echo.

echo [INFO] Services:
kubectl get svc
echo.

echo [INFO] HPA:
kubectl get hpa
echo.

echo [INFO] PV and PVC:
kubectl get pv,pvc
echo.

REM Get access URL
echo [STEP] Getting access URL...
echo.
echo ================================================
echo Flask application is accessible via:
minikube service flask-service --url
echo ================================================
echo.

echo [INFO] Test endpoints:
echo   - Welcome: curl http://FLASK_URL/
echo   - Health: curl http://FLASK_URL/health
echo   - Insert data: curl -X POST http://FLASK_URL/data -H "Content-Type: application/json" -d "{\"name\":\"test\"}"
echo   - Get data: curl http://FLASK_URL/data
echo.

echo ================================================
echo Deployment completed successfully!
echo ================================================
echo.
pause
