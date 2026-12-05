# NOC Topology & Real-Time Telemetry Dashboard

![Python 3.12](https://img.shields.io/badge/Python-3.12-3776AB?style=for-the-badge&logo=python&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-0.164.0-009688?style=for-the-badge&logo=fastapi&logoColor=white)
![WebSockets](https://img.shields.io/badge/WebSockets-Real--Time-06B6D4?style=for-the-badge)
![SNMPv2c & ICMP](https://img.shields.io/badge/Telemetry-ICMP_%2B_SNMPv2c-8B5CF6?style=for-the-badge)
![Prometheus](https://img.shields.io/badge/Prometheus-Metrics-E6522C?style=for-the-badge&logo=prometheus&logoColor=white)
![Grafana](https://img.shields.io/badge/Grafana-Provisioned-F46800?style=for-the-badge&logo=grafana&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?style=for-the-badge&logo=docker&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-AWS_Free_Tier-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)
![Pytest](https://img.shields.io/badge/Pytest-41%2F41_Passing-10B981?style=for-the-badge&logo=pytest&logoColor=white)

A production-oriented **Network Operations Center (NOC) observability platform** and **SRE/Cloud Command Center** built with **FastAPI**, **native WebSockets**, **asynchronous ICMP + SNMPv2c polling**, **Prometheus + Grafana**, **Docker Compose**, and **Terraform (AWS Free Tier)**.

Designed under **NetDevOps** and **SRE** best practices, it combines a non-blocking `asyncio` telemetry engine (`icmplib` + `pysnmp-lextudio`) with a zero-build **"Cyber-NOC Tactical Command Center"** frontend powered by **Cytoscape.js** and **Chart.js**, alongside full Prometheus scraping and pre-provisioned Grafana dashboards.

---

## 1. Executive Summary

In modern network and cloud operations, immediate visibility into link failures, packet loss, and device saturation is critical. **NOC Topology & Real-Time Telemetry Dashboard** delivers:

- **Continuous Operational Health Monitoring (`up`, `degraded`, `down`)**: Combines asynchronous **ICMP Ping** (RTT latency and packet loss) with **SNMPv2c Multi-VarBind** telemetry (`ifOperStatus`, `ifInOctets`, `ifOutOctets`, `cpmCPUTotal5secRev`).
- **Dual-Engine Architecture (`BasePoller`)**:
  - **Simulator Mode (`SIMULATION_MODE=true`)**: Generates realistic network telemetry and enables live fault injection on nodes and links via REST API or UI toggle switches without requiring a physical or virtual lab.
  - **Real Lab Mode (`SIMULATION_MODE=false`)**: Polls live **Cisco IOSv** routers in GNS3 + VMware Workstation using two-phase concurrent `asyncio` execution, QEMU virtualization jitter tolerance, and instant (`0`-cycle grace) detection of physical or administrative (`shutdown`) link outages.
- **Standards-Based SRE Observability**: Exposes a non-blocking `GET /metrics` endpoint (`prometheus-client`) updated in memory on every polling cycle, scraped by **Prometheus** and visualized in a pre-provisioned **Grafana** dashboard.
- **Containerized & Cloud-Ready**: Packaged as a non-root `python:3.12-slim` Docker image (`appuser`), orchestrated with `docker-compose.yml`, validated via **GitHub Actions CI**, and deployable to **AWS Free Tier** with **Terraform**.

---

## 2. End-to-End Visual Walkthrough

1. **Cyber-NOC Tactical Command Center:** Live Cytoscape.js topology graph showing `R1-Core`, `R2-Dist`, and `R3-Edge` operational (`ONLINE 3`) with active WebSocket telemetry streaming (`WS CONNECTED`).

   ![Cyber-NOC Tactical Command Center](docs/images/1_noc_topology_overview.png)

2. **Real-Time Node Inspector HUD:** Detailed telemetry view for `R1-Core` displaying live ICMP latency (`2.53 ms`), packet loss (`0.0%`), CPU load (`15.5%`), and interface throughput (`RX IN` / `TX OUT`).

   ![Real-Time Node Inspector HUD](docs/images/2_noc_node_inspector.png)

3. **Interactive Fault Injection & Time-Series Charts:** Simulation control panel alongside sliding Chart.js graphs for Bandwidth (`Kbps`) and CPU Thermal Load (`%`) under normal operation.

   ![Interactive Fault Injection & Time-Series Charts](docs/images/3_noc_fault_injection_charts.png)

4. **Instant Fault Propagation & Critical Alerting:** Immediate state transition to `CRITICAL · DOWN` across `R1-Core` and dependent links (`100.0%` packet loss) following a simulated outage.

   ![Instant Fault Propagation & Critical Alerting](docs/images/4_noc_critical_outage_detected.png)

5. **Live Tactical Event Stream:** Real-time console logging `[CRIT]`, `[SYS]`, and `[OK]` state transitions during fault injection and automated recovery.

   ![Live Tactical Event Stream](docs/images/5_noc_event_stream_recovery.png)

6. **Prometheus Metrics Scraping:** Prometheus confirming active health (`UP`) for the `http://noc-dashboard:8000/metrics` scrape target.

   ![Prometheus Metrics Scraping](docs/images/6_prometheus_target_up.png)

7. **Pre-Provisioned Grafana Observability Dashboard:** Automated `NOC Telemetry Overview` dashboard visualizing operational node states, ICMP latency, and packet loss time-series metrics.

   ![Pre-Provisioned Grafana Observability Dashboard](docs/images/7_grafana_telemetry_overview.png)

---

## 3. Architecture & Core Capabilities

```mermaid
flowchart LR
    subgraph Config["Configuration & Topology"]
        ENV[".env (python-dotenv)"]
        TOPO["topology_config.py<br/>R1-Core · R2-Dist · R3-Edge"]
    end

    subgraph Engine["telemetry_engine.py (BasePoller)"]
        MODE{"SIMULATION_MODE"}
        SIM["SimulatedPoller<br/>Fault Injection + Propagation"]
        REAL["RealPoller (2-Phase Async)<br/>Phase 1: icmplib async_ping<br/>Phase 2: SNMPv2c Multi-VarBind"]
        KBPS["calculate_kbps()<br/>Counter32 Wrap (2³²)"]
        EVAL["evaluate_node_status()<br/>evaluate_edge_status()"]
        PROM["PrometheusMetrics<br/>Isolated CollectorRegistry"]
    end

    subgraph API["main.py (FastAPI + Uvicorn)"]
        LOOP["Lifespan asyncio Loop (4s)"]
        REST["REST Endpoints & GET /metrics"]
        WSM["ConnectionManager<br/>/ws/telemetry"]
    end

    subgraph Observability["Docker Compose Stack"]
        UI["Cyber-NOC UI<br/>Cytoscape.js + Chart.js"]
        PR["Prometheus (:9090)<br/>5s Scrape"]
        GF["Grafana (:3000)<br/>Auto-Provisioned"]
    end

    ENV --> MODE
    TOPO --> SIM & REAL
    MODE -- "true" --> SIM
    MODE -- "false" --> REAL
    SIM & REAL --> KBPS --> EVAL --> LOOP
    LOOP --> PROM --> REST --> PR --> GF
    LOOP --> WSM ==> UI
```

### Asynchronous Telemetry Engine (`telemetry_engine.py`)
- **Two-Phase Concurrent Polling (`RealPoller`)**:
  1. **Phase 1 (Async ICMP)**: Runs `icmplib.async_ping` concurrently across all nodes via `asyncio.gather` (`timeout=1.5s`). Completing ICMP probes before SNMP prevents `R1-Core` SNMP agent load from skewing transit ICMP RTT toward downstream routers (`R2-Dist`, `R3-Edge`).
  2. **Phase 2 (SNMPv2c Multi-VarBind)**: Fetches all required OIDs per router in a single `getCmd` UDP packet (`cpmCPUTotal5secRev` + `ifOperStatus`, `ifInOctets`, `ifOutOctets`), throttled by `asyncio.Semaphore(4)` (`timeout=3.0s`, `retries=1`). Unreachable nodes (`100%` ICMP loss) skip SNMP immediately.
- **32-Bit Counter Wrap Handling (`calculate_kbps`)**:
  - Computes throughput ($\text{Kbps} = \frac{\Delta \text{octets} \times 8}{\Delta t \times 1000}$) from monotonic `Counter32` values, cleanly handling $2^{32}$ counter rollovers, initial baseline samples, non-positive time deltas, and physical ceiling guards (`LINK_MAX_KBPS`).
- **Operational State Thresholds & Jitter Grace**:

| Target | `up` (`#00f59b` / `1.0`) | `degraded` (`#ffb703` / `0.5`) | `down` (`#ff2a5f` / `0.0`) |
|---|---|---|---|
| **Node** | `0%` ICMP loss, latency `< 150 ms`, CPU `< 85%`, valid SNMP, interfaces `ifOperStatus == 1` | Latency `>= 150 ms`, loss `1%–99%`, CPU `>= 85%`, partial interface down (multi-interface node), or SNMP timeout after **4 consecutive grace cycles** | **Immediate (`0` grace cycles):** `100%` ICMP loss or all monitored interfaces `ifOperStatus != 1` |
| **Link** | `ifOperStatus == 1` with valid SNMP metrics and endpoints not `down` | `ifOperStatus == 1` (or partial SNMP) without full metrics while endpoints are not `down` | **Immediate (`0` grace cycles):** `ifOperStatus != 1` (e.g., `2` on `shutdown`) or either endpoint `down` |

### SRE Observability (`Prometheus` + `Grafana`)
- **`GET /metrics`**: Reads an isolated `CollectorRegistry` (`PrometheusMetrics`) updated in memory at the end of every polling cycle. Zero network I/O is triggered on scrape, ensuring microsecond response times.
- **Exported `Gauge` Metrics**:
  - `noc_node_status{node, ip, role}` (`1.0` = up, `0.5` = degraded, `0.0` = down)
  - `noc_icmp_latency_ms{node, ip, role}` (`0.0` fallback when `down` to prevent `NaN`)
  - `noc_icmp_packet_loss_percent{node, ip, role}`
  - `noc_node_cpu_percent{node, ip, role}` (`0.0` fallback when `down` to prevent `NaN`)
  - `noc_interface_bandwidth_kbps{node, edge_id, interface, direction}` (`direction="in"|"out"`)
- **Automated Grafana Provisioning**: `monitoring/grafana/provisioning/` auto-configures the Prometheus datasource (`http://prometheus:9090`) and loads `noc-telemetry-overview.json` on startup with zero manual setup.

---

## 4. Tech Stack & Validated Lab Environment

### Python Dependencies (`requirements.txt`)
| Package | Pinned Version | Role |
|---|---|---|
| `fastapi` | `0.164.0` | ASGI web framework, REST API, and native WebSocket server |
| `uvicorn[standard]` | `0.54.0` | High-performance ASGI server |
| `websockets` | `17.4` | WebSocket protocol support |
| `icmplib` | `3.0.4` | Asynchronous ICMP Ping (`async_ping`) |
| `pysnmp-lextudio` | `6.3.0` | Asynchronous SNMPv2c client (`pysnmp.hlapi.asyncio.getCmd`) |
| `prometheus-client` | `0.26.0` | Prometheus `Gauge` instrumentation and OpenMetrics/text exposition |
| `python-dotenv` | `1.2.4` | Environment variable management from `.env` |
| `jinja2` | `3.1.6` | HTML template rendering (`templates/dashboard.html`) |
| `pytest` / `pytest-asyncio` | `9.2.0` / `1.5.0` | Automated unit, contract, and async integration test suite |
| `httpx` | `0.28.1` | Async ASGI test client |
| `jsonschema` | `4.26.0` | JSON Schema Draft 2020-12 payload contract validation |

### Validated Real-Lab Topology (GNS3 + VMware Workstation)
Validated live against 3 **Cisco IOSv 15.9(3)M6** routers running **OSPF** and **SNMPv2c**:

| Node ID | Role | IPv4 Address | Monitored Interfaces (`ifIndex`) |
|---|---|---|---|
| **`R1-Core`** | `core` | `192.168.76.10` | `GigabitEthernet0/1` (`ifIndex = 2`) $\rightarrow$ `R2-Dist`<br/>`GigabitEthernet0/2` (`ifIndex = 3`) $\rightarrow$ `R3-Edge` |
| **`R2-Dist`** | `distribution` | `10.0.12.2` | `GigabitEthernet0/1` (`ifIndex = 2`) $\rightarrow$ `R1-Core` (`link-r1-r2`) |
| **`R3-Edge`** | `edge` | `10.0.13.2` | `GigabitEthernet0/1` (`ifIndex = 2`) $\rightarrow$ `R1-Core` (`link-r1-r3`) |

---

## 5. Repository Structure

```text
NOC-Telemetry-Dashboard/
├── main.py                          # FastAPI app, REST endpoints, /metrics, WebSocket manager & lifespan loop
├── telemetry_engine.py              # Settings, calculate_kbps, RealPoller, SimulatedPoller, PrometheusMetrics
├── topology_config.py               # Node/Edge/Interface dataclasses, default topology & JSON loader
├── test_telemetry.py                # 41 automated tests (unit, contract, /metrics, REST, WS & SRE artifacts)
├── templates/
│   └── dashboard.html               # Cyber-NOC Tactical Command Center HTML5 UI
├── static/
│   ├── css/
│   │   └── noc_theme.css            # Dark abyssal theme, blueprint grid, radar sweep & tactical switches
│   └── js/
│       └── noc_dashboard.js         # WS client (exponential backoff), Cytoscape SVGs, tooltip & Chart.js
├── docs/
│   └── images/                      # End-to-end visual walkthrough screenshots (1–7)
├── monitoring/
│   ├── prometheus.yml               # 5s scrape job targeting noc-dashboard:8000/metrics
│   └── grafana/
│       ├── provisioning/
│       │   ├── datasources/datasource.yml
│       │   └── dashboards/dashboards.yml
│       └── dashboards/noc-telemetry-overview.json
├── terraform/
│   ├── versions.tf                  # Terraform >= 1.5.0 & hashicorp/aws ~> 5.0
│   ├── variables.tf                 # Region, Free Tier instance type, SSH/Dashboard CIDRs, repo URL
│   ├── main.tf                      # VPC, Public Subnet, IGW, Route Table, Security Group, EC2
│   ├── outputs.tf                   # Public IP & ready-to-open URLs (NOC, Grafana, Prometheus)
│   ├── user_data.sh.tftpl           # Installs Docker/Compose, clones repo & starts stack in simulation mode
│   └── terraform.tfvars.example     # Safe template for deployment variables
├── .github/
│   └── workflows/
│       └── ci.yml                   # GitHub Actions CI: pytest, Docker Compose/build & Terraform validate
├── Dockerfile                       # Lightweight python:3.12-slim image running as non-root appuser
├── .dockerignore                    # Excludes venv, secrets, specs & IaC artifacts from image context
├── docker-compose.yml               # Multi-container stack: noc-dashboard + prometheus + grafana
├── requirements.txt                 # Pinned Python dependencies
├── pytest.ini                       # Pytest configuration (asyncio_mode = auto)
├── ARCHITECTURE.md                  # Architecture & payload specifications
├── RULES.md                         # Engineering & async governance rules
├── .env.example                     # Environment variable template (no real secrets)
└── .gitignore                       # Ignores .env, venv/, __pycache__/ and Terraform state files
```

---

## 6. Installation & Quickstart

### 6.1. Local Python Setup

**Windows (PowerShell):**
```powershell
git clone https://github.com/mgc-cloud17/NOC-Telemetry-Dashboard.git
cd NOC-Telemetry-Dashboard
python -m venv venv
.\venv\Scripts\Activate.ps1
.\venv\Scripts\pip.exe install -r requirements.txt
Copy-Item .env.example .env
```

**Linux / macOS:**
```bash
git clone https://github.com/mgc-cloud17/NOC-Telemetry-Dashboard.git
cd NOC-Telemetry-Dashboard
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

> **Operating Modes & ICMP Permissions:**
> - **Simulator Mode (`SIMULATION_MODE=true`)**: Works out-of-the-box with zero external dependencies and enables the **Fault Injection** dock in the UI.
> - **Real Lab Mode (`SIMULATION_MODE=false`)**: Requires IP reachability to `192.168.76.10`, `10.0.12.2`, and `10.0.13.2` plus the configured `SNMP_COMMUNITY`. On Windows, raw ICMP sockets may require running PowerShell as **Administrator** with `ICMP_PRIVILEGED=true`.

Run the automated test suite (`41 passed`, no lab or Docker required):
```powershell
.\venv\Scripts\pytest.exe -v
```

Start the FastAPI server locally:
```powershell
.\venv\Scripts\uvicorn.exe main:app --host 127.0.0.1 --port 8000
```
Open **`http://127.0.0.1:8000`** in your browser.

---

### 6.2. Containerized Observability Stack (Docker Compose)

Launch **FastAPI + Prometheus + Grafana** with a single command (`SIMULATION_MODE=true` by default inside containers):

```bash
docker compose up -d --build
```

- **Cyber-NOC Dashboard**: `http://localhost:8000`
- **Prometheus**: `http://localhost:9090` (target `noc-telemetry` scraping `/metrics` every `5s`)
- **Grafana**: `http://localhost:3000` (default credentials: `admin` / `admin`, **NOC Telemetry Overview** dashboard pre-loaded)

Verify the container runs as non-root `appuser`:
```bash
docker compose exec noc-dashboard id
```

---

### 6.3. AWS Free Tier Provisioning (Terraform)

The `terraform/` module provisions a dedicated **VPC**, **Public Subnet**, **Internet Gateway**, **Route Table**, **Security Group** (ports `8000`, `3000`, `9090`, and `22` restrictable via `ssh_cidr`), and an **Ubuntu 24.04 LTS EC2 instance** (`t3.micro` / `t2.micro`) that automatically installs Docker, clones the repository, and starts the full stack:

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # Set ssh_cidr to <YOUR_IP>/32 and key_name if needed
terraform init
terraform validate
terraform apply
```

After `apply` completes, Terraform outputs `noc_dashboard_url`, `grafana_url`, and `prometheus_url`.

---

## 7. REST API, Prometheus & WebSocket Contracts

### 7.1. REST Endpoints (`main.py`)

| Method | Path | HTTP Codes | Description |
|---|---|---|---|
| `GET` | `/` | `200` | Renders the Cyber-NOC Tactical Command Center (`templates/dashboard.html`). |
| `GET` | `/api/topology` | `200` | Returns static topology (`nodes` and `edges` with IPs, roles, positions, and `if_index`). |
| `GET` | `/api/config` | `200` | Returns public UI config: `{"simulation": bool, "poll_interval_seconds": float}`. |
| `GET` | `/api/telemetry/latest` | `200`, `503` | Returns the latest telemetry snapshot, or `503` before the first poll completes. |
| `GET` | `/api/events` | `200` | Lists up to 100 recent state-transition events (newest first). |
| `GET` | `/metrics` | `200` | Exposes Prometheus `Gauge` metrics in standard text format (`CONTENT_TYPE_LATEST`). |
| `POST` | `/api/simulate/toggle-node/{node_id}` | `200`, `404`, `409` | Toggles simulated outage/recovery for a node, propagates to links, and broadcasts via WS (`409` if `SIMULATION_MODE=false`). |
| `POST` | `/api/simulate/toggle-link/{edge_id}` | `200`, `404`, `409` | Toggles simulated outage/recovery for a link and broadcasts immediately via WS (`409` if `SIMULATION_MODE=false`). |

### 7.2. WebSocket Stream (`ws://<host>:<port>/ws/telemetry`)

Upon connection, clients immediately receive the latest cached snapshot followed by periodic broadcasts every `POLL_INTERVAL_SECONDS` (or instant broadcasts on simulation toggles). Validated against `specs/001-noc-telemetry-dashboard/contracts/telemetry-message.schema.json`:

```json
{
  "type": "telemetry",
  "timestamp": "2026-12-04T19:00:00Z",
  "simulation": false,
  "nodes": [
    {
      "id": "R1-Core",
      "status": "up",
      "latency_ms": 3.33,
      "packet_loss": 0.0,
      "cpu_percent": 4.0,
      "bw_in_kbps": 1420.5,
      "bw_out_kbps": 980.2
    }
  ],
  "edges": [
    {
      "id": "link-r1-r2",
      "status": "up",
      "oper_status": 1,
      "bw_in_kbps": 810.4,
      "bw_out_kbps": 540.1
    }
  ],
  "events": [
    {
      "id": 1,
      "timestamp": "2026-12-04T19:00:00Z",
      "element_type": "edge",
      "element_id": "link-r1-r2",
      "kind": "down",
      "previous": "up",
      "current": "down",
      "message": "Enlace link-r1-r2 caído (sin respuesta o interfaz down)"
    }
  ]
}
```

---

## 8. Automated Testing & CI Pipeline

The test suite in [`test_telemetry.py`](test_telemetry.py) runs **41 automated tests** via `pytest` and `pytest-asyncio`:
- **Throughput & Counter Wrap (`calculate_kbps`)**: Nominal deltas, 32-bit rollover (`2**32`), missing baseline samples, non-positive deltas, and ceiling spike filtering.
- **Topology Validation**: Integrity checks for duplicate IDs, invalid IPv4 addresses, self-loops, missing node references, and JSON loading.
- **State Machine Boundary Matrix**: Parametrized threshold verification (`149.9` vs `150.0 ms` latency, `0%–100%` loss, `84.9%` vs `85.0%` CPU, partial SNMP failures, and multi-interface vs single-interface behavior).
- **Async Real & Simulated Pollers**: Mocked ICMP/SNMP concurrency isolation (`asyncio.gather` timeout enforcement), 4-cycle SNMP jitter grace window, instant `down` detection on `ifOperStatus != 1`, and JSON Schema validation.
- **REST, WebSocket & Prometheus `/metrics`**: HTTP `200`/`404`/`409`/`503` coverage, multi-client WebSocket broadcast and clean disconnect handling, isolated `CollectorRegistry` validation, and structural integrity checks for Docker, Grafana JSON, and Terraform files.

**GitHub Actions CI (`.github/workflows/ci.yml`)** automatically runs `pytest -v`, `docker compose config -q` + `docker build`, and `terraform fmt -check` + `terraform init -backend=false` + `terraform validate` on every push and pull request to `main`.
