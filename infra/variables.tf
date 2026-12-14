# ------------------------------------------------------------ dónde
variable "region" {
  description = "Región de OCI (la región de origen de la cuenta, para usar la capa gratuita)"
  type        = string
}

variable "tenancy_ocid" {
  description = "OCID de la tenancy (para consultar los dominios de disponibilidad)"
  type        = string
}

variable "compartment_ocid" {
  description = "OCID del compartimento de la demo (p. ej. demo-ua5)"
  type        = string
}

variable "perfil_oci" {
  description = "Perfil de ~/.oci/config con las credenciales"
  type        = string
  default     = "DEFAULT"
}

variable "ssh_public_key" {
  description = "Clave pública SSH para entrar en las máquinas (opcional en la demo)"
  type        = string
  default     = ""
}

variable "mi_ip" {
  description = "Tu IP pública en formato CIDR (x.x.x.x/32) para permitir SSH. Vacío = sin SSH"
  type        = string
  default     = ""
}

# ------------------------------------------------------------ qué
variable "entorno" {
  description = "Nombre del entorno: aparece en nombres, etiquetas y en la página"
  type        = string
  default     = "demo"
}

variable "copias" {
  description = "Número de máquinas web"
  type        = number
  default     = 1

  validation {
    condition     = var.copias >= 1 && var.copias <= 2
    error_message = "La capa gratuita permite 2 máquinas VM.Standard.E2.1.Micro: copias debe ser 1 o 2."
  }
}

variable "forma" {
  description = "Forma de la máquina. VM.Standard.E2.1.Micro (AMD) o VM.Standard.A1.Flex (Arm), ambas en la capa gratuita"
  type        = string
  default     = "VM.Standard.E2.1.Micro"
}

variable "dominio_disponibilidad" {
  description = "Índice del dominio de disponibilidad (0, 1, 2). En regiones con varios, la E2.1.Micro solo existe en uno"
  type        = number
  default     = 1 # Frankfurt: la E2.1.Micro solo existe en el AD-2 (índice 1)
}

# ------------------------------------------------------------ la página (web.auto.tfvars)
variable "version_web" {
  description = "Versión que muestra la página"
  type        = string
}

variable "mensaje" {
  description = "Titular de la página"
  type        = string
}

variable "color" {
  description = "Color de fondo de la página (CSS)"
  type        = string
}

# ------------------------------------------------------------ etiquetas comunes
variable "responsable" {
  description = "Quién responde de estos recursos"
  type        = string
  default     = "profesor-ua5"
}
