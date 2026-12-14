locals {
  nombre = "sandias-${var.entorno}"

  # Las mismas etiquetas en todos los recursos (UA5 T01, apartado 2.2).
  # La cadena rechaza cualquier recurso nuevo que no las lleve.
  etiquetas = {
    entorno     = var.entorno
    sistema     = "tienda"
    responsable = var.responsable
    gestionado  = "terraform"
    repositorio = "sandias-iac-oci"
  }
}
# prueba de la cadena
