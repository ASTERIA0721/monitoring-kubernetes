@echo off
echo ========================================
echo   Setup del Proyecto DevOps Local
echo ========================================
echo.

echo Iniciando Minikube...
minikube start --driver=docker --memory=4096 --cpus=2

echo.
echo Habilitando addons...
minikube addons enable metrics-server

echo.
echo Desplegando Nginx...
kubectl apply -f k8s/nginx/

echo.
echo Agregando repositorios Helm...
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update

echo.
echo Creando namespaces...
kubectl create namespace prometheus
kubectl create namespace grafana

echo.
echo Instalando Prometheus...
helm install prometheus prometheus-community/prometheus --namespace prometheus --set alertmanager.persistentVolume.enabled=true --set server.persistentVolume.enabled=true --set alertmanager.persistentVolume.size=8Gi --set server.persistentVolume.size=8Gi

echo.
echo Instalando Grafana...
helm install grafana grafana/grafana --namespace grafana --set adminPassword=admin --values k8s/monitoring/grafana.yaml

echo.
echo ========================================
echo Setup completado!
echo Esperando a que todos los pods esten listos...
echo ========================================

echo.
echo Verificando estado de los pods...
kubectl get pods --all-namespaces


echo.
echo ejecutar minikube tunnel para iniciar el túnel de Minikube.
minikube tunnel
