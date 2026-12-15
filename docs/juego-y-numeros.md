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

Se auditaron **66.132 sorteos** (Florida, Georgia y New York, 1988-2026) con
pruebas de hipótesis. Resumen de lo encontrado:

| Prueba | Resultado |
|---|---|
| Uniformidad del fijo (100 casillas, 7 series) | p entre 0,18 y 0,82 → no se rechaza la urna justa |
| Independencia decena × terminal | p entre 0,28 y 0,85 → no hay combinación privilegiada |
| Memoria del sorteo (transiciones) | p entre 0,05 y 0,95 → el pasado no informa el futuro |
| Efecto día de la semana | sin señal en 49 comparaciones |
| Estabilidad por décadas | la distribución no cambia (p entre 0,25 y 0,97) |

### La celda que asoma

La prueba de memoria se corre sobre 14 comparaciones (7 series × 2 pruebas), así
que siempre alguna queda cerca. En la base al día, la más baja es **FL_M
decena → decena, p = 0,047**, con 6.778 sorteos. Antes de publicarla se parte la
serie en mitades y se miran los turnos hermanos:

| Corte | p |
|---|---|
| FL_M completo (6.778 sorteos) | 0,047 |
| FL_M primera mitad | 0,124 |
| FL_M segunda mitad | 0,164 |
| FL_E (turno hermano) | 0,838 |

La señal se desvanece al partir la serie y no aparece en el turno hermano del
mismo estado. Con 14 comparaciones se esperan 0,7 falsos positivos por azar:
esta es una de ellas. Se reproduce con
`python tool/investigar_celda.py assets/data/sorteos_seed.json FL M`.

La celda que asomó con la base anterior era GA_M (p = 0,030, sobre 9.654
sorteos); al entrar los sorteos nuevos bajó a 0,055 y dejó de estar por debajo
de 0,05. Eso es exactamente lo que hace el ruido cuando se le agrega muestra:
volver a su lugar.

Ninguna prueba sobrevive a la corrección por comparaciones múltiples
(Bonferroni). Dicho en criollo: **el sorteo se comporta como una urna justa**.

### Y las estrategias

Backtest walk-forward sobre todo el histórico, con pago 80. Cada corte usa solo
los sorteos anteriores a él. Quedan **64.032 evaluaciones** fuera de muestra:
lo demás es calentamiento (300 sorteos por serie).

| Estrategia | Acierto | Azar | z | ROI |
|---|---|---|---|---|
| Cuadrante dominante (50) | 25,22 % | 25,00 % | +1,26 | −19,3 % |
| Cuadrante dominante (30) | 25,18 % | 25,00 % | +1,04 | −19,4 % |
| Solo dobles | 10,10 % | 10,00 % | +0,88 | −19,2 % |
| Decena caliente (30) | 10,07 % | 10,00 % | +0,55 | −19,5 % |
| 10 más salidos (30) | 9,97 % | 10,00 % | −0,23 | −20,2 % |
| 10 más atrasados | 9,94 % | 10,00 % | −0,48 | −20,5 % |

Todas terminan entre −18,7 % y −21,2 %, alrededor del −20 % que predice la
cuenta de la sección 1. Ninguna supera el azar con significación estadística.

### El número que había antes

La versión anterior mostraba «cuadrante dominante: 29,9 % frente al 25 %
esperado» y lo llamaba «ventaja clara». Ese número salía de 566 sorteos. Con
esa muestra, un 29,9 % tiene un error estándar de ±1,9 puntos: está a 2,5
desvíos del 25 %, que con 20 comparaciones es lo que se espera encontrar por
puro azar. Repetido sobre 64.032 sorteos fuera de muestra, el mismo
cálculo da 25,22 %.

**La diferencia entre 29,9 % y 25,22 % no fue un cambio en el sorteo: fue el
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

---

## 5. El buscador de métodos

Cuarenta métodos, una sola vara. Lo que cambia respecto a los cinco métodos del
motor no es la cantidad: es que aquí **no se elige el método después de ver el
resultado**.

### El protocolo

| Paso | Qué hace |
|---|---|
| Descubrimiento | Mide sobre el 60 % inicial de cada serie. Ahí se permite encontrar. |
| Confirmación | Vuelve a medir sobre el 40 % final, que la búsqueda no vio. |
| Corrección FDR | Benjamini-Hochberg sobre las 120 pruebas (40 × 3 endpoints). |
| Veredicto | Solo sobrevive quien tenga q < 0,10 **y** el mismo signo al confirmar. |

La corrección no es un adorno. Con 120 pruebas y un umbral de 0,05 se esperan
6 hallazgos sin que exista nada. El q-valor es el p-valor después de cobrar
ese peaje.

### Los resultados

| Ventana | Cortes | Mejor z (1.º) | Mejor z (10) | Supervivientes |
|---|---|---|---|---|
| Todo el histórico | 64.032 | 1,63 | 1,85 | 0 |
| Últimos 5 años | 12.621 | 1,76 | 1,70 | 0 |
| Últimos 3 años | 7.511 | 2,68 | 2,00 | 0 |
| 2026 y 2025 | 4.949 | 2,83 | 2,40 | 0 |

Ninguno de los 40 métodos, en ninguna de las cuatro ventanas, supera al azar
después de corregir. Los métodos que la calle considera fuertes —el ciclo +7,
el +49, el inverso, el espejo, los vecinos— quedaron todos dentro del ruido. La
última tanda agregada tampoco cambió el cuadro: el cruce de los dos últimos
sorteos, el arrastre de un dígito, la bajada, los saltos de valor, la suma
complementaria, la raíz digital y la transición de terminal de orden 2 se miden
igual que el resto y se descartan igual que el resto.

Y hay un caso que muestra por qué existe la confirmación. En la ventana de tres
años, la transición de decena de orden 2 encabeza el descubrimiento con
z = +2,23; sobre el tramo que la búsqueda no vio, el mismo método da z = −2,69.
En 2026 y 2025 pasa lo mismo con la transición combinada: z = +2,83 al
descubrir, z = −0,23 al confirmar. Si el protocolo se quedara con el mejor del
descubrimiento, las dos se publicarían como hallazgos y las dos serían ruido.

### Las dos formas de no ver

Una ventana corta no es más «actual»: es más **ciega**. Con 4.949 cortes, una
diferencia real de 1 punto en los diez primeros fijos es indetectable; haría
falta un exceso de 1,65 puntos para que las pruebas lo distingan del azar. Con
64.032 cortes el umbral baja a 0,46.

Hay un segundo efecto, más traicionero: al reducir la muestra, cualquier
estimación se mueve más. Con dos años apareció un z de 2,95 que no existe; con
tres, uno de 2,91. Eso no es señal, es varianza. Es exactamente el mecanismo que
produjo el «29,9 % frente al 25 %» de la versión 1.6.

### Para qué sirve entonces

Para dos cosas concretas:

1. **Descartar con fundamento.** No es lo mismo «creo que los ciclos no
   funcionan» que «probé ocho ciclos, con 64.032 cortes, y ninguno se aparta del
   azar».
2. **Detectar si algo cambia.** Si algún día el sorteo dejara de comportarse
   como una urna justa, este buscador lo encontraría: en la prueba de control
   detecta un ciclo plantado en la mitad de los sorteos con q < 0,001.

---

## 6. La estrategia: el techo y la cobertura

El buscador intenta acertar más. Esto, en cambio, no depende de acertar: es la
cuenta de qué se puede esperar con un capital y una meta.

### La cota que nadie cruza

Con pago menor que 100, el capital es una supermartingala. Por el teorema de
parada opcional, para cualquier estrategia de apuestas y cualquier meta `T`
mayor que el capital `C`:

```
P(llegar a T) ≤ C / T
```

No importa el método, ni la cobertura, ni cuántos sorteos se jueguen. Con 100 y
meta 1.000, el techo es 10 %. Es una desigualdad, no una advertencia.

### Cuánto de ese techo se cobra

La forma de acercarse es un solo tiro con la cobertura más grande que todavía
alcance la meta:

```
n* = ⌊p · C / T⌋        P(llegar) = n*/100 ≈ (C/T) · (p/100)
```

| Capital | Meta | Pago | Fijos | P(llegar) | Techo |
|---|---|---|---|---|---|
| 100 | 1.000 | 80 | 8 | 8,00 % | 10,00 % |
| 100 | 1.000 | 85 | 8 | 8,00 % | 10,00 % |
| 100 | 1.000 | 90 | 9 | 9,00 % | 10,00 % |
| 100 | 1.000 | 95 | 9 | 9,00 % | 10,00 % |
| 100 | 1.000 | 100 | 10 | 10,00 % | 10,00 % |

Las dos primeras filas pierden 2 puntos de probabilidad por la comisión, y la de
90 pierde 1. Con pago 100 la comisión es cero y la cota se alcanza exacta: 10
fijos, 10 %. No es una banca generosa, es una banca que no cobra. Con pago por
encima de 100 la banca pierde en cada sorteo y no hay techo: conviene cubrir el
tablero entero y repetir.

El ejemplo también muestra algo incómodo: subir el pago de 80 a 85 no cambia
nada en este caso, porque `n*` sigue redondeando a 8. El pago se cobra en la
probabilidad solo cuando el salto alcanza para un fijo más.

### Por qué repartir no ayuda

Repartir el capital en cinco tiros obliga a acertar con menos fijos y, sobre
todo, a pagar la comisión cinco veces. La simulación lo confirma en cada
configuración probada: el tiro único gana. No porque sea más listo, sino porque
paga menos peajes.

### Lo que el jugador sí elige

Con la cota fija, quedan tres decisiones reales:

1. **El pago.** Es el único factor que multiplica la probabilidad de éxito.
2. **La meta.** Bajarla sube la probabilidad de forma lineal: `C/T`.
3. **El capital que se puede perder.** No cambia la cuenta; cambia si la
   estrategia es jugable o una ruina anunciada.

---

## 7. Cómo reproducir todo esto

```bash
# Auditoría completa y regeneración de los números que muestra la app
flutter test tool/generar_rendimiento_test.dart

# Pruebas del motor económico y de la auditoría
flutter test test/motor_nuevo_test.dart

# Auditoría con nuldo por permutación (solo biblioteca estándar de Python)
python tool/auditoria_permutacion.py assets/data/sorteos_seed.json

# Buscador de métodos sobre las cuatro ventanas (informe por consola)
flutter test tool/buscar_metodos_test.dart

# Catálogo que muestra la app
flutter test tool/generar_laboratorio_test.dart
```

El generador escribe `lib/logic/rendimiento_medido.dart` con los valores
recién medidos. Ningún número de rendimiento de la app está escrito a mano: si
cambian los datos, se vuelve a correr y se actualiza.

---

## 8. Glosario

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
