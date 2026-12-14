# Propuesta #61 · Luis · viernes 18:40 · «Ajustes de la tienda»
# (Copia este fichero a infra/ en una rama para el acto de la propuesta del viernes.)

variable "admin_password" {
  default = "Sandias2026!"
}

# Para entrar rápido desde casa este fin de semana
resource "oci_core_security_list" "admin" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.red.id
  display_name   = "acceso-admin"

  ingress_security_rules {
    protocol = "6"
    source   = "0.0.0.0/0"
    tcp_options {
      min = 22
      max = 22
    }
  }
}
