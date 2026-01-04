@echo off
REM ############################################
REM Cleanup Script - Removes all Kubernetes resources (Windows)
REM ############################################

echo.
echo [WARNING] This will delete all deployed resources!
set /p CONFIRM="Are you sure? (y/n): "

if /i not "%CONFIRM%"=="y" (
    echo [INFO] Cleanup cancelled
    exit /b 0
)

echo.
echo [INFO] Deleting Kubernetes resources...

kubectl delete -f k8s/flask-hpa.yaml --ignore-not-found
kubectl delete -f k8s/flask-service.yaml --ignore-not-found
kubectl delete -f k8s/flask-deployment.yaml --ignore-not-found
kubectl delete -f k8s/flask-configmap.yaml --ignore-not-found
kubectl delete -f k8s/mongodb-service.yaml --ignore-not-found
kubectl delete -f k8s/mongodb-statefulset.yaml --ignore-not-found
kubectl delete -f k8s/mongodb-pvc.yaml --ignore-not-found
kubectl delete -f k8s/mongodb-pv.yaml --ignore-not-found
kubectl delete -f k8s/mongodb-secret.yaml --ignore-not-found

echo [INFO] All resources deleted successfully
echo.

set /p STOP_MINIKUBE="Do you want to stop Minikube? (y/n): "

if /i "%STOP_MINIKUBE%"=="y" (
    echo [INFO] Stopping Minikube...
    minikube stop
    echo [INFO] Minikube stopped
)

echo.
echo [INFO] Cleanup completed!
pause
