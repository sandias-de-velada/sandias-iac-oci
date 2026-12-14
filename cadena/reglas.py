#!/usr/bin/env python3
"""Reglas de la casa de SandiasDeVelada: las barreras de la cadena (UA5 T03, apartado 4).

Lee el código y el plan de Terraform en JSON (terraform show -json plan.bin) y comprueba:

  1. Secretos   : ninguna contraseña, token o clave escrita en los ficheros .tf/.tfvars
  2. SSH abierto: ninguna regla deja entrar al puerto 22 desde 0.0.0.0/0
  3. Etiquetas  : todo recurso que se crea o cambia lleva entorno, sistema y responsable
  4. Destrucción: si el plan destruye algo, la propuesta tiene que llevar la etiqueta destruye-ok

Escribe un informe en Markdown por la salida estándar. Termina con código 1 si alguna regla falla.

Uso:
  python3 cadena/reglas.py --codigo infra --plan infra/plan.json --etiquetas '["destruye-ok"]'
"""
import argparse
import json
import pathlib
import re
import sys

ETIQUETAS_OBLIGATORIAS = ("entorno", "sistema", "responsable")
ETIQUETA_DESTRUIR = "destruye-ok"
NOMBRE_SECRETO = re.compile(r"(password|passwd|contrasena|secret|secreto|token|api_key|private_key)", re.IGNORECASE)
INTERNOS = ("terraform_data",)  # piezas auxiliares de Terraform, no recursos de la nube
PATRON_SECRETO = re.compile(
    r'^\s*[\w-]*(password|passwd|contrasena|secret|secreto|token|api_key|private_key)[\w-]*\s*=\s*"([^"$]{4,})"',
    re.IGNORECASE)


def regla_secretos(carpeta):
    hallazgos = []
    for f in sorted(pathlib.Path(carpeta).rglob("*")):
        if f.suffix not in (".tf", ".tfvars") or ".terraform" in f.parts:
            continue
        variable = None
        for n, linea in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
            if linea.lstrip().startswith(("#", "//")):
                continue
            m = re.match(r'\s*variable\s+"([^"]+)"', linea)
            if m:
                variable = m.group(1)
            if variable and NOMBRE_SECRETO.search(variable) and re.match(r'\s*default\s*=\s*"[^"$]{4,}"', linea):
                hallazgos.append(f"`{f.name}`, línea {n}: la variable `{variable}` lleva la contraseña escrita")
                continue
            if PATRON_SECRETO.search(linea):
                hallazgos.append(f"`{f.name}`, línea {n}: valor literal en `{linea.split('=')[0].strip()}`")
    return hallazgos


def _reglas_entrada(after):
    for r in (after or {}).get("ingress_security_rules") or []:
        yield r


def _abre_22(regla):
    if regla.get("source") not in ("0.0.0.0/0", "::/0"):
        return False
    if regla.get("protocol") == "all":
        return True
    if str(regla.get("protocol")) != "6":
        return False
    tcp = regla.get("tcp_options") or []
    if not tcp:
        return True  # TCP sin rango de puertos = todos los puertos
    for t in tcp:
        lo, hi = t.get("min") or 1, t.get("max") or 65535
        if lo <= 22 <= hi:
            return True
    return False


def regla_ssh(cambios):
    hallazgos = []
    for c in cambios:
        acciones = c["change"]["actions"]
        if acciones in (["delete"], ["no-op"], ["read"]):
            continue
        after = c["change"].get("after") or {}
        if c["type"] == "oci_core_security_list":
            for r in _reglas_entrada(after):
                if _abre_22(r):
                    hallazgos.append(f"`{c['address']}` abre el puerto 22 a todo internet")
        if c["type"] == "oci_core_network_security_group_security_rule":
            if after.get("direction") == "INGRESS" and _abre_22(after):
                hallazgos.append(f"`{c['address']}` abre el puerto 22 a todo internet")
    return hallazgos


def regla_etiquetas(cambios):
    hallazgos = []
    for c in cambios:
        acciones = c["change"]["actions"]
        if not ("create" in acciones or "update" in acciones):
            continue
        after = c["change"].get("after") or {}
        if "freeform_tags" not in after and "freeform_tags" not in (c["change"].get("after_unknown") or {}):
            continue  # el recurso no admite etiquetas
        tags = after.get("freeform_tags") or {}
        faltan = [e for e in ETIQUETAS_OBLIGATORIAS if not tags.get(e)]
        if faltan:
            hallazgos.append(f"`{c['address']}` sin etiqueta: {', '.join(faltan)}")
    return hallazgos


def destrucciones(cambios):
    return [c["address"] for c in cambios if "delete" in c["change"]["actions"] and c["type"] not in INTERNOS]


def resumen(cambios):
    n = {"crear": 0, "cambiar": 0, "sustituir": 0, "destruir": 0}
    for c in cambios:
        if c["type"] in INTERNOS:
            continue
        a = c["change"]["actions"]
        if a == ["create"]:
            n["crear"] += 1
        elif a == ["update"]:
            n["cambiar"] += 1
        elif "delete" in a and "create" in a:
            n["sustituir"] += 1
        elif a == ["delete"]:
            n["destruir"] += 1
    return n


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--codigo", required=True, help="carpeta con los .tf")
    ap.add_argument("--plan", help="plan en JSON (terraform show -json)")
    ap.add_argument("--etiquetas", default="[]", help="etiquetas de la propuesta, en JSON")
    a = ap.parse_args()

    etiquetas_pr = set(json.loads(a.etiquetas or "[]") or [])
    cambios = []
    if a.plan:
        cambios = json.loads(pathlib.Path(a.plan).read_text(encoding="utf-8")).get("resource_changes", [])

    filas, fallos = [], 0

    def fila(nombre, hallazgos, ok_txt):
        nonlocal fallos
        if hallazgos:
            fallos += 1
            filas.append(f"| ❌ | **{nombre}** | " + "<br>".join(hallazgos) + " |")
        else:
            filas.append(f"| ✅ | {nombre} | {ok_txt} |")

    fila("Secretos", regla_secretos(a.codigo), "ningún valor literal")
    if a.plan:
        fila("SSH abierto", regla_ssh(cambios), "nadie abre el 22 a internet")
        fila("Etiquetas", regla_etiquetas(cambios), "entorno, sistema y responsable en todo")
        dest = destrucciones(cambios)
        if dest and ETIQUETA_DESTRUIR not in etiquetas_pr:
            fila("Destrucción", [f"el plan destruye {len(dest)}: " + ", ".join(f"`{d}`" for d in dest),
                                 f"si es intencionado, añade la etiqueta **{ETIQUETA_DESTRUIR}** a la propuesta"], "")
        elif dest:
            filas.append(f"| ⚠️ | Destrucción | anunciada con {ETIQUETA_DESTRUIR}: " + ", ".join(f"`{d}`" for d in dest) + " |")
        else:
            filas.append("| ✅ | Destrucción | el plan no destruye nada |")

    print("### Reglas de la casa\n")
    if a.plan:
        n = resumen(cambios)
        print(f"**Plan:** {n['crear']} crear · {n['cambiar']} cambiar · "
              f"**{n['sustituir']} sustituir** · **{n['destruir']} destruir**\n")
    print("| | Regla | Resultado |\n|---|---|---|")
    print("\n".join(filas))
    print()
    print("**Resultado: " + ("❌ la propuesta no pasa" if fallos else "✅ todo correcto") + "**")
    return 1 if fallos else 0


if __name__ == "__main__":
    sys.exit(main())
