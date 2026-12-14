# Preparación (una sola vez, unos 45 minutos)

Hazlo con calma unos días antes del miércoles 16 y ensaya la demo completa al menos una vez. Todo cabe en la **capa gratuita** de OCI si trabajas en la **región de origen** de tu cuenta.

## 1. OCI: compartimento, identidad de la cadena y bucket del estado

**Compartimento.** *Identity & Security → Compartments → Create*: `demo-ua5`. Así todo lo de la demo queda separado de tu homelab, y la cadena no puede tocar nada más.

**Identidad de la cadena** (la «identidad por entorno» del tema 3). En el dominio *Default*:

1. Grupo `sandias-cadena`.
2. Usuario `github-sandias` (sin acceso a la consola), dentro del grupo.
3. En el usuario, *API keys → Add API key → Generate*. Descarga la clave privada y copia el bloque de configuración (user, fingerprint, tenancy, region).
4. Política en el compartimento raíz, `sandias-cadena-politica`:

```
Allow group sandias-cadena to manage virtual-network-family in compartment demo-ua5
Allow group sandias-cadena to manage instance-family in compartment demo-ua5
Allow group sandias-cadena to manage volume-family in compartment demo-ua5
Allow group sandias-cadena to manage object-family in compartment demo-ua5
Allow group sandias-cadena to read objectstorage-namespaces in tenancy
Allow group sandias-cadena to inspect compartments in tenancy
```

En el portátil puedes usar tu propio perfil de administrador (el `DEFAULT` de `~/.oci/config`). Es la diferencia que se cuenta en clase: **las personas, en local; la cadena, con su identidad limitada a un compartimento**.

**Bucket del estado.** *Storage → Buckets* en `demo-ua5` → `sandias-tfstate`, privado, **con versionado activado**. O desde la CLI:

```bash
oci os ns get                                   # tu namespace
oci os bucket create --compartment-id <OCID demo-ua5> --name sandias-tfstate --versioning Enabled
```

## 2. El portátil

- **Terraform ≥ 1.12**: `brew tap hashicorp/tap && brew install hashicorp/tap/terraform`. Apunta la versión con `terraform version`.
- **VS Code** con las extensiones *HashiCorp Terraform*, *GitHub Pull Requests* y *GitHub Actions*.
- **GitHub CLI**: `brew install gh && gh auth login`.
- Opcional: **OCI CLI** (`brew install oci-cli`).

```bash
cd infra
cp backend.hcl.example backend.hcl            # namespace, región
cp terraform.tfvars.example terraform.tfvars  # tenancy, compartimento demo-ua5, clave SSH
terraform init -backend-config=backend.hcl
terraform fmt -recursive && terraform validate

# Fichero de bloqueo de versiones para Mac y para las máquinas Linux de GitHub
terraform providers lock -platform=darwin_arm64 -platform=darwin_amd64 -platform=linux_amd64 -platform=windows_amd64
```

Sube `.terraform.lock.hcl` al repositorio. Sin el hash de `linux_amd64`, `terraform init` falla en GitHub Actions.

## 3. GitHub

**Repositorio público** `sandias-iac-oci` (en los planes Free, Pro y Team, los revisores obligatorios de un entorno solo funcionan en repositorios públicos). No hay ningún secreto en el código. Ten en cuenta que los comentarios del plan en las propuestas muestran OCIDs e IPs: no son credenciales, pero son visibles.

**Secretos** (*Settings → Secrets and variables → Actions → Secrets*), con los datos del usuario `github-sandias`:

| Secreto | Valor |
|---|---|
| `OCI_TENANCY_OCID` | OCID de la tenancy |
| `OCI_USER_OCID` | OCID del usuario `github-sandias` |
| `OCI_FINGERPRINT` | Huella de su clave API |
| `OCI_PRIVATE_KEY` | Contenido completo del `.pem`, incluidas las líneas BEGIN y END |

**Variables** (pestaña *Variables*):

| Variable | Ejemplo |
|---|---|
| `OCI_REGION` | `eu-madrid-1` |
| `OCI_NAMESPACE` | el de `oci os ns get` |
| `OCI_COMPARTMENT_OCID` | OCID de `demo-ua5` |
| `SSH_PUBLIC_KEY` | tu clave pública (opcional) |
| `TF_VERSION` | la misma que en el portátil, p. ej. `1.14.3` |

**Entorno** *Settings → Environments → New*: `produccion`. Marca *Required reviewers* y ponte a ti. Esa es la autorización humana antes de aplicar.

**Protección de `main`** (*Settings → Rules → Rulesets* o *Branches*):

- Exigir pull request antes de fusionar. Si estás solo, sin aprobaciones obligatorias: GitHub no deja aprobar una propuesta propia.
- Exigir que pase la comprobación **`plan`** (aparece en la lista tras la primera propuesta).

**Etiquetas**:

```bash
gh label create destruye-ok --color B60205 --description "La propuesta destruye o sustituye recursos a propósito"
gh label create deriva --color FBCA04 --description "Diferencia entre el código y OCI"
```

## 4. Ensayo (el día antes)

Recorre `GUION_DEMO.md` entero y cronométralo. Además:

- Graba la pantalla del ensayo con QuickTime (*Archivo → Nueva grabación de pantalla*). Es el plan B si falla la red del aula.
- Al terminar, **destruye todo** con el flujo *Destruir* y comprueba en la consola que `demo-ua5` queda vacío (salvo el bucket del estado).
- Si OCI responde `Out of host capacity` con la E2.1.Micro, prueba `dominio_disponibilidad = 1` o `2`, o `forma = "VM.Standard.A1.Flex"`.

## Cosas que conviene saber

- **Capa gratuita:** dos VM.Standard.E2.1.Micro en total en la tenancy (las de tu homelab cuentan), en la región de origen; 200 GB de disco entre arranque y bloque (cada máquina gasta 50); Object Storage de 20 GB y 50.000 peticiones al mes. Ampere A1: 2 OCPU y 12 GB al mes en total, compartidos con el homelab. Por eso `copias` está limitado a 2, y conviene usar la E2.1.Micro.
- **Cambiar la página sustituye la máquina.** OCI no deja cambiar el `user_data` de una máquina viva, así que `terraform_data.pagina` fuerza la sustitución. La máquina nueva tiene **otra IP**: en clase se aprovecha (es ganado, no mascota) y la URL nueva aparece en el resumen de la ejecución.
- **La página tarda 2-3 minutos** en responder tras crear la máquina (instalar nginx en una micro).
- **Estado compartido:** el portátil y la cadena usan el mismo `sandias-tfstate`. Si lanzas `terraform plan` en local mientras la cadena aplica, verás el error de bloqueo. Está previsto en la demo.
- Nada de esto lo he podido ejecutar contra OCI desde aquí. El ensayo es el primer `terraform validate` y `apply` reales: si algo falla, el mensaje de Terraform suele decir exactamente qué.
