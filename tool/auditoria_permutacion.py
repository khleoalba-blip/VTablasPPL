# -*- coding: utf-8 -*-
"""Auditoría de aleatoriedad con prueba de permutación.

Complementa la auditoría que corre dentro de la app. La app usa chi-cuadrado
sobre tablas densas; aquí se agrega el nuldo por permutación, que es la única
forma correcta cuando la tabla es dispersa (por ejemplo, transiciones
100x100 con pocos casos por celda).

Solo depende de la biblioteca estándar.

    python tools/auditoria_permutacion.py assets/data/sorteos_seed.json
"""
import json
import math
import random
import sys
import collections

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


def chi2_cola(x, gl):
    """P(X > x) con Wilson-Hilferty: suficiente para tamizar señales."""
    if x <= 0:
        return 1.0
    z = ((x / gl) ** (1 / 3) - (1 - 2 / (9 * gl))) / math.sqrt(2 / (9 * gl))
    return 0.5 * math.erfc(z / math.sqrt(2))


def permutacion(valores, k, semilla=7, barajas=2000):
    random.seed(semilla)
    a = valores[:-1]
    b = valores[1:]
    observado = g_stat(a, b, k)
    indices = list(range(len(a)))
    extremos = 0
    for _ in range(barajas):
        random.shuffle(indices)
        if g_stat([a[i] for i in indices], b, k) >= observado:
            extremos += 1
    return observado, extremos / barajas


def main(ruta):
    series = cargar(ruta)
    print(f"{'serie':8} {'n':>7} {'decena->decena':>22} {'terminal->terminal':>22}")
    for (estado, turno), filas in sorted(series.items()):
        fijos = [f for _, _, _, f in filas]
        decenas = [f // 10 for f in fijos]
        terminales = [f % 10 for f in fijos]
        g1, p1 = permutacion(decenas, 10)
        g2, p2 = permutacion(terminales, 10)
        print(
            f"{estado + '_' + turno:8} {len(fijos):7d} "
            f"{g1:9.1f} p={p1:5.3f}      {g2:9.1f} p={p2:5.3f}"
        )

    print()
    print("H0: los sorteos son intercambiables (no hay memoria).")
    print("Un p alto significa que el orden no aporta información.")
    print()
    print(f"{'serie':8} {'fijo chi2':>10} {'gl':>4} {'p':>7}")
    for (estado, turno), filas in sorted(series.items()):
        fijos = [f for _, _, _, f in filas]
        n = len(fijos)
        conteo = collections.Counter(fijos)
        esperado = n / 100
        chi = sum((conteo.get(i, 0) - esperado) ** 2 / esperado for i in range(100))
        print(f"{estado + '_' + turno:8} {chi:10.1f} {99:4d} {chi2_cola(chi, 99):7.3f}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/data/sorteos_seed.json")
