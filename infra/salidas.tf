output "urls" {
  description = "Dirección de cada máquina web (tarda 2-3 minutos en responder tras crearla)"
  value       = [for m in oci_core_instance.web : "http://${m.public_ip}"]
}

output "maquinas" {
  description = "Nombre e IP de cada máquina"
  value       = { for m in oci_core_instance.web : m.display_name => m.public_ip }
}

output "bucket_pedidos" {
  value = oci_objectstorage_bucket.pedidos.name
}
