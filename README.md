# 🍉 sandias-iac-oci

La tienda de **SandiasDeVelada** descrita como código, desplegada en **Oracle Cloud (capa gratuita)** con **Terraform** y aplicada por una **cadena en GitHub Actions**. Es la demo de la Unidad 5 de *Fundamentos de Computación en Cloud*.

```
 tu portátil (VS Code)                GitHub                                  Oracle Cloud
 ─────────────────────   git push    ───────────────────────────────          ────────────────────────────
  infra/*.tf          ─────────────▶  Propuesta (pull request)                  compartimento demo-ua5
  terraform plan/apply                 ├ formato y sintaxis                       ├ VCN + subred + reglas
        │                              ├ plan publicado en la propuesta           ├ 1-2 máquinas E2.1.Micro
        │                              └ reglas de la casa (cadena/reglas.py)     │   con nginx y la página
        │                             merge en main                              └ bucket privado de pedidos
        │                              └ Aplicar: espera autorización ──────────▶
        │                                 del entorno «produccion»
        └──────────── estado compartido y bloqueado: bucket sandias-tfstate ◀────┘
```

## Qué hay

| Carpeta | Qué contiene |
|---|---|
| `infra/` | La infraestructura: red, máquinas, almacén, salidas y la página (`cloud-init.yaml.tftpl`). Lo que se ve en la página está en `web.auto.tfvars`. |
| `cadena/reglas.py` | Las reglas de la casa: sin secretos escritos, sin SSH abierto a internet, etiquetas obligatorias y la destrucción anunciada. |
| `.github/workflows/` | `propuesta` (plan en cada PR), `aplicar` (al aceptar, con autorización), `destruir` (manual) y `deriva` (cada mañana). |
| `demo/viernes.tf` | La propuesta del viernes: lo que la cadena tiene que parar. |
| `docs/` | `PREPARACION.md` (una sola vez) y `GUION_DEMO.md` (la clase). |

## Trabajar desde el portátil

```bash
cd infra
cp backend.hcl.example backend.hcl            # namespace y región del estado
cp terraform.tfvars.example terraform.tfvars  # tenancy, compartimento, clave SSH
terraform init -backend-config=backend.hcl
terraform plan
terraform apply
```

Las credenciales se leen de `~/.oci/config`. No hay ninguna en el repositorio.

## Las reglas del juego

1. Nadie aplica en producción desde su portátil: **se abre una propuesta**.
2. La cadena publica el **plan** en la propuesta. Se lee, sobre todo lo que **destruye**.
3. Si el plan destruye o sustituye algo, la propuesta lleva la etiqueta **`destruye-ok`**.
4. Al aceptar, la cadena **espera una autorización** y aplica ella.
5. Lo que se cambie a mano en la consola aparecerá como **deriva** al día siguiente.
