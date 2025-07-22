@echo off
echo ========================================
echo   Limpieza del Proyecto DevOps
echo ========================================
echo.

echo Eliminando Grafana...
helm uninstall grafana --namespace grafana
kubectl delete namespace grafana

echo.
echo Eliminando Prometheus...
helm uninstall prometheus --namespace prometheus
kubectl delete namespace prometheus

echo.
echo Eliminando aplicacion Nginx...
kubectl delete -f k8s/nginx/

echo.
echo Deteniendo Minikube...
minikube stop

echo.
echo ========================================
echo Limpieza completada!
echo Para eliminar completamente Minikube, ejecuta: minikube delete
echo ========================================
pause
