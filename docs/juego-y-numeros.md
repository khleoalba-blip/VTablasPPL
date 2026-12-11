# Cómo se juega esto con números

Este documento explica en qué se basa la app cuando habla de dinero, de
atrasos y de «eficiencia». Está escrito para que se pueda discutir: cada
afirmación tiene su cuenta o su medición, y las dos se pueden repetir.

---

## 1. La cuenta que decide todo

Un fijo cubre 1 caso entre 100. Jugando `n` fijos con `m` por fijo:

- cuesta `n · m`
- si pega, la banca devuelve `m · p`, donde `p` es lo que paga por peso

La ganancia esperada es

```
E = (n/100) · m · p − n · m = n · m · (p/100 − 1)
```

El factor `n · m` se cancela al dividir por el costo, así que **el ROI depende
solo del pago**:

```
ROI = p/100 − 1
```

Con el pago estándar de 80 el ROI es **−20 %**: de cada 100 jugados vuelven 80.
Juegue 1 fijo o juegue 40, la pérdida esperada por peso es la misma.

Esto tiene tres consecuencias que la app muestra en la pestaña **Jugada**:

| Pregunta | Respuesta |
|---|---|
| ¿Cuántos fijos para no perder? | Ninguno: con pago 80 no hay cobertura que gane. |
| ¿Cuántos fijos para que pegar cubra el costo? | Menos de 80. |
| ¿Cuántos fijos para doblar el presupuesto al pegar? | Menos de 40. |

La centena pierde más: paga 400 con 1 caso entre 1000, así que su ROI es
**−60 %**, el triple que el fijo. Por eso la app la marca con aviso siempre.

### Lo que sí se puede elegir

La esperanza no se puede cambiar jugando distinto, pero la **forma del
resultado** sí:

| Cobertura | Probabilidad de pegar | Si pega, con 1.000 de presupuesto |
|---|---|---|
| 1 fijo | 1 % | gana 79.000 |
| 10 fijos | 10 % | gana 7.000 |
| 40 fijos | 40 % | gana 1.000 |
| 80 fijos | 80 % | empata |
| 100 fijos | 100 % | pierde 200 siempre |

Cubrir más pega más seguido y paga menos. Cubrir menos pega poco y paga mucho.
Ninguna de las dos cambia la esperanza: cambia cuánto aguanta la banca. Ese es
el dial real del jugador, y el simulador de la app lo pone en números.

---

## 2. Qué dice el histórico

Se auditaron **63.907 sorteos** (Florida, Georgia y New York, 1988-2026) con
pruebas de hipótesis. Resumen de lo encontrado:

| Prueba | Resultado |
|---|---|
| Uniformidad del fijo (100 casillas, 7 series) | p entre 0,26 y 0,82 → no se rechaza la urna justa |
| Independencia decena × terminal | p entre 0,31 y 0,88 → no hay combinación privilegiada |
| Memoria del sorteo (transiciones) | p entre 0,03 y 0,89 → el pasado no informa el futuro |
| Efecto día de la semana | sin señal en 49 comparaciones |
| Estabilidad por décadas | la distribución no cambia (p entre 0,25 y 0,97) |

### La celda que bajó a 0,03

Al repetir la prueba de memoria con un nulo por permutación (que no depende de
tablas densas) una sola celda quedó por debajo de 0,05: **GA_M decena →
decena, p = 0,030**. Se investigó antes de publicarla:

| Corte | p |
|---|---|
| GA_M completo (9.654 sorteos) | 0,030 |
| GA_M primera mitad | 0,107 |
| GA_M segunda mitad | 0,068 |
| GA_E (turno hermano) | 0,857 |
| GA_N (turno hermano) | 0,131 |

La señal se desvanece al partir la serie y no aparece en los turnos hermanos
del mismo estado. Con 14 comparaciones (7 series × 2 pruebas) se esperan 0,7
falsos positivos por azar: esta es una de ellas. Se puede reproducir con
`python tool/investigar_ga_m.py assets/data/sorteos_seed.json`.

Ninguna prueba sobrevive a la corrección por comparaciones múltiples
(Bonferroni). Dicho en criollo: **el sorteo se comporta como una urna justa**.

### Y las estrategias

Backtest walk-forward sobre todo el histórico, con pago 80. Cada corte usa solo
los sorteos anteriores a él. Quedan **61.807 evaluaciones** fuera de muestra:
lo demás es calentamiento (300 sorteos por serie).

| Estrategia | Acierto | Azar | z | ROI |
|---|---|---|---|---|
| Cuadrante dominante (50) | 25,15 % | 25,00 % | +0,88 | −19,5 % |
| Decena caliente (30) | 10,09 % | 10,00 % | +0,75 | −19,3 % |
| Solo dobles | 10,10 % | 10,00 % | +0,81 | −19,2 % |
| 10 más atrasados | 9,97 % | 10,00 % | −0,28 | −20,3 % |
| 10 más salidos (30) | 10,00 % | 10,00 % | +0,03 | −20,0 % |
| Cuadrante dominante (30) | 25,14 % | 25,00 % | +0,83 | −19,5 % |

Todas terminan entre −19 % y −21 %, que es exactamente el −20 % que predice la
cuenta de la sección 1. Ninguna supera el azar con significación estadística.

### El número que había antes

La versión anterior mostraba «cuadrante dominante: 29,9 % frente al 25 %
esperado» y lo llamaba «ventaja clara». Ese número salía de 566 sorteos. Con
esa muestra, un 29,9 % tiene un error estándar de ±1,9 puntos: está a 2,5
desvíos del 25 %, que con 20 comparaciones es lo que se espera encontrar por
puro azar. Repetido sobre 61.807 sorteos fuera de muestra, el mismo
cálculo da 25,15 %.

**La diferencia entre 29,9 % y 25,15 % no fue un cambio en el sorteo: fue el
tamaño de la muestra.**

---

## 3. Qué mide el motor de predicción

Los cinco métodos (horario, estado, arriba, lateral izquierdo, lateral derecho)
buscan secuencias de fijos que ya ocurrieron y pesan lo que vino después. Es un
método de analogía, no de probabilidad.

Medido sobre todo el histórico, cada método acierta su primera predicción
alrededor del 1 % de las veces: lo mismo que elegir un fijo al azar.

| Método | Acierta 1.ª | Muestras | z |
|---|---|---|---|
| Por horario (EH) | 0,98 % | 35.979 | −0,47 |
| Por estado (EST) | 0,96 % | 49.961 | −0,84 |
| Hacia arriba (ARR) | 1,04 % | 35.975 | +0,70 |
| Lateral izquierdo (LI) | 1,01 % | 35.957 | +0,23 |
| Lateral derecho (LD) | 0,90 % | 35.930 | −1,98 |

El lateral derecho queda en −1,98 desvíos. Suena a algo, pero es uno de cinco
métodos × tres tamaños = quince comparaciones: con quince intentos, un −2
aparece solo. Por eso la app no lo destaca.

**Para qué sirve entonces el motor:** para ordenar el tablero y para sostener
una disciplina de cobertura. No adivina. La app lo dice en cada pantalla que
muestra un porcentaje.

---

## 4. Lo que sí conviene hacer

Si se va a jugar igual, hay cuatro cosas que mejoran el resultado esperado sin
mentirle a nadie:

1. **Buscar mejor pago.** Cada punto de pago es un punto de ROI. Pasar de 80 a
   85 lleva la pérdida de −20 % a −15 %; pasar de 80 a 90 la lleva a −10 %. Es
   el único movimiento que cambia la esperanza de forma real y verificable.
2. **Fijar el presupuesto por sorteo antes de jugar** y no tocarlo después de
   una racha mala. El histórico no debe cambiar la apuesta, porque no informa
   nada sobre el próximo sorteo.
3. **Elegir la cobertura por aguante, no por corazonada.** Si la banca es de
   1.000 y se juegan 10 por sorteo con 10 fijos, la pérdida esperada es de 2
   por sorteo: unos 500 sorteos de colchón. Con 100 fijos por sorteo, 100.
4. **Medir el ROI real cada 100 sorteos.** Si se aparta más de 5 puntos del
   −20 %, lo que cambió fue el pago o la fuente de datos, no el método.

---

## 5. Cómo reproducir todo esto

```bash
# Auditoría completa y regeneración de los números que muestra la app
flutter test tool/generar_rendimiento_test.dart

# Pruebas del motor económico y de la auditoría
flutter test test/motor_nuevo_test.dart

# Auditoría con nuldo por permutación (solo biblioteca estándar de Python)
python tool/auditoria_permutacion.py assets/data/sorteos_seed.json
```

El generador escribe `lib/logic/rendimiento_medido.dart` con los valores
recién medidos. Ningún número de rendimiento de la app está escrito a mano: si
cambian los datos, se vuelve a correr y se actualiza.

---

## 6. Glosario

| Término | Qué es |
|---|---|
| **Fijo** | Los dos últimos dígitos del sorteo. En `234`, el fijo es `34`. |
| **Centena** | El número completo de tres cifras. |
| **Decena** | El primer dígito del fijo: en `34`, el `3`. |
| **Terminal** | El segundo dígito del fijo: en `34`, el `4`. |
| **Serie de parejas** | 00, 11, 22 … 99. Diez fijos. |
| **Serie de decena** | Los diez fijos que empiezan igual: 30-39. |
| **Serie de terminal** | Los diez fijos que terminan igual: 03, 13 … 93. |
| **Cuadrante** | Un cuarto del tablero: 00-24, 25-49, 50-74, 75-99. |
| **ROI** | Lo que vuelve por cada peso jugado. Con pago 80, −20 %. |
| **Atraso** | Sorteos desde la última salida de un fijo. No anticipa nada. |
| **p-valor** | Probabilidad de ver algo así si el sorteo fuera justo. |
| **Walk-forward** | Medir cortando el historial y prediciendo el siguiente sorteo real. |
