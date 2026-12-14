# Guion de la demo · UA5 · miércoles 16 de diciembre, 1:35–2:40

Demo real: el repositorio en GitHub, VS Code con su terminal, Terraform contra **Oracle Cloud** y la consola de OCI en pantalla. Siete actos, unos 47 minutos, con margen para preguntas. Cada acto enseña una idea de la presentación.

| Acto | Min | Qué se ve | Idea de la presentación |
|---|---|---|---|
| 1 · Así se ve | 6 | Los ficheros en VS Code | La infraestructura es texto (T01) |
| 2 · Desde el portátil | 10 | `init`, `plan` y `apply`, y la consola llenándose | El plan; el estado compartido (T01) |
| 3 · Otra vez | 3 | `apply` → *No changes*; la web verde | Idempotencia (T01) |
| 4 · La deriva | 6 | Un cambio en la consola y el plan que lo descubre | Deriva (T01) |
| 5 · La cadena | 14 | Rama, propuesta, plan comentado, `destruye-ok`, autorización y la web roja | Cadena, sustitución y bloqueo (T02 y T03) |
| 6 · La propuesta del viernes | 5 | Tres ❌ y el botón de fusionar bloqueado | Barreras (T03) |
| 7 · Destruir | 3 | Flujo *Destruir* y la consola vacía | Ciclo de vida y limpieza (T02) |

## Antes de clase (18:00)

- [ ] `demo-ua5` **vacío** en OCI, salvo `sandias-tfstate`.
- [ ] `main` actualizada en local: `git switch main && git pull`.
- [ ] `web.auto.tfvars` en la versión 1, verde.
- [ ] **VS Code**: el repositorio abierto, letra a 16-18 (`Cmd +`) y el terminal integrado en `infra/` con la letra grande.
- [ ] **Navegador** con cuatro pestañas:
  1. Consola de OCI en *Compute → Instances*, compartimento `demo-ua5`.
  2. *Networking → VCNs*.
  3. *Storage → Buckets → sandias-tfstate*.
  4. El repositorio de GitHub.
- [ ] `terraform plan` en local: tiene que salir «9 to add».
- [ ] La grabación del ensayo a mano por si falla la red.

---

## Acto 1 · Así se ve (6 min)

Recorre en VS Code, sin leer línea a línea:

- **`red.tf`**: la red, la salida a internet y la lista de seguridad. El 80 está abierto a todos; el 22, solo desde tu IP.
- **`maquinas.tf`**: `count = var.copias`, la imagen de Ubuntu y el bloque `lifecycle`. *«Si cambia la página, la máquina se sustituye: es ganado.»*
- **`web.auto.tfvars`**: tres líneas que deciden lo que se ve. *«Esto es lo que cambiaremos luego.»*
- **`locals.tf`**: las etiquetas que llevará todo (entorno, sistema, responsable).

> **Di:** «Esto es todo. No hay ningún manual con capturas: si mañana borro la cuenta, esto la vuelve a montar igual.»

## Acto 2 · Desde el portátil (10 min)

```bash
terraform init -backend-config=backend.hcl
```

Pestaña 3 de la consola: el bucket `sandias-tfstate`. *«El estado no vive en mi portátil: vive aquí, compartido y con bloqueo.»*

```bash
terraform plan
```

Lee el resumen: **9 to add**. Señala un `+` y el `known after apply` de la IP.

```bash
terraform apply      # escribe yes
```

Mientras crea (1-2 min), ve a la consola: la VCN aparece y la máquina pasa de *PROVISIONING* a *RUNNING*. Al terminar, en las salidas está la URL.

> **Di:** «Lo he lanzado desde mi portátil, con mis credenciales de administrador. Funciona, pero es exactamente lo que no queremos en producción. En el acto 5 lo arreglamos.»

## Acto 3 · Otra vez (3 min)

```bash
terraform apply
```

**No changes. Your infrastructure matches the configuration.**

> **Di:** «La pregunta del tema 1: ¿qué pasa si lo ejecuto dos veces? Nada. Eso es idempotencia.»

Abre la URL (si aún no responde, espera un minuto: está instalando nginx): **la página verde, versión 1**, con el nombre de la máquina.

## Acto 4 · La deriva (6 min)

*«Son las tres de la madrugada y Luis entra en la consola.»* En la consola: *Networking → VCN `sandias-demo-vcn` → Security Lists → `sandias-demo-web` → Add Ingress Rules*: origen `0.0.0.0/0`, puerto `8080`, descripción «pruebas Luis».

```bash
terraform plan
```

Terraform lo descubre: `~ update in-place` con la regla del 8080 marcada con `-`.

> **Pregunta a la clase:** «Si aplico, ¿qué pasa?» Revierte el cambio de Luis. «¿Y si fuera un arreglo de la urgencia?» Lo deshago sin saberlo. Ninguna de las dos opciones vale sin más.

Opcional (1 min): en GitHub, *Actions → Deriva → Run workflow*. Al rato aparece una incidencia **«🚨 Deriva detectada»** con la diferencia. *«Esto se ejecuta solo cada mañana a las 8:17.»*

Deshaz la deriva antes de seguir:

```bash
terraform apply      # yes: la regla del 8080 desaparece
```

## Acto 5 · La cadena (14 min)

*«Campaña de verano: nueva versión de la página. Ahora sí, como se debe.»*

```bash
git switch -c campana-verano
```

En VS Code, `web.auto.tfvars`:

```hcl
version_web = "2"
mensaje     = "Campaña de verano"
color       = "#C62828"
```

```bash
git commit -am "Campaña de verano: versión 2 de la página"
git push -u origin campana-verano
gh pr create --fill
gh pr view --web
```

En GitHub, la propuesta: la comprobación **plan** está en marcha (un minuto y medio). Mientras tanto, enseña la pestaña *Checks*: formato, sintaxis, plan y reglas.

Llega el comentario **🍉 Plan de Terraform**:

- **1 sustituir** y ❌ **Destrucción**: «el plan destruye `oci_core_instance.web[0]`».
- *«¿Por qué destruye, si solo he cambiado un color?»* Porque la página va dentro de la máquina, y en OCI eso solo se fija al crearla. Cambiar la página es **máquina nueva**.
- Despliega *Ver el plan completo* y busca `must be replaced`.

> **Di:** «La cadena no me deja seguir sin decir en voz alta que esto destruye algo.»

```bash
gh pr edit --add-label destruye-ok
```

La comprobación se repite: ⚠️ «anunciada con destruye-ok» y **✅**. Fusiona:

```bash
gh pr merge --squash --delete-branch
```

*Actions → Aplicar*: está **esperando** y aparece el botón amarillo *Review deployments*.

> **Di:** «La cadena está lista, pero la decisión de cuándo es humana. Yo autorizo; ella ejecuta.»

Pulsa *Review deployments → produccion → Approve and deploy*.

**Bloqueo (30 s, mientras aplica):** en el terminal local,

```bash
terraform plan
```

Sale **Error acquiring the state lock**, con quién lo tiene. *«Dos aplicaciones a la vez sobre el mismo estado: imposible.»*

En la consola de OCI, *Instances*: la máquina vieja pasa a **TERMINATING** y aparece otra en **PROVISIONING**. Al terminar, el resumen de la ejecución trae la URL nueva. **Otra IP**: *«Por eso, en producción, delante va un balanceador o un nombre DNS.»* A los dos o tres minutos: **la página roja, versión 2, otra máquina**.

## Acto 6 · La propuesta del viernes (5 min)

```bash
git switch main && git pull
git switch -c ajustes-viernes
cp ../demo/viernes.tf .
git add . && git commit -m "Ajustes de la tienda" && git push -u origin ajustes-viernes
gh pr create --title "Ajustes de la tienda" --body "Para entrar rápido desde casa este finde"
gh pr view --web
```

El comentario del plan trae **tres ❌**:

- **Secretos**: `admin_password` lleva la contraseña escrita.
- **SSH abierto**: el puerto 22 abierto a todo internet.
- **Etiquetas**: la lista de seguridad nueva no lleva entorno, sistema ni responsable.

El botón de fusionar está **bloqueado** por la comprobación `plan`.

> **Di:** «Ningún revisor cansado un viernes a las 18:40 tiene que darse cuenta: lo para la cadena en un minuto.»

Cierra la propuesta: `gh pr close --delete-branch`.

## Acto 7 · Destruir (3 min)

*Actions → Destruir → Run workflow*, escribe `DESTRUIR` → *Review deployments → Approve*. En la consola, todo pasa a *TERMINATED* y la VCN desaparece.

> **Di:** «Lo temporal se destruye. Nada de entornos «por si acaso» facturando: hoy sería gratis, pero en una cuenta de empresa no.»

Si vas justo de tiempo: `terraform destroy` en local (enseña «9 to destroy» y escribe `yes`).

---

## Si algo falla

| Síntoma | Qué hacer |
|---|---|
| `Out of host capacity` al crear la máquina | `dominio_disponibilidad = 1` o `2` en `terraform.tfvars`, o `forma = "VM.Standard.A1.Flex"` |
| La web no responde | Espera 2-3 min (está instalando nginx). Si no, la lista de seguridad (el 80) o `iptables` dentro de la máquina |
| `Error acquiring the state lock` cuando no toca | Una ejecución anterior se quedó a medias: `terraform force-unlock <ID>`, **solo** si estás seguro de que nadie más aplica |
| La propuesta falla en `init` en GitHub | Falta el hash de `linux_amd64` en `.terraform.lock.hcl` (mira la preparación, paso 2), o hay algún secreto o variable mal |
| Sin red en el aula | Pon la grabación del ensayo y cuenta lo mismo encima |

## Enlace con la presentación

- **Actos 2-4 → T01:** plan, estado compartido, idempotencia y deriva.
- **Acto 5 → T02 y T03:** sustitución inmutable (máquina nueva, otra IP), autorización humana antes de producción, bloqueo y destrucción anunciada.
- **Acto 6 → T03:** una propuesta peligrosa de viernes por la tarde, parada por la cadena (las tres barreras).
- **Acto 7 → T02:** apagar y limpiar.
