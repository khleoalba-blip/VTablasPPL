# -*- coding: utf-8 -*-
"""Version especifica de Georgia. Para cualquier otra serie usa
`tool/investigar_celda.py`, que hace lo mismo con estado y turno
como argumentos. Las cifras no se escriben aqui: cambian con los
datos.

Si es una senal real, tiene que aparecer en las dos mitades de la serie y
tambien en el turno hermano (GA_E y GA_N). Si solo aparece en una mitad, es
ruido. Se prueba con permutacion, que no depende de tablas densas.
"""
import json
import math
import random
import collections
import sys

RUTA = sys.argv[1] if len(sys.argv) > 1 else "assets/data/sorteos_seed.json"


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
        n3 = "".join(partes)
        series[(r["state"], r["draw"])].append(
            (anio(r["date"]), int(r["date"][3:5]), int(r["date"][:2]), int(n3[1:]))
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


def permutacion(valores, semilla=11, barajas=4000):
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


def main():
    series = cargar(RUTA)

    print("== GA_M completa y por mitades ==")
    for etiqueta, turnos in [
        ("todas", ["M"]),
        ("1a mitad", ["M"]),
        ("2a mitad", ["M"]),
    ]:
        for turno in turnos:
            filas = series[("GA", turno)]
            if etiqueta == "1a mitad":
                filas = filas[: len(filas) // 2]
            elif etiqueta == "2a mitad":
                filas = filas[len(filas) // 2 :]
            decenas = [f // 10 for _, _, _, f in filas]
            g, p = permutacion(decenas)
            print(f"GA_{turno} {etiqueta:9} n={len(decenas):6d} G={g:7.1f} p={p:6.4f}")

    print()
    print("== turnos hermanos de Georgia (decena -> decena, serie completa) ==")
    for turno in ["M", "E", "N"]:
        filas = series[("GA", turno)]
        decenas = [f // 10 for _, _, _, f in filas]
        g, p = permutacion(decenas)
        print(f"GA_{turno} n={len(decenas):6d} G={g:7.1f} p={p:6.4f}")

    print()
    print("== control: los otros estados, mismo test ==")
    for estado in ["FL", "NY"]:
        for turno in ["M", "E"]:
            filas = series[(estado, turno)]
            decenas = [f // 10 for _, _, _, f in filas]
            g, p = permutacion(decenas)
            print(f"{estado}_{turno} n={len(decenas):6d} G={g:7.1f} p={p:6.4f}")

    print()
    print("Lectura: una senal real se repite en las dos mitades y en los hermanos.")
    print("Catorce comparaciones con p<0,05 producen 0,7 falsos positivos por azar.")


if __name__ == "__main__":
    main()
