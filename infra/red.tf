# ------------------------------------------------------------ red privada del entorno
resource "oci_core_vcn" "red" {
  compartment_id = var.compartment_ocid
  cidr_blocks    = ["10.50.0.0/16"]
  display_name   = "${local.nombre}-vcn"
  dns_label      = "sandias"
  freeform_tags  = local.etiquetas
}

resource "oci_core_internet_gateway" "salida" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.red.id
  display_name   = "${local.nombre}-igw"
  enabled        = true
  freeform_tags  = local.etiquetas
}

resource "oci_core_route_table" "rutas" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.red.id
  display_name   = "${local.nombre}-rutas"
  freeform_tags  = local.etiquetas

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.salida.id
  }
}

# ------------------------------------------------------------ qué puede entrar
resource "oci_core_security_list" "web" {
  compartment_id = var.compartment_ocid
  vcn_id         = oci_core_vcn.red.id
  display_name   = "${local.nombre}-web"
  freeform_tags  = local.etiquetas

  # La página, para todo el mundo
  ingress_security_rules {
    description = "HTTP publico"
    protocol    = "6" # TCP
    source      = "0.0.0.0/0"
    tcp_options {
      min = 80
      max = 80
    }
  }

  # SSH solo desde tu IP, y solo si la has indicado
  dynamic "ingress_security_rules" {
    for_each = var.mi_ip == "" ? [] : [var.mi_ip]
    content {
      description = "SSH solo desde la IP del profesor"
      protocol    = "6"
      source      = ingress_security_rules.value
      tcp_options {
        min = 22
        max = 22
      }
    }
  }

  egress_security_rules {
    description = "Salida a internet (paquetes)"
    protocol    = "all"
    destination = "0.0.0.0/0"
  }
}

resource "oci_core_subnet" "publica" {
  compartment_id    = var.compartment_ocid
  vcn_id            = oci_core_vcn.red.id
  cidr_block        = "10.50.1.0/24"
  display_name      = "${local.nombre}-publica"
  dns_label         = "publica"
  route_table_id    = oci_core_route_table.rutas.id
  security_list_ids = [oci_core_security_list.web.id]
  freeform_tags     = local.etiquetas
}
