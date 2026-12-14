# Los dominios de disponibilidad se consultan a nivel de tenancy
data "oci_identity_availability_domains" "ads" {
  compartment_id = var.tenancy_ocid
}

# Última imagen de Ubuntu 24.04 compatible con la forma elegida
data "oci_core_images" "ubuntu" {
  compartment_id           = var.compartment_ocid
  operating_system         = "Canonical Ubuntu"
  operating_system_version = "24.04"
  shape                    = var.forma
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

locals {
  cloud_init = templatefile("${path.module}/cloud-init.yaml.tftpl", {
    version_web = var.version_web
    mensaje     = var.mensaje
    color       = var.color
    entorno     = var.entorno
  })
}

# En OCI el user_data solo se fija al crear la máquina. Esta pieza guarda su huella:
# si la página cambia, la máquina se SUSTITUYE (-/+), no se modifica. Es ganado, no mascota.
resource "terraform_data" "pagina" {
  input = sha256(local.cloud_init)
}

resource "oci_core_instance" "web" {
  count = var.copias

  compartment_id      = var.compartment_ocid
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[var.dominio_disponibilidad].name
  display_name        = "${local.nombre}-web-${count.index + 1}"
  shape               = var.forma
  freeform_tags       = merge(local.etiquetas, { version_web = var.version_web })

  # Al destruir o sustituir la máquina, su disco de arranque (50 GB) se borra con ella.
  # Si se conservara, cada sustitución dejaría un disco huérfano ocupando la capa gratuita (200 GB).
  preserve_boot_volume = false

  # Solo para las formas flexibles (A1): 1 OCPU y 6 GB, dentro de la capa gratuita
  dynamic "shape_config" {
    for_each = endswith(var.forma, ".Flex") ? [1] : []
    content {
      ocpus         = 1
      memory_in_gbs = 6
    }
  }

  create_vnic_details {
    subnet_id        = oci_core_subnet.publica.id
    assign_public_ip = true
    hostname_label   = "web${count.index + 1}"
  }

  source_details {
    source_type = "image"
    source_id   = data.oci_core_images.ubuntu.images[0].id
  }

  metadata = merge(
    { user_data = base64encode(local.cloud_init) },
    var.ssh_public_key == "" ? {} : { ssh_authorized_keys = var.ssh_public_key }
  )

  lifecycle {
    # Cambia la página -> máquina nueva (el plan lo dirá: "replaced as requested")
    replace_triggered_by = [terraform_data.pagina]

    # metadata: OCI no permite cambiarlo en una máquina viva; lo gestiona replace_triggered_by.
    # source_id: si Canonical publica una imagen nueva, no queremos sustituir la máquina
    # sin que nadie lo haya pedido (versión fijada al crear).
    ignore_changes = [metadata, source_details[0].source_id]
  }
}
