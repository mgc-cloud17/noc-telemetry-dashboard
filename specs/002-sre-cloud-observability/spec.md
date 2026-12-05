# Feature Specification: Evolución SRE/Cloud — Observabilidad, Contenedores e IaC

**Feature Branch**: `002-sre-cloud-observability`

**Created**: 2026-12-04

**Status**: Draft

**Input**: User description: "Evolución SRE/Cloud de NOC Topology & Real-Time Telemetry Dashboard: observabilidad estándar (Prometheus GET /metrics + Grafana pre-aprovisionado), contenerización multi-contenedor (Dockerfile no-root + docker-compose.yml) e infraestructura como código en AWS Free Tier con Terraform (VPC, Security Group, EC2 con user_data)."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Exponer métricas NOC para Prometheus y visualizarlas en Grafana (Priority: P1)

Como ingeniero SRE/NOC, consulto el endpoint de métricas `/metrics` del servicio y obtengo en formato estándar de Prometheus el estado operativo, latencia ICMP, pérdida de paquetes, uso de CPU y ancho de banda por interfaz de todos los nodos y enlaces gestionados. Al abrir Grafana, encuentro un dashboard ya configurado automáticamente con la fuente de datos de Prometheus y paneles listos para analizar series históricas sin intervención manual.

**Why this priority**: habilita la observabilidad histórica y la integración con el estándar de la industria (Prometheus + Grafana) de forma inmediata tanto en ejecución local como en contenedores, sin alterar el motor de sondeo ni el dashboard táctico existente.

**Independent Test**: iniciar la aplicación en modo simulador, consultar `GET /metrics` y verificar que devuelve las 5 métricas tipo `Gauge` con sus etiquetas y valores coherentes; levantar Prometheus + Grafana y comprobar que Prometheus recolecta las series y Grafana muestra el dashboard pre-aprovisionado con datos reales del simulador.

**Acceptance Scenarios**:

1. **Given** la aplicación ejecutándose y habiendo completado al menos un ciclo de telemetría, **When** se solicita `GET /metrics`, **Then** el sistema responde HTTP `200` con formato de exposición Prometheus incluyendo `noc_node_status`, `noc_icmp_latency_ms`, `noc_icmp_packet_loss_percent`, `noc_node_cpu_percent` y `noc_interface_bandwidth_kbps`.
2. **Given** un nodo en estado `up`, `degraded` o `down`, **When** se consultan las métricas, **Then** `noc_node_status` refleja exactamente `1`, `0.5` o `0` respectivamente con las etiquetas `node`, `ip` y `role`.
3. **Given** un enlace activo con tráfico de entrada y salida, **When** se consultan las métricas, **Then** `noc_interface_bandwidth_kbps` publica dos series diferenciadas por `direction="in"` y `direction="out"` junto con `node`, `edge_id` e `interface`.
4. **Given** un nodo caído (`down`) sin métricas válidas de latencia o CPU, **When** se actualiza el registro de métricas, **Then** el endpoint `/metrics` continúa respondiendo sin errores y refleja la pérdida al `100 %` y estado `0` (sin valores `NaN` ni excepciones).
5. **Given** la pila con Prometheus y Grafana iniciada, **When** se accede a Grafana por primera vez, **Then** el datasource de Prometheus y el dashboard NOC ya están aprovisionados y graficando métricas automáticamente sin configuración manual.

---

### User Story 2 - Desplegar la pila completa con Docker y Docker Compose (Priority: P2)

Como operador o desarrollador, empaqueto la aplicación NOC en una imagen ligera de contenedor bajo un usuario sin privilegios (`appuser`) y levanto la pila completa (FastAPI + Prometheus + Grafana) mediante un único comando (`docker compose up -d`), quedando todos los servicios comunicados en una red interna y accesibles en sus puertos designados.

**Why this priority**: estandariza el entorno de ejecución, elimina dependencias del host y sirve como artefacto base para el despliegue automatizado en la nube (US3).

**Independent Test**: construir la imagen con `docker build`, verificar que el proceso corre como usuario no-root (`appuser`), ejecutar `docker compose up -d` y comprobar que el dashboard NOC (`8000`), Prometheus (`9090`) y Grafana (`3000`) responden y que Prometheus alcanza al objetivo FastAPI por nombre de servicio.

**Acceptance Scenarios**:

1. **Given** el `Dockerfile` del proyecto, **When** se construye la imagen y se ejecuta un contenedor, **Then** el proceso de la aplicación corre bajo el usuario no-root `appuser` y no como `root`.
2. **Given** `docker-compose.yml` en la raíz del proyecto, **When** se ejecuta `docker compose up -d`, **Then** inician los tres servicios (aplicación NOC, Prometheus y Grafana) conectados en una red compartida.
3. **Given** la pila levantada con Docker Compose, **When** Prometheus realiza scraping según `monitoring/prometheus.yml`, **Then** el objetivo aparece con estado `UP` y las métricas llegan automáticamente a Grafana.
4. **Given** que se reinicia el contenedor de Grafana o Prometheus, **When** vuelve a estar disponible, **Then** la configuración aprovisionada persiste sin requerir reconfiguración manual.

---

### User Story 3 - Aprovisionar la infraestructura en AWS Free Tier con Terraform (Priority: P3)

Como ingeniero Cloud/NetDevOps, ejecuto los manifiestos declarativos de `terraform/` para crear en AWS una red VPC aislada con salida a internet, reglas de firewall acotadas y una instancia EC2 elegible para Free Tier que instala Docker, clona el repositorio y levanta automáticamente toda la pila NOC en modo simulador.

**Why this priority**: automatiza el despliegue reproducible en la nube pública como demostración de portafolio SRE/Cloud, apoyándose en la pila de contenedores definida en US2.

**Independent Test**: ejecutar `terraform init`, `terraform validate` y `terraform plan` sobre la carpeta `terraform/` verificando cero errores de sintaxis, parámetros parametrizables y creación de VPC, subred pública, Internet Gateway, tabla de rutas, Security Group e instancia EC2 con `user_data`.

**Acceptance Scenarios**:

1. **Given** los archivos en `terraform/` (`main.tf`, `variables.tf`, `outputs.tf`, `user_data.sh.tftpl`), **When** se ejecuta `terraform validate`, **Then** la configuración es válida y no contiene credenciales ni claves privadas hardcodeadas.
2. **Given** un despliegue aplicado en AWS, **When** termina el aprovisionamiento, **Then** existen una VPC dedicada con subred pública, Internet Gateway, Route Table asociada y un Security Group que permite entrada únicamente a los puertos `8000` (NOC), `3000` (Grafana), `9090` (Prometheus) y `22` (SSH restringible por CIDR).
3. **Given** la instancia EC2 (`t2.micro` o `t3.micro`) arrancada, **When** finaliza la ejecución de `user_data.sh.tftpl`, **Then** Docker y Docker Compose quedan instalados, el repositorio clonado y la pila levantada en modo simulador (`SIMULATION_MODE=true`).
4. **Given** la finalización de `terraform apply`, **When** se consultan los `outputs`, **Then** se muestran las URLs o IP pública de acceso directo al Dashboard NOC, Grafana y Prometheus.

---

### Edge Cases

- ¿Qué ocurre si `GET /metrics` se consulta antes de que termine el primer ciclo de sondeo? El endpoint MUST responder `200` con el texto estándar de Prometheus sin lanzar excepciones (`500`).
- ¿Qué ocurre con `noc_icmp_latency_ms` o `noc_node_cpu_percent` cuando un nodo está `down` (latencia o CPU `None`)? La métrica no debe romper la exportación Prometheus ni emitir `NaN` inconsistentes; se reporta `0` o el valor seguro definido en el diseño, manteniendo `noc_node_status = 0` y `noc_icmp_packet_loss_percent = 100`.
- ¿Qué ocurre en `RealPoller` si la actualización de métricas Prometheus se ejecuta en cada ciclo? Debe actualizarse sin bloquear el *event loop* de FastAPI ni alterar los tiempos de sondeo ICMP/SNMPv2c ni las 37 pruebas existentes.
- ¿Qué ocurre si un nodo o interfaz desaparece al recargar una topología distinta? Las series obsoletas no deben quedar congeladas con datos falsos indefinidamente.
- ¿Qué ocurre si el usuario no restringe el CIDR de SSH en Terraform? La variable debe tener un valor por defecto documentado y permitir restringir el CIDR fácilmente sin editar el código de recursos.
- ¿Qué ocurre si el script `user_data` en EC2 se ejecuta en el primer arranque antes de que la red esté lista o falle un paso? Debe registrar salida en logs del sistema y fallar de forma explícita (`set -euo pipefail`) para facilitar diagnóstico.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: La aplicación MUST exponer el endpoint `GET /metrics` en `main.py` utilizando `prometheus-client` en formato compatible con Prometheus.
- **FR-002**: El endpoint `GET /metrics` MUST publicar métricas `Gauge` con las siguientes definiciones y etiquetas:
  - `noc_node_status` (`1` = `up`, `0.5` = `degraded`, `0` = `down`), etiquetada con `node`, `ip`, `role`.
  - `noc_icmp_latency_ms`, etiquetada con `node`, `ip`, `role`.
  - `noc_icmp_packet_loss_percent`, etiquetada con `node`, `ip`, `role`.
  - `noc_node_cpu_percent`, etiquetada con `node`, `ip`, `role`.
  - `noc_interface_bandwidth_kbps`, etiquetada con `node`, `edge_id`, `interface`, `direction` (`"in"` | `"out"`).
- **FR-003**: La actualización de métricas Prometheus MUST sincronizarse automáticamente al finalizar cada ciclo de telemetría (tanto en modo simulador como en modo laboratorio real) sin bloquear el *event loop* de FastAPI.
- **FR-004**: El sistema MUST mantener intactos el motor asíncrono (`telemetry_engine.py`), el canal WebSocket (`/ws/telemetry`), la interfaz Cyber-NOC y todas las pruebas existentes en `test_telemetry.py`.
- **FR-005**: El repositorio MUST incluir `monitoring/prometheus.yml` configurado para hacer scraping periódico de `GET /metrics`.
- **FR-006**: El repositorio MUST incluir aprovisionamiento automático de Grafana (`monitoring/grafana/...`) con el datasource de Prometheus y un dashboard NOC precargado al iniciar el contenedor sin pasos manuales.
- **FR-007**: El repositorio MUST incluir un `Dockerfile` basado en `python:3.12-slim` que instale dependencias, copie el código necesario y ejecute la aplicación bajo un usuario no-root llamado `appuser`.
- **FR-008**: El repositorio MUST incluir un archivo `docker-compose.yml` que orqueste los servicios de FastAPI (puerto `8000`), Prometheus (puerto `9090`) y Grafana (puerto `3000`) listos para iniciar con `docker compose up -d`.
- **FR-009**: El repositorio MUST incluir en `terraform/` los archivos `main.tf`, `variables.tf`, `outputs.tf` y `user_data.sh.tftpl` para aprovisionar infraestructura en AWS elegible para Free Tier.
- **FR-010**: La configuración de Terraform MUST crear una VPC dedicada, una subred pública con asignación de IP pública, un Internet Gateway y una tabla de rutas hacia internet.
- **FR-011**: La configuración de Terraform MUST crear un Security Group que habilite entrada hacia los puertos `8000` (NOC), `3000` (Grafana), `9090` (Prometheus) y `22` (SSH con CIDR configurable mediante variable).
- **FR-012**: La instancia EC2 aprovisionada (`t2.micro` o `t3.micro` configurable, en región configurable) MUST ejecutar `user_data.sh.tftpl` para instalar Docker y Docker Compose, clonar el repositorio y levantar la pila en modo simulador (`SIMULATION_MODE=true`).
- **FR-013**: Ningún archivo de Terraform, Docker o monitoreo MUST contener credenciales, tokens o claves privadas hardcodeadas (Principio IV de la constitución).
- **FR-014**: La suite `pytest` MUST ampliarse para cubrir el endpoint `GET /metrics`, sus etiquetas y los valores emitidos en estados `up`, `degraded` y `down`, ejecutándose sin dependencias de red real ni contenedores externos.

### Key Entities

- **Métrica de Nodo (Prometheus Gauge)**: representación numérica instantánea del estado (`noc_node_status`), latencia, pérdida y CPU asociada a un nodo (`node`, `ip`, `role`).
- **Métrica de Ancho de Banda de Interfaz (Prometheus Gauge)**: tasa en Kbps de un enlace (`edge_id`, `interface`, `node`) diferenciada por dirección (`in` / `out`).
- **Pila de Observabilidad en Contenedores**: conjunto acoplado de servicios (Aplicación NOC, Prometheus, Grafana) conectados por red interna y configuración montada.
- **Infraestructura Cloud AWS**: conjunto de recursos declarativos (VPC, Subred, IGW, Route Table, Security Group, EC2) parametrizados mediante variables y salidas.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: El endpoint de métricas responde en menos de `200 ms` con el 100 % de las 5 métricas requeridas y valores coherentes tras cada ciclo de telemetría.
- **SC-002**: Un cambio de estado de nodo (`up` $\rightarrow$ `degraded` $\rightarrow$ `down`) se refleja en las métricas exportadas en un máximo de 1 ciclo de sondeo.
- **SC-003**: Un desarrollador levanta la pila completa de observabilidad con un único comando (`docker compose up -d`) y visualiza métricas en el dashboard pre-aprovisionado en menos de `60 segundos` sin configuración manual.
- **SC-004**: El contenedor de la aplicación se ejecuta verificablemente con UID distinto de `0` (`appuser`).
- **SC-005**: La definición de infraestructura pasa `terraform validate` sin errores ni advertencias de sintaxis y expone las URLs de acceso en sus salidas.
- **SC-006**: El 100 % de la suite de pruebas automatizadas (`pytest -v`, incluyendo las pruebas existentes y las nuevas de `/metrics`) pasa localmente sin requerir AWS, Docker ni laboratorio GNS3 activos.

## Assumptions

- Para `noc_icmp_latency_ms` y `noc_node_cpu_percent`, cuando un nodo está `down` (`None` en telemetría), se reportará `0.0` (o el valor seguro definido en el plan técnico) para evitar `NaN` en Prometheus; el valor exacto se formalizará en `/speckit.plan`.
- El `Dockerfile` usa un usuario no-root (`appuser`); en entornos reales que requieran ICMP raw privilegiado fuera de contenedores o capacidades `NET_RAW`, se ajustará en tiempo de despliegue si fuera necesario, manteniendo `SIMULATION_MODE=true` como modo por defecto en contenedores y EC2 Free Tier.
- Los archivos de Grafana (`provisioning/datasources` y `provisioning/dashboards`) se montarán en solo lectura desde `monitoring/grafana/` dentro de `docker-compose.yml`.
- La validación real contra una cuenta AWS (`terraform apply`) queda como verificación opcional del usuario según disponibilidad de credenciales, mientras que la validación sintáctica (`terraform validate` / formato) y las pruebas de aplicación se ejecutan localmente.
