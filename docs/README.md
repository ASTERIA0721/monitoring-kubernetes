# Proyecto Integrador DevOps - Versión Local

Este proyecto implementa el stack completo de DevOps de forma local usando Minikube, replicando la funcionalidad del proyecto original de AWS pero en un entorno local.

## 🏗️ Arquitectura

- **Kubernetes Local**: Minikube con Docker driver
- **Aplicación**: Nginx deployment con 2 réplicas y LoadBalancer
- **Monitoreo**: Stack Prometheus + Grafana con persistencia habilitada
- **Dashboards**: Kubernetes Cluster Simple (315), Node Exporter Full (6417) y Node Exporter Simple (1860)
- **Persistencia**: PVC de 10Gi para Grafana y 8Gi para Prometheus (server + alertmanager)

## 📋 Prerrequisitos

- Docker Desktop
- Minikube
- kubectl
- Helm

## 🚀 Instalación Rápida

### Opción 1: Script Automático

```bash
scripts\setup.bat
```

### Opción 2: Instalación Manual

1. **Iniciar Minikube**

```bash
minikube start --driver=docker --memory=4096 --cpus=2
minikube addons enable metrics-server
```

2. **Desplegar Nginx**

```bash
kubectl apply -f k8s/nginx/
```

3. **Instalar Stack de Monitoreo**

```bash
# Agregar repositorios
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update

# Crear namespaces
kubectl create namespace prometheus
kubectl create namespace grafana

# Instalar Prometheus
helm install prometheus prometheus-community/prometheus \
  --namespace prometheus \
  --set alertmanager.persistentVolume.enabled=true \
  --set server.persistentVolume.enabled=true \
  --set alertmanager.persistentVolume.size=8Gi \
  --set server.persistentVolume.size=8Gi

# Instalar Grafana
helm install grafana grafana/grafana \
  --namespace grafana \
  --set adminPassword=admin \
  --values k8s/monitoring/grafana.yaml
```

## 🌐 Acceso a las Aplicaciones

### URLs de Acceso Directo (con minikube tunnel activo)

1. **Nginx Application**: http://127.0.0.1
2. **Grafana Dashboard**: http://127.0.0.1:3000

   - Usuario: admin
   - Password: admin
3. **Prometheus**: Requiere port-forward

   ```bash
   kubectl port-forward -n prometheus svc/prometheus-server 9090:80
   ```

   Luego acceder a: http://localhost:9090

### Acceso Manual (alternativo)

```bash
# Para Nginx
minikube service nginx-service --url

# Para Grafana
minikube service grafana --url -n grafana
```

## 📊 Dashboards Incluidos

- **Dashboard 315**: Kubernetes Cluster Simple (optimizado para Minikube)
- **Dashboard 6417**: Node Exporter Full (métricas completas del sistema)
- **Dashboard 1860**: Node Exporter Simple (métricas básicas de Linux)

Los dashboards se configuran automáticamente al instalar Grafana.

## Verificación del Estado

```bash
# Ver todos los pods
kubectl get pods --all-namespaces

# Ver servicios
kubectl get services --all-namespaces

# Ver estado de Minikube
minikube status
```

## Limpieza

### Limpieza Completa

```bash
scripts\cleanup.bat
```

### Limpieza Manual

```bash
# Eliminar aplicaciones
helm uninstall grafana --namespace grafana
helm uninstall prometheus --namespace prometheus
kubectl delete namespace grafana prometheus
kubectl delete -f k8s/nginx/

# Detener Minikube
minikube stop

# Eliminar completamente (opcional)
minikube delete
```

## Estructura del Proyecto

```
proyecto/
├── k8s/
│   ├── nginx/
│   │   ├── deployment.yaml    # Deployment de Nginx con 2 réplicas
│   │   └── service.yaml       # Service LoadBalancer
│   └── monitoring/
│       └── grafana.yaml       # Configuración de Grafana con persistencia
├── scripts/
│   ├── setup.bat             # Script de instalación automática
│   └── cleanup.bat           # Script de limpieza completa
├── docs/
│   ├── README.md             # Esta documentación  
└── ACCESO_RAPIDO.txt         # URLs y comandos de acceso rápido
```

## 🔧 Troubleshooting

### Problema: No se puede acceder a las aplicaciones (NodePort vs LoadBalancer)

**Síntoma:** La IP `192.168.49.2:30080` no funciona en el navegador

**Causa:** En Windows con Docker driver, los servicios NodePort no son directamente accesibles

**Solución:** Usar LoadBalancer + minikube tunnel (implementado en este proyecto)

```bash
# ❌ MÉTODO PROBLEMÁTICO (NodePort):
# http://192.168.49.2:30080 - NO funciona directamente
# minikube service nginx-service - Se queda "colgado"

# ✅ MÉTODO RECOMENDADO (LoadBalancer + Tunnel):
bash minikube tunnel  # Mantener abierto
# Luego acceder a: http://127.0.0.1
```

**Explicación técnica:**

- `minikube tunnel` crea un proxy que mapea servicios LoadBalancer a localhost
- Esto resuelve problemas de conectividad en Windows+Docker
- Simula el comportamiento de un LoadBalancer real (AWS ALB, etc.)

### Problema: Pods en estado Pending

```bash
kubectl describe pod <pod-name> -n <namespace>
```

### Problema: Túnel no funciona

1. Verificar privilegios de administrador
2. Verificar que Docker Desktop esté ejecutándose
3. Reiniciar túnel: Ctrl+C y ejecutar `bash minikube tunnel ` nuevamente

### Problema: Servicios LoadBalancer en estado Pending

```bash
# Verificar que el túnel esté activo
kubectl get svc --all-namespaces
# EXTERNAL-IP debe mostrar 127.0.0.1, no <pending>
```

### Problema: Docker no está disponible

1. Iniciar Docker Desktop
2. Reiniciar Minikube: `minikube delete && minikube start`

## 💾 Persistencia de Datos

### Configuración Actual

- **Grafana**: PVC de 10Gi con StorageClass `standard`
- **Prometheus**: PVC de 8Gi para server y 8Gi para alertmanager
- **Nginx**: Sin persistencia requerida

### Verificar Persistencia

```bash
# Ver PVCs
kubectl get pvc --all-namespaces

# Ver detalles del PVC de Grafana
kubectl describe pvc -n grafana

# Ver StorageClasses disponibles
kubectl get storageclass
```

## 🔄 Diferencias vs Versión AWS

| Componente              | AWS                           | Local (Minikube)                       | Diferencias Clave                                                    |
| ----------------------- | ----------------------------- | -------------------------------------- | -------------------------------------------------------------------- |
| **Cluster**       | EKS (Managed)                 | Minikube (Local)                       | EKS es gestionado por AWS, Minikube es local                         |
| **Storage**       | EBS Volumes                   | hostPath/local storage                 | EBS es persistente entre nodos, local storage está limitado al nodo |
| **Load Balancer** | AWS ALB/NLB                   | minikube tunnel                        | ALB maneja tráfico real de internet, tunnel es solo local           |
| **Acceso**        | Internet público             | localhost (127.0.0.1)                  | AWS permite acceso global, local solo desde la máquina              |
| **Persistencia**  | EBS (multi-AZ)                | PVC local                              | EBS sobrevive a fallos de nodos, PVC local no                        |
| **Escalabilidad** | Auto-scaling                  | Manual (limitado por recursos locales) | AWS escala automáticamente, local limitado por hardware             |
| **Networking**    | VPC, Subnets, Security Groups | Docker bridge network                  | AWS tiene networking empresarial, local es básico                   |
| **Backup**        | EBS Snapshots                 | Manual/scripts                         | AWS tiene backup automático, local requiere scripts                 |

### 📊 Comparación de Persistencia: EBS vs Local Storage

| Característica          | AWS EBS                | Minikube Local Storage   |
| ------------------------ | ---------------------- | ------------------------ |
| **Durabilidad**    | 99.999% (5 9s)         | Depende del disco local  |
| **Disponibilidad** | Multi-AZ               | Single node              |
| **Backup**         | Snapshots automáticos | Manual                   |
| **Escalabilidad**  | Hasta 64 TiB           | Limitado por disco local |
| **Performance**    | IOPS configurables     | Limitado por hardware    |
| **Costo**          | Por GB/mes + IOPS      | Solo hardware local      |
| **Recuperación**  | Punto en tiempo        | Limitada                 |

### 🔧 Limitaciones del Storage Local

1. **No sobrevive a `minikube delete`**: Los datos se pierden al eliminar el cluster
2. **Single point of failure**: Si falla el nodo, se pierden los datos
3. **No hay replicación**: Los datos no se replican automáticamente
4. **Limitado por espacio**: Restringido al espacio disponible en disco

## ✅ Objetivos Cumplidos

✅ Cluster Kubernetes funcional
✅ Aplicación Nginx desplegada con LoadBalancer
✅ Stack de monitoreo Prometheus + Grafana
✅ Persistencia habilitada para Grafana (10Gi) y Prometheus (8Gi cada uno)
✅ Dashboards configurados automáticamente
✅ Scripts de automatización
✅ Documentación completa actualizada
✅ Troubleshooting documentado
✅ Comparación detallada con AWS EBS

## Soporte

Para problemas o mejoras, revisar:

1. Estado de los pods: `kubectl get pods --all-namespaces`
2. Logs de los pods: `kubectl logs <pod-name> -n <namespace>`
3. Estado de Minikube: `minikube status`
