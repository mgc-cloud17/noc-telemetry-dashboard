# Quickstart: Evolución SRE/Cloud (Prometheus, Grafana, Docker y Terraform)

## Escenario 1 — Pruebas automatizadas locales (sin Docker ni AWS)
```powershell
.\venv\Scripts\pytest.exe -v
```
**Esperado**: todas las pruebas existentes y las nuevas pruebas de `GET /metrics` pasan al 100 %.

## Escenario 2 — Verificación local de `GET /metrics`
1. Arrancar `.\venv\Scripts\uvicorn.exe main:app --host 127.0.0.1 --port 8000` (con `SIMULATION_MODE=true`).
2. Consultar `http://127.0.0.1:8000/metrics`.
3. **Esperado**: respuesta `200 OK` con `noc_node_status`, `noc_icmp_latency_ms`, `noc_icmp_packet_loss_percent`, `noc_node_cpu_percent` y `noc_interface_bandwidth_kbps` (`direction="in"` y `direction="out"`).
4. Invocar `POST /api/simulate/toggle-node/R2-Dist` y volver a consultar `/metrics`: `noc_node_status{...,node="R2-Dist",...}` cambia a `0.0` y `noc_icmp_packet_loss_percent` a `100.0`.

## Escenario 3 — Pila Docker Compose (`FastAPI + Prometheus + Grafana`)
```powershell
docker compose up -d --build
docker compose exec noc-dashboard id
```
**Esperado**:
- `id` reporta `uid=... (appuser)` (usuario no-root).
- `http://localhost:8000/` abre el dashboard Cyber-NOC.
- `http://localhost:9090/targets` muestra el job `noc-telemetry` en estado `UP`.
- `http://localhost:3000/` (admin / admin por defecto) muestra el dashboard **NOC Telemetry Overview** pre-aprovisionado con datos en vivo.

## Escenario 4 — Validación de Terraform (`terraform/`)
```powershell
cd terraform
terraform init -backend=false
terraform validate
terraform fmt -check
```
**Esperado**: `Success! The configuration is valid.` y cero secretos hardcodeados.
