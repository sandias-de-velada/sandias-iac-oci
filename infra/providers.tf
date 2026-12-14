# Las credenciales NO están aquí: el proveedor las lee de ~/.oci/config (perfil DEFAULT).
# En tu portátil, ese fichero es el tuyo. En GitHub Actions, la cadena lo escribe
# al empezar a partir de los secretos del repositorio y desaparece al terminar.
provider "oci" {
  region              = var.region
  config_file_profile = var.perfil_oci
}
