output "instance_id" {
  description = "Identificador de la instancia EC2 aprovisionada."
  value       = aws_instance.noc_server.id
}

output "instance_public_ip" {
  description = "Dirección IP pública asignada a la instancia EC2."
  value       = aws_instance.noc_server.public_ip
}

output "noc_dashboard_url" {
  description = "URL pública del Cyber-NOC Telemetry Dashboard."
  value       = "http://${aws_instance.noc_server.public_ip}:8000"
}

output "grafana_url" {
  description = "URL pública de Grafana (dashboard NOC pre-aprovisionado)."
  value       = "http://${aws_instance.noc_server.public_ip}:3000"
}

output "prometheus_url" {
  description = "URL pública de Prometheus."
  value       = "http://${aws_instance.noc_server.public_ip}:9090"
}
