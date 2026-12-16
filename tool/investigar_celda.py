# -*- coding: utf-8 -*-
"""Investiga una celda concreta: <ESTADO> <TURNO> decena -> decena.

    python tool/investigar_celda.py assets/data/sorteos_seed.json FL M

La prueba de memoria se corre sobre 14 comparaciones (7 series x 2), así que
siempre asoma alguna con p < 0,05: con 14 pruebas se esperan 0,7 falsos
positivos por azar. Este script hace lo que hay que hacer antes de creerle a
esa celda: partir la serie en mitades y mirar los turnos hermanos del mismo
estado. Una señal real se repite en las dos mitades y en los hermanos.
"""
import collections
import json
import math
import random
import sys

RUTA = sys.argv[1] if len(sys.argv) > 1 else "assets/data/sorteos_seed.json"
ESTADO = (sys.argv[2] if len(sys.argv) > 2 else "GA").upper()
TURNO = (sys.argv[3] if len(sys.argv) > 3 else "M").upper()
BARAJAS = 4000


def anio(fecha):
    dos = int(fecha[6:8])
    return 1900 + dos if dos >= 70 else 2000 + dos


def cargar(ruta):
    crudo = json.load(open(ruta, encoding="utf-8"))
    series = collections.defaultdict(list)
    for r in crudo:
        partes = r["numbers"].split("-")
        if len(partes) != 3:
            continue
        series[(r["state"], r["draw"])].append(
            (
                anio(r["date"]),
                int(r["date"][3:5]),
                int(r["date"][:2]),
                int("".join(partes)[1:]),
            )
        )
    for clave in series:
        series[clave].sort()
    return series


def g_stat(a, b, k):
    n = len(a)
    tabla = collections.Counter(zip(a, b))
    ca = collections.Counter(a)
    cb = collections.Counter(b)
    g = 0.0
    for i in range(k):
        if not ca.get(i):
            continue
        for j in range(k):
            if not cb.get(j):
                continue
            e = ca[i] * cb[j] / n
            o = tabla.get((i, j), 0)
            if o and e:
                g += 2 * o * math.log(o / e)
    return g


def permutacion(valores, semilla=11, barajas=BARAJAS):
    random.seed(semilla)
    a, b = valores[:-1], valores[1:]
    obs = g_stat(a, b, 10)
    idx = list(range(len(a)))
    extremos = 0
    for _ in range(barajas):
        random.shuffle(idx)
        if g_stat([a[i] for i in idx], b, 10) >= obs:
            extremos += 1
    return obs, extremos / barajas


def decenas(filas):
    return [f // 10 for _, _, _, f in filas]


def main():
    series = cargar(RUTA)
    filas = series[(ESTADO, TURNO)]
    if not filas:
        raise SystemExit(f"no hay datos para {ESTADO}_{TURNO}")

    print(f"== {ESTADO}_{TURNO} completa y por mitades ==")
    for etiqueta, sub in (
        ("todas", filas),
        ("1a mitad", filas[: len(filas) // 2]),
        ("2a mitad", filas[len(filas) // 2 :]),
    ):
        g, p = permutacion(decenas(sub))
        print(f"{ESTADO}_{TURNO} {etiqueta:9} n={len(sub):6d} G={g:7.1f} p={p:6.4f}")

    print()
    print(f"== turnos hermanos de {ESTADO} ==")
    for (estado, turno), datos in sorted(series.items()):
        if estado != ESTADO or turno == TURNO:
            continue
        g, p = permutacion(decenas(datos))
        print(f"{estado}_{turno} n={len(datos):6d} G={g:7.1f} p={p:6.4f}")

    print()
    print("Lectura: una senal real se repite en las dos mitades y en los hermanos.")
    print("Catorce comparaciones con p<0,05 producen 0,7 falsos positivos por azar.")


if __name__ == "__main__":
    main()
