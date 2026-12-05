---
description: "Desglose de tareas para Evolución SRE/Cloud — Observabilidad, Contenedores e IaC"
---

# Tasks: Evolución SRE/Cloud — Observabilidad, Contenedores e IaC

**Input**: Documentos de diseño en `/specs/002-sre-cloud-observability/`

**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/metrics-api.md](contracts/metrics-api.md), [quickstart.md](quickstart.md)

**Tests**: SÍ solicitados (pruebas unitarias y de integración en `test_telemetry.py` y validación de configuración CI/IaC). Las pruebas de Python deben escribirse primero y fallar antes de implementar.

**Organization**: Tareas agrupadas por historia de usuario (US1, US2, US3) para permitir entrega incremental e independiente.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Ejecutable en paralelo (archivos independientes sin dependencias pendientes)
- **[Story]**: Historia de usuario asociada (`[US1]`, `[US2]`, `[US3]`)
- Rutas relativas a la raíz del repositorio

---

## Phase 1: Setup (Infraestructura Compartida)

**Purpose**: Añadir dependencia `prometheus-client` y preparar la estructura de directorios para monitoreo, Terraform y CI.

- [X] T001 Añadir `prometheus-client==0.26.0` en `requirements.txt` e instalarlo en el entorno virtual local (`.\venv\Scripts\pip.exe install -r requirements.txt`)
- [X] T002 [P] Crear la estructura de directorios `monitoring/grafana/provisioning/datasources/`, `monitoring/grafana/provisioning/dashboards/`, `monitoring/grafana/dashboards/`, `terraform/` y `.github/workflows/`
- [X] T003 [P] Verificar y ampliar `.gitignore` para excluir artefactos de estado de Terraform (`terraform/.terraform/`, `*.tfstate`, `*.tfstate.*`, `*.tfvars`) manteniendo `.env`, `venv/` y `__pycache__/`

---

## Phase 2: Foundational (Prerrequisitos Bloqueantes)

**Purpose**: Encapsular el registro aislado `PrometheusMetrics` que alimentará `GET /metrics` sin colisionar entre instancias de `create_app()` ni bloquear el *event loop*.

**⚠️ CRITICAL**: Debe completarse antes de iniciar las historias de usuario.

- [X] T004 Implementar la clase `PrometheusMetrics` con `CollectorRegistry` propio en `telemetry_engine.py`, definiendo los 5 objetos `Gauge` conforme a `data-model.md` (`PrometheusMetrics.noc_node_status`, `PrometheusMetrics.noc_icmp_latency_ms`, `PrometheusMetrics.noc_icmp_packet_loss_percent`, `PrometheusMetrics.noc_node_cpu_percent` y `PrometheusMetrics.noc_interface_bandwidth_kbps`), método `update_from_snapshot(snapshot, nodes, edges)` y método `render() -> tuple[bytes, str]` usando `generate_latest` y `CONTENT_TYPE_LATEST`

**Checkpoint**: `PrometheusMetrics` disponible y verificable en memoria; listo para iniciar US1, US2 y US3.

---

## Phase 3: User Story 1 - Exponer métricas NOC para Prometheus y visualizarlas en Grafana (Priority: P1) 🎯 MVP

**Goal**: Publicar métricas en tiempo real en `GET /metrics` sin generar tráfico ICMP/SNMP adicional y entregar configuración lista de Prometheus + dashboard pre-aprovisionado de Grafana.

**Independent Test**: Quickstart Escenarios 1 y 2 (`pytest -v` pasando al 100 % y `GET /metrics` devolviendo las 5 métricas con valores coherentes tras ciclos normales y toggles de caída).

### Tests for User Story 1 ⚠️ (escribir primero; deben fallar antes de T006)

- [X] T005 [US1] Añadir pruebas en `test_telemetry.py` para `GET /metrics`: respuesta `200 OK` con `text/plain; version=0.0.4`, presencia de las 5 métricas (`noc_node_status`, `noc_icmp_latency_ms`, `noc_icmp_packet_loss_percent`, `noc_node_cpu_percent`, `noc_interface_bandwidth_kbps` con `direction="in"` y `direction="out"`), transición `1.0 -> 0.0` (y `0.5` en `degraded`) sin emitir `NaN` cuando `latency_ms`/`cpu_percent` son `None`, respuesta segura antes del primer ciclo y aislamiento entre múltiples llamadas a `create_app()`

### Implementation for User Story 1

- [X] T006 [US1] Integrar `PrometheusMetrics` en `main.py`: instanciar el registro en `create_app()`, invocar `metrics.update_from_snapshot(snapshot, NODES, EDGES)` dentro de `run_poll_cycle()` y exponer el endpoint `GET /metrics` según `contracts/metrics-api.md` haciendo pasar las pruebas de T005 y manteniendo intactas las 37 pruebas previas
- [X] T007 [P] [US1] Crear `monitoring/prometheus.yml` con `scrape_interval: 5s` y el job `noc-telemetry` apuntando a `noc-dashboard:8000` en la ruta `/metrics`
- [X] T008 [P] [US1] Crear `monitoring/grafana/provisioning/datasources/datasource.yml` configurando automáticamente el datasource Prometheus (`uid: prometheus`, `url: http://prometheus:9090`, `isDefault: true`, `access: proxy`)
- [X] T009 [P] [US1] Crear `monitoring/grafana/provisioning/dashboards/dashboards.yml` apuntando a `/var/lib/grafana/dashboards` sin requerir intervención manual
- [X] T010 [P] [US1] Crear el dashboard pre-aprovisionado `monitoring/grafana/dashboards/noc-telemetry-overview.json` con paneles para estado operativo por nodo (`noc_node_status`), latencia ICMP (`noc_icmp_latency_ms`), pérdida de paquetes (`noc_icmp_packet_loss_percent`), uso de CPU (`noc_node_cpu_percent`) y ancho de banda In/Out por interfaz (`noc_interface_bandwidth_kbps`)

**Checkpoint**: US1 completada; `/metrics` probado con `pytest` y archivos de `monitoring/` listos.

---

## Phase 4: User Story 2 - Desplegar la pila completa con Docker y Docker Compose (Priority: P2)

**Goal**: Empaquetar la aplicación FastAPI en una imagen ligera no-root (`appuser`) y orquestar FastAPI + Prometheus + Grafana en un solo `docker-compose.yml`.

**Independent Test**: Quickstart Escenario 3 (`docker compose config` válido; al ejecutar `docker compose up -d --build`, `noc-dashboard` corre como `appuser`, Prometheus reporta el target `UP` y Grafana carga el dashboard automáticamente).

### Implementation for User Story 2

- [X] T011 [P] [US2] Crear `.dockerignore` en la raíz excluyendo `venv/`, `.venv/`, `.env`, `__pycache__/`, `*.py[cod]`, `.pytest_cache/`, `.mypy_cache/`, `.git/`, `specs/` y `terraform/`
- [X] T012 [P] [US2] Crear `Dockerfile` basado en `python:3.12-slim` que instale `requirements.txt` (`--no-cache-dir`), cree el grupo y usuario sin privilegios `appuser`, copie el código de aplicación (`main.py`, `telemetry_engine.py`, `topology_config.py`, `templates/`, `static/`), configure `ENV SIMULATION_MODE=true`, exponga `8000` y ejecute `uvicorn main:app --host 0.0.0.0 --port 8000` bajo `USER appuser`
- [X] T013 [US2] Crear `docker-compose.yml` orquestando los tres servicios definidos en `data-model.md` (`noc-dashboard` en `8000:8000`, `prometheus` `prom/prometheus:v2.55.1` en `9090:9090` montando `monitoring/prometheus.yml`, y `grafana` `grafana/grafana:11.3.0` en `3000:3000` montando `monitoring/grafana/provisioning` y `monitoring/grafana/dashboards`) sobre la red interna `noc-net` con volúmenes persistentes y políticas `restart: unless-stopped`

**Checkpoint**: US1 y US2 listas; toda la pila puede levantarse localmente con `docker compose up -d`.

---

## Phase 5: User Story 3 - Aprovisionar la infraestructura en AWS Free Tier con Terraform (Priority: P3)

**Goal**: Proveer un módulo declarativo en `terraform/` que cree VPC, subred pública, IGW, tabla de rutas, Security Group e instancia EC2 Free Tier con arranque automatizado de la pila en modo simulador.

**Independent Test**: Quickstart Escenario 4 (`terraform init -backend=false` y `terraform validate` sin errores; revisión de cero secretos hardcodeados).

### Implementation for User Story 3

- [X] T014 [P] [US3] Crear `terraform/versions.tf` fijando `required_version >= ">= 1.5.0"` y el proveedor oficial `hashicorp/aws` (`~> 5.0`)
- [X] T015 [P] [US3] Crear `terraform/variables.tf` definiendo variables tipadas y con descripciones para `aws_region` (`us-east-1`), `project_name`, `instance_type` (`t3.micro`, con validación para tipos elegibles Free Tier `t2.micro`/`t3.micro`), `ssh_cidr`, `key_name` (opcional), `repo_url` (`https://github.com/mgc-cloud17/NOC-Telemetry-Dashboard.git`) y `vpc_cidr` / `public_subnet_cidr`
- [X] T016 [P] [US3] Crear la plantilla `terraform/user_data.sh.tftpl` (`set -euo pipefail`) que instale Docker Engine y el plugin Docker Compose en Ubuntu LTS, clone `repo_url`, genere `.env` con `SIMULATION_MODE=true` y levante la pila con `docker compose up -d --build`
- [X] T017 [US3] Crear `terraform/main.tf` declarando `data "aws_ami"` para Ubuntu 24.04 LTS (Canonical) y los recursos definidos en `data-model.md`: `aws_vpc.noc_vpc`, `aws_subnet.public`, `aws_internet_gateway.igw`, `aws_route_table.public` (con asociación), `aws_security_group.noc_sg` (puertos `8000`, `3000`, `9090` y `22` restringido a `var.ssh_cidr`) y `aws_instance.noc_server` renderizando `user_data.sh.tftpl` con `templatefile()`
- [X] T018 [US3] Crear `terraform/outputs.tf` exponiendo `instance_public_ip`, `noc_dashboard_url` (`http://<ip>:8000`), `grafana_url` (`http://<ip>:3000`) y `prometheus_url` (`http://<ip>:9090`)

**Checkpoint**: Las tres historias (US1, US2 y US3) están completas e integradas.

---

## Phase 6: Polish & Cross-Cutting Concerns (CI/CD y Documentación)

**Purpose**: Automatización de validación en GitHub Actions, pruebas de integridad de artefactos SRE y actualización de documentación de arquitectura/portafolio.

- [X] T019 [P] Crear `.github/workflows/ci.yml` ejecutando en cada push/PR: instalación de dependencias y `pytest -v`, validación de `docker compose config` + construcción de `Dockerfile`, y `terraform fmt -check` + `terraform init -backend=false` + `terraform validate`
- [X] T020 Añadir pruebas de verificación de artefactos SRE en `test_telemetry.py` (validación estructural JSON de `monitoring/grafana/dashboards/noc-telemetry-overview.json`, presencia de `USER appuser` en `Dockerfile`, servicios en `docker-compose.yml` y archivos requeridos en `terraform/`)
- [X] T021 [P] Actualizar `ARCHITECTURE.md` y `README.md` documentando el endpoint `GET /metrics`, el flujo de observabilidad Prometheus + Grafana, el despliegue con `docker compose up -d` y el aprovisionamiento en AWS Free Tier con Terraform
- [X] T022 Ejecutar la suite completa `.\venv\Scripts\pytest.exe -v` y validar sintaxis de Docker Compose / Terraform disponibles en el entorno local, verificando cero regresiones y cero secretos expuestos

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Setup)**: Sin dependencias; inicia de inmediato.
- **Phase 2 (Foundational)**: Depende de T001; bloquea la implementación de `GET /metrics` en US1.
- **Phase 3 (US1 - P1)**: Depende de Phase 2. T005 $\rightarrow$ T006 son secuenciales; T007–T010 pueden ejecutarse en paralelo.
- **Phase 4 (US2 - P2)**: T011 y T012 pueden ejecutarse en paralelo tras T001; T013 requiere los archivos de `monitoring/` de US1 (T007–T010) y T012.
- **Phase 5 (US3 - P3)**: T014, T015 y T016 son paralelizables desde Phase 1; T017 depende de T014–T016; T018 depende de T017.
- **Phase 6 (Polish)**: Depende de completar US1, US2 y US3.

### Parallel Opportunities

- **Configuración de monitoreo (US1)**: T007 (`prometheus.yml`), T008 (`datasource.yml`), T009 (`dashboards.yml`) y T010 (`noc-telemetry-overview.json`) son 100 % paralelizables.
- **Contenedores e IaC**: Mientras se implementa `GET /metrics` (US1), pueden redactarse en paralelo `.dockerignore` (T011), `Dockerfile` (T012) y los archivos base de `terraform/` (T014–T016).

---

## Parallel Example: User Story 1

```text
Task: "Crear monitoring/prometheus.yml"                                         (T007)
Task: "Crear monitoring/grafana/provisioning/datasources/datasource.yml"        (T008)
Task: "Crear monitoring/grafana/provisioning/dashboards/dashboards.yml"         (T009)
Task: "Crear monitoring/grafana/dashboards/noc-telemetry-overview.json"         (T010)
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Completar Phase 1 (Setup) y Phase 2 (`PrometheusMetrics`).
2. Completar Phase 3 (US1: `/metrics` + pruebas + configuraciones de Prometheus/Grafana).
3. **STOP & VALIDATE**: Ejecutar `pytest -v` y verificar `/metrics` localmente.

### Incremental Delivery

1. Setup + Foundational $\rightarrow$ base lista.
2. Añadir US1 $\rightarrow$ observabilidad `/metrics` y dashboard Grafana listos (MVP).
3. Añadir US2 $\rightarrow$ pila completa ejecutable con `docker compose up -d`.
4. Añadir US3 $\rightarrow$ infraestructura AWS Free Tier reproducible con Terraform.
5. Añadir CI/CD (`.github/workflows/ci.yml`) y actualizar `README.md` / `ARCHITECTURE.md`.
