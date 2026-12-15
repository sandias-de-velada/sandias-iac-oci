data "oci_objectstorage_namespace" "ns" {}

# Un almacén privado para los pedidos: no se ve desde internet, se ve en la consola.
resource "oci_objectstorage_bucket" "pedidos" {
  compartment_id = var.compartment_ocid
  namespace      = data.oci_objectstorage_namespace.ns.namespace
  name           = "${local.nombre}-pedidos"
  access_type    = "NoPublicAccess"
  versioning     = "Enabled"
  freeform_tags  = local.etiquetas
}

resource "oci_objectstorage_object" "leeme" {
  namespace                  = data.oci_objectstorage_namespace.ns.namespace
  bucket                     = oci_objectstorage_bucket.pedidos.name
  object                     = "LEEME.txt"
  content_type               = "text/plain; charset=utf-8"
  delete_all_object_versions = true
  content                    = <<-EOT
    Almacén de pedidos de SandiasDeVelada (${var.entorno}).
    Creado y gestionado con Terraform desde el repositorio sandias-iac-oci.
    No lo toques desde la consola: cualquier cambio a mano es deriva.
  EOT
}
