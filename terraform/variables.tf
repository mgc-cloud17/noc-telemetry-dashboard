variable "aws_region" {
  description = "Región de AWS donde se aprovisionará la infraestructura NOC."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefijo de nombres y etiquetas para los recursos AWS."
  type        = string
  default     = "noc-telemetry-dashboard"
}

variable "vpc_cidr" {
  description = "Bloque CIDR de la VPC dedicada."
  type        = string
  default     = "10.10.0.0/16"
}

variable "public_subnet_cidr" {
  description = "Bloque CIDR de la subred pública."
  type        = string
  default     = "10.10.1.0/24"
}

variable "instance_type" {
  description = "Tipo de instancia EC2 elegible para AWS Free Tier (t2.micro o t3.micro)."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = contains(["t2.micro", "t3.micro"], var.instance_type)
    error_message = "instance_type debe ser t2.micro o t3.micro para mantener elegibilidad AWS Free Tier."
  }
}

variable "ssh_cidr" {
  description = "CIDR autorizado para acceso SSH (puerto 22). Se recomienda restringir a <TU_IP_PUBLICA>/32."
  type        = string
  default     = "0.0.0.0/0"
}

variable "dashboard_cidr" {
  description = "CIDR autorizado para acceder al Dashboard NOC (8000), Grafana (3000) y Prometheus (9090)."
  type        = string
  default     = "0.0.0.0/0"
}

variable "key_name" {
  description = "Nombre del Key Pair SSH existente en AWS (opcional; dejar null si no se requiere SSH)."
  type        = string
  default     = null
}

variable "repo_url" {
  description = "URL del repositorio Git a clonar durante el bootstrap de la instancia EC2."
  type        = string
  default     = "https://github.com/mgc-cloud17/NOC-Telemetry-Dashboard.git"
}

variable "grafana_admin_password" {
  description = "Contraseña inicial de administrador para Grafana (definir vía TF_VAR_ o terraform.tfvars)."
  type        = string
  default     = "admin"
  sensitive   = true
}
