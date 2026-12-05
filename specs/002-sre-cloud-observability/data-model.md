# Modelo de Datos: Evolución SRE/Cloud

Extiende [specs/001-noc-telemetry-dashboard/data-model.md](../001-noc-telemetry-dashboard/data-model.md) sin modificar los modelos existentes de topología ni telemetría.

## Métricas Prometheus (`PrometheusMetrics`)

Todas las métricas se registran en un `CollectorRegistry` propio por instancia de la aplicación y se actualizan en memoria tras cada `TelemetrySnapshot`:

| Métrica | Tipo | Etiquetas | Dominio / Regla |
|---|---|---|---|
| `noc_node_status` | `Gauge` | `node`, `ip`, `role` | `1.0` (`up`), `0.5` (`degraded`), `0.0` (`down`) |
| `noc_icmp_latency_ms` | `Gauge` | `node`, `ip`, `role` | `>= 0.0` (`0.0` si `latency_ms is None`) |
| `noc_icmp_packet_loss_percent` | `Gauge` | `node`, `ip`, `role` | `0.0` – `100.0` |
| `noc_node_cpu_percent` | `Gauge` | `node`, `ip`, `role` | `0.0` – `100.0` (`0.0` si `cpu_percent is None`) |
| `noc_interface_bandwidth_kbps` | `Gauge` | `node`, `edge_id`, `interface`, `direction` | `>= 0.0`; `direction` $\in \{ \text{"in"}, \text{"out"} \}$ |

## Servicios en `docker-compose.yml`

| Servicio | Imagen | Puerto Host:Contenedor | Rol |
|---|---|---|---|
| `noc-dashboard` | Build local (`Dockerfile`) | `8000:8000` | App FastAPI (`appuser`), UI Cyber-NOC, WS `/ws/telemetry` y `/metrics` |
| `prometheus` | `prom/prometheus:v2.55.1` | `9090:9090` | Scraping cada `5s` de `noc-dashboard:8000/metrics` |
| `grafana` | `grafana/grafana:11.3.0` | `3000:3000` | Visualización con datasource y dashboard pre-aprovisionados |

## Recursos AWS (`terraform/`)

| Recurso | Tipo Terraform | Descripción |
|---|---|---|
| VPC | `aws_vpc.noc_vpc` | Red `10.10.0.0/16` con soporte DNS habilitado |
| Subred Pública | `aws_subnet.public` | `10.10.1.0/24` con IP pública automática |
| Internet Gateway | `aws_internet_gateway.igw` | Salida a internet para la VPC |
| Route Table | `aws_route_table.public` | Ruta por defecto `0.0.0.0/0` $\rightarrow$ `igw` |
| Security Group | `aws_security_group.noc_sg` | Ingress `8000`, `3000`, `9090` y `22` (`var.ssh_cidr`); Egress abierto |
| Instancia EC2 | `aws_instance.noc_server` | `t3.micro` (configurable), Ubuntu 24.04 LTS vía `data.aws_ami`, `user_data` automatizado |
