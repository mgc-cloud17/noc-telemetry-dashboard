# Investigación (Fase 0): Evolución SRE/Cloud

Resuelve las decisiones técnicas de [plan.md](plan.md) para observabilidad Prometheus/Grafana, contenerización e IaC en AWS.

## R1. Registro Prometheus aislado por instancia (`prometheus-client==0.26.0`)
- **Decisión**: encapsular las 5 métricas `Gauge` en una clase `PrometheusMetrics` dentro de `telemetry_engine.py` (o módulo auxiliar importado por `main.py`), inicializada con su propio `CollectorRegistry()` por cada instancia de `create_app()`. El endpoint `GET /metrics` serializa mediante `prometheus_client.generate_latest(registry)` con `CONTENT_TYPE_LATEST`.
- **Justificación**: `create_app()` se invoca múltiples veces durante la suite `pytest`. Si se usara el `REGISTRY` global por defecto de `prometheus_client`, la segunda llamada lanzaría `ValueError: Duplicated timeseries in CollectorRegistry`. Un `CollectorRegistry` por instancia elimina colisiones en pruebas y mantiene un único registro limpio en producción.
- **Alternativas**: usar el `REGISTRY` global con singletons a nivel de módulo (rechazado por fragilidad en pruebas aisladas).

## R2. Cero bloqueo y manejo de valores `None` en `Gauge`
- **Decisión**: actualizar todos los `Gauge` inmediatamente al concluir `run_poll_cycle()` en `main.py` (cada `POLL_INTERVAL_SECONDS`, tanto para `SimulatedPoller` como para `RealPoller`). De esta forma, `GET /metrics` solo lee memoria y responde en microsegundos sin disparar ICMP ni SNMP adicional.
- **Mapeo de `Status`**: `up -> 1.0`, `degraded -> 0.5`, `down -> 0.0`.
- **Manejo de `None`**: cuando un nodo está `down` (`latency_ms=None`, `cpu_percent=None`), se asigna `0.0` al `Gauge` correspondiente para evitar `NaN` en Prometheus y mantener coherencia gráfica junto con `noc_node_status=0.0` y `noc_icmp_packet_loss_percent=100.0`.
- **Ancho de banda**: por cada `Edge` en `EDGES` se publican `direction="in"` (`bw_in_kbps`) y `direction="out"` (`bw_out_kbps`) con etiquetas `node=edge.source`, `edge_id=edge.id`, `interface=edge.source_if.name`.

## R3. Contenerización segura (`Dockerfile` + `.dockerignore` + `docker-compose.yml`)
- **Decisión**: imagen basada en `python:3.12-slim`, instalación sin caché (`--no-cache-dir`), creación de usuario y grupo `appuser` (UID/GID sin privilegios), `ENV SIMULATION_MODE=true` por defecto en contenedor, exposición del puerto `8000` y comando `uvicorn main:app --host 0.0.0.0 --port 8000`.
- **`.dockerignore`**: excluir `venv/`, `.venv/`, `.env`, `__pycache__/`, `.pytest_cache/`, `specs/`, `terraform/`, `.git/` para mantener la imagen mínima y evitar filtrar secretos locales.
- **Orquestación**: `docker-compose.yml` con 3 servicios (`noc-dashboard`, `prometheus` `prom/prometheus:v2.55.1`, `grafana` `grafana/grafana:11.3.0`) en red bridge `noc-net`, con volúmenes persistentes para datos de Prometheus/Grafana y montajes `:ro` para `monitoring/`.

## R4. Aprovisionamiento automático de Grafana y Prometheus
- **Decisión**:
  - `monitoring/prometheus.yml`: `scrape_interval: 5s`, job `noc-telemetry` apuntando a `noc-dashboard:8000` en `/metrics`.
  - `monitoring/grafana/provisioning/datasources/datasource.yml`: datasource Prometheus (`uid: prometheus`, `url: http://prometheus:9090`, `isDefault: true`).
  - `monitoring/grafana/provisioning/dashboards/dashboards.yml`: proveedor apuntando a `/var/lib/grafana/dashboards`.
  - `monitoring/grafana/dashboards/noc-telemetry-overview.json`: dashboard pre-construido con paneles de estado por nodo (`noc_node_status`), latencia ICMP (`noc_icmp_latency_ms`), pérdida de paquetes (`noc_icmp_packet_loss_percent`), CPU (`noc_node_cpu_percent`) y ancho de banda In/Out (`noc_interface_bandwidth_kbps`).

## R5. Terraform AWS Free Tier (`terraform/`)
- **Decisión**: usar `hashicorp/aws ~> 5.0` en `versions.tf`; `data "aws_ami"` dinámico para Ubuntu 24.04 LTS (`099720109477`, Canonical, `ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*`); VPC con CIDR `10.10.0.0/16`, subred pública `10.10.1.0/24` (`map_public_ip_on_launch = true`), IGW, Route Table `0.0.0.0/0 -> igw`, Security Group con puertos `8000`, `3000`, `9090` (`0.0.0.0/0` por defecto, parametrizable) y `22` (`ssh_cidr`, por defecto `"0.0.0.0/0"` configurable a IP del operador); instancia EC2 `t3.micro` (por defecto, elegible Free Tier en todas las regiones modernas, configurable a `t2.micro`).
- **`user_data.sh.tftpl`**: instala `docker.io` y `docker-compose-v2` (o plugin compose), clona el repositorio público (`repo_url`, por defecto `https://github.com/mgc-cloud17/NOC-Telemetry-Dashboard.git`), crea `.env` con `SIMULATION_MODE=true` y ejecuta `docker compose up -d`.
