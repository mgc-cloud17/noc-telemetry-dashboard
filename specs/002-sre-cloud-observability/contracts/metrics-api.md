# Contrato HTTP: `GET /metrics` (Prometheus)

## Endpoint
- **Método y ruta**: `GET /metrics`
- **Código de éxito**: `200 OK`
- **Content-Type**: `text/plain; version=1.0.0; charset=utf-8` (expuesto vía `prometheus_client.CONTENT_TYPE_LATEST` en `prometheus-client==0.26.0`)
- **Comportamiento**: lee el `CollectorRegistry` en memoria actualizado al final de cada ciclo de sondeo. Nunca ejecuta ICMP ni SNMP bajo demanda.

## Series Publicadas

```text
# HELP noc_node_status Estado operativo del nodo (1=up, 0.5=degraded, 0=down)
# TYPE noc_node_status gauge
noc_node_status{ip="192.168.76.10",node="R1-Core",role="core"} 1.0

# HELP noc_icmp_latency_ms Latencia promedio ICMP del nodo en milisegundos
# TYPE noc_icmp_latency_ms gauge
noc_icmp_latency_ms{ip="192.168.76.10",node="R1-Core",role="core"} 2.4

# HELP noc_icmp_packet_loss_percent Porcentaje de pérdida de paquetes ICMP del nodo
# TYPE noc_icmp_packet_loss_percent gauge
noc_icmp_packet_loss_percent{ip="192.168.76.10",node="R1-Core",role="core"} 0.0

# HELP noc_node_cpu_percent Uso de CPU del nodo en porcentaje
# TYPE noc_node_cpu_percent gauge
noc_node_cpu_percent{ip="192.168.76.10",node="R1-Core",role="core"} 18.5

# HELP noc_interface_bandwidth_kbps Tasa de tráfico de la interfaz en Kbps
# TYPE noc_interface_bandwidth_kbps gauge
noc_interface_bandwidth_kbps{direction="in",edge_id="link-r1-r2",interface="GigabitEthernet0/1",node="R1-Core"} 1850.0
noc_interface_bandwidth_kbps{direction="out",edge_id="link-r1-r2",interface="GigabitEthernet0/1",node="R1-Core"} 1120.0
```
