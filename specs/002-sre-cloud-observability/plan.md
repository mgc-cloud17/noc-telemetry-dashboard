# Implementation Plan: Evolución SRE/Cloud — Observabilidad, Contenedores e IaC

**Branch**: `002-sre-cloud-observability` | **Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/002-sre-cloud-observability/spec.md`

## Summary

Incorpora observabilidad estándar (**Prometheus** `GET /metrics` + **Grafana** pre-aprovisionado), empaquetado en contenedor no-root (**Docker** + **Docker Compose**) e infraestructura como código en **AWS Free Tier** (**Terraform**). Las métricas `Gauge` de Prometheus se actualizan en memoria al cierre de cada ciclo `asyncio` existente (`run_poll_cycle`), de modo que `GET /metrics` responde en microsegundos sin bloquear el event loop ni generar tráfico ICMP/SNMP adicional. Decisiones técnicas en [research.md](research.md).

## Technical Context

**Language/Version**: Python 3.12 (backend), HCL / Terraform `>= 1.5` (IaC), YAML/JSON (monitoreo y compose)

**Primary Dependencies**: `prometheus-client==0.26.0` (añadida a `requirements.txt`), FastAPI `0.164.0`, Uvicorn `0.54.0`, Docker (`python:3.12-slim`), `prom/prometheus:v2.55.1`, `grafana/grafana:11.3.0`, proveedor Terraform `hashicorp/aws ~> 5.0`

**Storage**: Volúmenes Docker locales para series de Prometheus y estado de Grafana; memoria para el registry de la app

**Testing**: `pytest` + `httpx.AsyncClient` para pruebas unitarias e integración de `/metrics`; `docker compose config` / `terraform validate` (si están instalados en el entorno)

**Target Platform**: Contenedores Linux (`linux/amd64`) en local y AWS EC2 Ubuntu 24.04 LTS Free Tier (`t3.micro`/`t2.micro`)

**Project Type**: web-service + pila de observabilidad contenerizada + módulo IaC

**Performance Goals**: respuesta de `GET /metrics` en memoria (`< 5 ms` típico, `< 200 ms` límite); cero impacto en el ciclo de sondeo de 4 s

**Constraints**: cero llamadas de red al atender `/metrics`; usuario no-root (`appuser`) en contenedor; cero credenciales en archivos de Terraform o monitoreo

**Scale/Scope**: 1 endpoint nuevo (`GET /metrics`), 1 imagen Docker, 3 servicios Compose, 5 archivos de monitoreo, 5 archivos Terraform

## Constitution Check

*GATE: evaluado antes y después del diseño de Fase 1.*

| Principio | Cumplimiento en el diseño | Estado |
|---|---|---|
| I. Asincronía y Rendimiento NOC | `PrometheusMetrics` se actualiza en memoria al terminar `poll()`; `GET /metrics` no dispara ICMP ni SNMP ni bloquea el event loop | ✅ |
| II. Modo Simulador Primero | Contenedores y EC2 arrancan por defecto con `SIMULATION_MODE=true`; pruebas de `/metrics` corren con `SimulatedPoller` sin GNS3 ni AWS | ✅ |
| III. Resiliencia en Tiempo Real | WebSocket `/ws/telemetry` y `RealPoller` permanecen intactos; valores `None` en caída se mapean de forma segura a `0.0` sin `NaN` | ✅ |
| IV. Seguridad y Gobernanza | `Dockerfile` usa usuario no-root `appuser`; `.dockerignore` excluye `.env` y `venv/`; Terraform parametrizado sin secretos; type hints y comentarios en español técnico | ✅ |

## Project Structure

### Documentation (this feature)

```text
specs/002-sre-cloud-observability/
├── plan.md              # Este archivo
├── research.md          # Fase 0
├── data-model.md        # Fase 1
├── quickstart.md        # Fase 1
├── contracts/
│   └── metrics-api.md   # Contrato GET /metrics
├── checklists/
│   └── requirements.md
└── tasks.md             # Fase 2 (/speckit-tasks)
```

### Source Code (repository root)

```text
NOC-Telemetry-Dashboard/
├── main.py                      # Añade PrometheusMetrics.update(snapshot) en run_poll_cycle y GET /metrics
├── telemetry_engine.py          # Añade clase PrometheusMetrics con CollectorRegistry aislado
├── requirements.txt             # Añade prometheus-client==0.26.0
├── test_telemetry.py            # Añade pruebas unitarias e integración de GET /metrics
├── Dockerfile                   # Imagen python:3.12-slim con usuario no-root appuser
├── .dockerignore                # Excluye venv/, .env, specs/, terraform/, cachés
├── docker-compose.yml           # Orquesta noc-dashboard + prometheus + grafana
├── monitoring/
│   ├── prometheus.yml           # Job noc-telemetry -> noc-dashboard:8000/metrics cada 5s
│   └── grafana/
│       ├── provisioning/
│       │   ├── datasources/
│       │   │   └── datasource.yml
│       │   └── dashboards/
│       │       └── dashboards.yml
│       └── dashboards/
│           └── noc-telemetry-overview.json
└── terraform/
    ├── versions.tf              # Proveedor hashicorp/aws ~> 5.0
    ├── variables.tf             # Región, instance_type, ssh_cidr, repo_url, etc.
    ├── main.tf                  # VPC, Subnet, IGW, Route Table, Security Group, AMI, EC2
    ├── outputs.tf               # IP pública y URLs de Dashboard, Grafana y Prometheus
    └── user_data.sh.tftpl       # Instala Docker/Compose, clona repo y levanta pila en SIMULATION_MODE=true
```

**Structure Decision**: se mantiene el diseño plano de la aplicación en la raíz (`main.py`, `telemetry_engine.py`) y se agrupan los nuevos artefactos de infraestructura en `monitoring/` y `terraform/` para no mezclar código de aplicación con IaC y configuración de observabilidad.

## Complexity Tracking

Sin violaciones de la constitución; no aplica.
