#!/usr/bin/env python3
"""Descarga la NEPLAN App (ClickOnce) del servidor oficial y verifica cada archivo.

Uso: bajar_neplan.py CARPETA_DESTINO
Imprime en la última línea el nombre del ejecutable.
"""
import base64
import hashlib
import sys
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path, PurePosixPath

BASE = "https://demo.neplan.ch/NEPLAN360_Student/NeplanAppSetup/"


def etiqueta(e):
    return e.tag.split("}")[-1]


def bajar(ruta):
    error = None
    for _ in range(3):
        try:
            with urllib.request.urlopen(BASE + urllib.parse.quote(ruta), timeout=120) as r:
                return r.read()
        except OSError as e:
            error = e
    raise RuntimeError(f"no se pudo bajar {ruta}: {error}")


def componentes(raiz):
    """(ruta, tamaño, algoritmo, hash) de cada archivo que lista un manifiesto."""
    for e in raiz.iter():
        clave = {"dependentAssembly": "codebase", "file": "name"}.get(etiqueta(e))
        ruta = e.get(clave) if clave else None
        if not ruta:
            continue
        ruta = ruta.replace("\\", "/")
        if PurePosixPath(ruta).is_absolute() or ".." in ruta.split("/") or ":" in ruta:
            raise RuntimeError(f"ruta insegura en el manifiesto: {ruta}")
        alg = next(x.get("Algorithm") for x in e.iter() if etiqueta(x) == "DigestMethod")
        val = next(x.text for x in e.iter() if etiqueta(x) == "DigestValue")
        yield ruta, int(e.get("size")), alg.split("#")[-1], val


def verificar(datos, ruta, tam, alg, esperado):
    real = base64.b64encode(hashlib.new(alg, datos).digest()).decode()
    if len(datos) != tam or real != esperado:
        raise RuntimeError(f"el hash no coincide: {ruta}")


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    destino = Path(sys.argv[1])

    despliegue = ET.fromstring(bajar("NeplanApp.application"))
    manifiesto = next(componentes(despliegue))
    datos = bajar(manifiesto[0])
    verificar(datos, *manifiesto)
    app = ET.fromstring(datos)
    carpeta = manifiesto[0].rsplit("/", 1)[0]
    exe = next(e.get("file") for e in app.iter() if etiqueta(e) == "commandLine")
    lista = list(componentes(app))
    print(f"NEPLAN {carpeta}: {len(lista)} archivos, {sum(c[1] for c in lista) / 1e6:.0f} MB")

    def uno(c):
        contenido = bajar(f"{carpeta}/{c[0]}.deploy")
        verificar(contenido, *c)
        f = destino / c[0]
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_bytes(contenido)

    with ThreadPoolExecutor(6) as ex:
        list(ex.map(uno, lista))
    print("Todos los hashes coinciden.")
    print(exe)


if __name__ == "__main__":
    try:
        main()
    except RuntimeError as e:
        sys.exit(f"Error: {e}")
