@echo off
REM ############################################
REM Build and Push Docker Image Script (Windows)
REM Builds Flask application and pushes to Docker Hub
REM ############################################

echo.
echo ================================================
echo Docker Build and Push Script
echo ================================================
echo.

REM Get Docker Hub username
set /p DOCKER_USERNAME="Enter your Docker Hub username: "
if "%DOCKER_USERNAME%"=="" (
    echo [ERROR] Docker Hub username cannot be empty
    exit /b 1
)

REM Get image version
set /p IMAGE_VERSION="Enter image version (default: v1.0): "
if "%IMAGE_VERSION%"=="" (
    set IMAGE_VERSION=v1.0
)

set IMAGE_NAME=flask-mongodb-app

REM Build Docker image
echo.
echo [STEP] Building Docker image...
echo [INFO] Building %IMAGE_NAME%:%IMAGE_VERSION%...
docker build -t %IMAGE_NAME%:%IMAGE_VERSION% .

if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Failed to build image
    exit /b 1
)

echo [INFO] Image built successfully
echo.

REM Tag Docker image
echo [STEP] Tagging Docker image...
docker tag %IMAGE_NAME%:%IMAGE_VERSION% %DOCKER_USERNAME%/%IMAGE_NAME%:%IMAGE_VERSION%
echo [INFO] Tagged as %DOCKER_USERNAME%/%IMAGE_NAME%:%IMAGE_VERSION%

docker tag %IMAGE_NAME%:%IMAGE_VERSION% %DOCKER_USERNAME%/%IMAGE_NAME%:latest
echo [INFO] Tagged as %DOCKER_USERNAME%/%IMAGE_NAME%:latest
echo.

REM Login to Docker Hub
echo [STEP] Logging in to Docker Hub...
docker login

if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Failed to login to Docker Hub
    exit /b 1
)

echo [INFO] Logged in successfully
echo.

REM Push Docker image
echo [STEP] Pushing Docker image to Docker Hub...
echo [INFO] Pushing %DOCKER_USERNAME%/%IMAGE_NAME%:%IMAGE_VERSION%...
docker push %DOCKER_USERNAME%/%IMAGE_NAME%:%IMAGE_VERSION%

echo [INFO] Pushing %DOCKER_USERNAME%/%IMAGE_NAME%:latest...
docker push %DOCKER_USERNAME%/%IMAGE_NAME%:latest

echo [INFO] Images pushed successfully
echo.

REM Update Kubernetes manifest
echo [STEP] Updating Kubernetes manifest...
set MANIFEST_FILE=k8s\flask-deployment.yaml

if exist "%MANIFEST_FILE%" (
    echo [INFO] Creating backup of %MANIFEST_FILE%...
    copy "%MANIFEST_FILE%" "%MANIFEST_FILE%.backup" >nul
    
    echo [WARNING] Please manually update the image in %MANIFEST_FILE%
    echo [WARNING] Change image to: %DOCKER_USERNAME%/%IMAGE_NAME%:%IMAGE_VERSION%
) else (
    echo [WARNING] Manifest file not found: %MANIFEST_FILE%
)
echo.

REM Display summary
echo ================================================
echo Build Summary
echo ================================================
echo.
echo Docker Hub Username: %DOCKER_USERNAME%
echo Image Version: %IMAGE_VERSION%
echo.
echo Images:
echo   - %DOCKER_USERNAME%/flask-mongodb-app:%IMAGE_VERSION%
echo   - %DOCKER_USERNAME%/flask-mongodb-app:latest
echo.
echo ================================================
echo.
echo [INFO] Next Steps:
echo 1. Verify image in Docker Hub: https://hub.docker.com/r/%DOCKER_USERNAME%/flask-mongodb-app
echo 2. Update k8s/flask-deployment.yaml with the new image name
echo 3. Deploy to Kubernetes: deploy.bat
echo.
echo ================================================
echo Build and push completed successfully!
echo ================================================
echo.
pause
