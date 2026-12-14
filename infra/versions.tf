terraform {
  # El backend "oci" nativo (estado en Object Storage con bloqueo) existe desde Terraform 1.12
  required_version = ">= 1.12.0"

  required_providers {
    oci = {
      source  = "oracle/oci"
      version = "~> 7.0" # versión fijada: un cambio del proveedor no nos pilla por sorpresa
    }
  }

  # El estado vive en un bucket de OCI, compartido entre tu portátil y la cadena.
  # Los datos concretos (namespace, región) van en backend.hcl:
  #   terraform init -backend-config=backend.hcl
  backend "oci" {}
}
