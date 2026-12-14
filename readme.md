# VTablasPPL

App Android de tablas estadísticas de lotería (Pick 3 y Cash 3 de Florida, Georgia y New York) con histórico desde 1988, análisis de atrasos, predicción por convergencia y **pestaña Jugada** con la economía real del juego (ROI, coberturas, banca y auditoría del histórico).

Desarrollada por **Ing.YaeCk**.

Funciona en Android sin login y sin archivos manuales: los resultados se
actualizan solos desde las páginas públicas de resultados.

El APK se compila y publica automáticamente con GitHub Actions en cada push a
`master`.

---

## 1. Qué hace la app

| Pestaña | Contenido |
|---|---|
| **Tabla** | Barra con el resumen activo, **Reglas de color** (hoja que se arrastra, como las notificaciones), **Buscar patrón**, **Filtros** (hoja inferior: año, mes, lotería, vista y zoom) y **Exportar**. El último filtro usado se guarda y se restaura al volver a entrar. Tabla coloreada con desplazamiento en los dos ejes y barra vertical visible; exporta a PNG (con marca de agua) o a PDF si es demasiado alta, y a XLSX. Mantener pulsada una casilla abre el menú de color manual: pinta esa casilla por encima de cualquier regla. |
| **Análisis** | Estadísticas FFG: dobles en conjunto, puntaje de fijos, top de frecuencias, dígitos, centena/decena/terminal y fijos críticos. |
| **Predicción** | La tarjeta del sorteo (top 10, decena, terminal, cuadrantes) y debajo el **asesor**, que estudia la serie con veintiuna fuentes —las once de siempre más posiciones atrasadas, dobles, los dígitos en cuatro ventanas (3 meses, año, 3 a 5 años y todo el historial), el mismo mes y la misma semana de años anteriores y los sucesores medidos del último fijo—, propone la cobertura que pide la cuenta y la jugada concreta, y muestra la cadena de la charada con datos reales: cada fijo que salió después del último con su palabra de la charada por número y un botón para ver sus otras palabras. La predicción se guarda sola en Prdcn, sin botón. |
| **Jugada** (menú) | Economía del juego: pago configurable de la banca, ROI por tipo de jugada (fijo, series, cuadrante, centena), tabla de cobertura según presupuesto, simulador de banca y auditoría estadística del turno (uniformidad, independencia y memoria). |
| **Historial** | Resultados de hoy, historial por mes, **Prdcn** (cada predicción con su día, su jugada principal y su resultado, copiado además en `Descargas/vtablasppl/Prdcn.json`) y extras (adivinanza, charada numérica y cadena de charada). |
| **Reglas** | Se abre desde la barra de la tabla: alta y borrado de reglas de color (fijo completo, pareja 00…99, dígito, decena, terminal). |
| **Predictor** | Motor de sugerencias para Florida (día y tarde) con resonancia cromática, radar temporal y transición día→tarde. |
| **Ayuda** | Se abre desde el menú de tres puntos: glosario de columnas, cuándo jugar, rendimiento medido, versión y autor. |
| **Laboratorio** | Se abre desde el menú de tres puntos: buscador de 40 métodos con corrección por falsos descubrimientos (en cuatro ventanas de años) y optimizador de la cobertura que maximiza la probabilidad de llegar a una meta. |
| **Notificaciones** | La campana de la barra superior reúne las alertas del panel; se marcan leídas solas al abrir. **Limpiar panel** vacía la campana y no toca Prdcn. |
| **Datos** | Se abre con el icono de nube con la flecha de descarga de la barra: primero la aclaración de la actualización, después el estado de la base local. |

Los turnos se leen **Día, Tarde y Noche** en toda la app. La data interna
sigue usando `M`, `E` y `N`, así que los archivos y el scraping no cambian.

Las dos vistas de tabla son las mismas de la versión de escritorio:

- **Cubabingo**: días en filas, meses y turnos en columnas.
- **Turnos** (Rolan Sensei): una columna por turno, organizada por semanas.

Cada celda muestra el **fijo**: el 2.º y 3.er dígito del sorteo (`a-b-c` → `bc`),
y su inverso (`cb`) se guarda como segundo fijo. Es la misma fórmula del proyecto
original, así que los colores y el predictor se comportan igual.

---

## 2. Lo que la app mide (y lo que no)

La pestaña **Jugada** no adivina: calcula. Estas son las tres cuentas que
sostienen todo lo que muestra.

### El ROI depende solo del pago

Con `n` fijos, `m` por fijo y pago `p`:

```
E = (n/100)·m·p − n·m  →  ROI = p/100 − 1
```

Con pago 80 el ROI es **−20 %**, juegue 1 fijo o juegue 40. Con pago 400 en la
centena es **−60 %**. Lo que cambia al elegir cobertura es la forma del
resultado, no la esperanza:

| Fijos | Pega | Si pega (presupuesto 1.000) |
|---|---|---|
| 1 | 1 % | gana 79.000 |
| 10 | 10 % | gana 7.000 |
| 40 | 40 % | dobla |
| 80 | 80 % | empata |
| 100 | 100 % | pierde 200 |

### El histórico se comporta como una urna justa

Sobre **66.132 sorteos** (1988-2026):

| Prueba | p-valor | Lectura |
|---|---|---|
| Uniformidad del fijo (100 casillas) | 0,18 – 0,82 | sin sesgo |
| Independencia decena × terminal | 0,28 – 0,85 | sin combinación privilegiada |
| Memoria del sorteo | 0,05 – 0,95 | una celda baja a 0,05; no resiste el control |

Ninguna sobrevive a la corrección de Bonferroni.

### Las estrategias rinden lo que dice la cuenta

Backtest walk-forward sobre todo el histórico, pago 80. Se evalúan
**64.032 sorteos** fuera de muestra: los 300 primeros de cada una de las
7 series quedan como calentamiento.

| Estrategia | Acierto | Azar | z | ROI |
|---|---|---|---|---|
| Cuadrante dominante (50) | 25,22 % | 25,00 % | +1,26 | −19,3 % |
| Solo dobles | 10,10 % | 10,00 % | +0,88 | −19,2 % |
| Decena caliente (30) | 10,07 % | 10,00 % | +0,55 | −19,5 % |
| 10 más atrasados | 9,94 % | 10,00 % | −0,48 | −20,5 % |

Todas caen entre −18,7 % y −21,2 %, alrededor del −20 % de la fórmula. La
versión 1.7 mostraba «29,9 % frente al 25 %» para el cuadrante dominante: ese
número salía de 566 sorteos y no se sostiene con 64.032.

El detalle completo, con la metodología, está en
[`docs/juego-y-numeros.md`](docs/juego-y-numeros.md).

### Regenerar los números

```bash
flutter test tool/generar_rendimiento_test.dart
```

Escribe `lib/logic/rendimiento_medido.dart` con lo recién medido. Ningún
porcentaje de rendimiento está escrito a mano.

---

## 3. El laboratorio: buscar métodos y calcular la estrategia

### 3.1 Buscador de métodos

Cuarenta familias de métodos —frecuencia en siete ventanas, atraso, frío,
transición de decena, de terminal, combinada, de orden 1 y 2, ocho ciclos de
suma, cuatro saltos de valor, inverso, espejo, vecinos, cruce de los dos
últimos, arrastre de un dígito, bajada, misma suma de dígitos, suma
complementaria, raíz digital, misma paridad, misma docena, día de la semana y
mes— se miden **todas con la misma vara** y con un protocolo que no deja elegir
después de ver el resultado:

1. **Descubrimiento** sobre el 60 % inicial de cada serie.
2. **Confirmación** sobre el 40 % final, que la búsqueda no vio.
3. **Corrección por falsos descubrimientos** (Benjamini-Hochberg) sobre las 120
   pruebas (40 métodos × 3 endpoints).

Un método solo se marca como candidato si su q-valor baja de 0,10 **y** el
efecto se repite con el mismo signo en la confirmación.

Resultado sobre el histórico real, en cuatro ventanas:

| Ventana | Cortes | Mejor z | Supervivientes | Puede ver (10 fijos) |
|---|---|---|---|---|
| Todo el histórico | 64.032 | 1,85 | 0 | 0,46 pts |
| Últimos 5 años | 12.621 | 1,70 | 0 | 1,03 pts |
| Últimos 3 años | 7.511 | 2,00 | 0 | 1,34 pts |
| 2026 y 2025 | 4.949 | 2,40 | 0 | 1,65 pts |

**Ninguna ventana encuentra nada.** Con 120 pruebas, un z de 2 o 3 es lo que se
espera por puro azar, no un hallazgo. La confirmación se encarga de los que
asoman: en la ventana de tres años, la transición de decena de orden 2 da
z = +2,23 al descubrir y z = −2,69 al confirmar; en 2026 y 2025, la transición
combinada da +2,83 y luego −0,23. Quedarse con el mejor del descubrimiento las
publicaría como hallazgos, y las dos son ruido.

### 3.2 La ventana de años es un parámetro

Analizar solo el año en curso y el anterior es lo correcto para jugar: es lo más
parecido al sorteo de mañana. Pero tiene un precio medible: con 4.949 cortes
solo se detectan diferencias de **1,65 puntos** en los diez primeros fijos;
con el histórico completo, de **0,46**. Lo más fino que eso no se puede afirmar
ni descartar.

Por eso el buscador no elige por ti: mide en la ventana que pidas y publica al
lado lo que esa ventana puede ver. **Una ventana corta que no ve la diferencia
tampoco puede descartarla.**

La ventana recorta la **evaluación**, no el aprendizaje: si se analiza 2025-2026,
el modelo sigue usando todo lo anterior para calcular frecuencias y atrasos, y
solo se le piden aciertos dentro de la ventana. Es lo que hace un analista con
oficio.

### 3.3 La estrategia sí tiene solución exacta

Con pago menor que 100, el capital es una supermartingala. Por parada opcional,
para cualquier estrategia y cualquier meta `T` mayor que el capital `C`:

```
P(llegar a T) ≤ C / T
```

No depende del método ni de la cobertura ni de la cantidad de sorteos. Con 100 y
meta 1.000, nadie pasa del 10 %.

Dentro de ese techo, la cobertura que más acerca es un solo tiro con
`n* = ⌊p·C/T⌋` fijos:

```
P(llegar) = n*/100 ≈ (C/T) · (p/100)
```

El factor `p/100` es la comisión cobrada como impuesto sobre la probabilidad de
éxito. Repartir el capital en muchos tiros pequeños no mejora nada: cada tiro
vuelve a pagar la comisión y hace falta acertar varias veces.

Ejemplo con capital 100, meta 1.000 y pago 80: **8 fijos**, 8 % de llegar, techo
10 %. Con pago 90 serían 9 fijos y 9 %; con pago 100, 10 fijos y 10 %, que es la
cota exacta porque la banca no cobra nada.

### 3.4 Regenerar el catálogo

```bash
flutter test tool/generar_laboratorio_test.dart
```

Escribe `lib/logic/laboratorio_medido.dart`. Igual que el rendimiento, no se
edita a mano.

---

## 4. Compilar el APK

### En GitHub (recomendado)

El workflow `.github/workflows/main.yml` hace todo:

1. `flutter pub get`
2. `flutter analyze` + `flutter test`
3. `dart run flutter_launcher_icons` (genera el icono desde `assets/icon/icono_app.png`)
4. `flutter build apk --release --split-per-abi`
5. Publica los APK en **Releases** con el tag `v<versión>` de `pubspec.yaml`

Solo hay que hacer push a `master`. No hace falta configurar secretos: usa
`secrets.GITHUB_TOKEN` (el workflow ya declara `permissions: contents: write`).
Si prefieres un PAT propio, crea el secreto `TOKEN` y el workflow lo usará en su
lugar automáticamente.

Los APK quedan en la pestaña **Releases** del repositorio, uno por arquitectura
(`arm64-v8a`, `armeabi-v7a`, `x86_64`). Para la mayoría de teléfonos modernos,
instala el `arm64-v8a`.

### En local

```bash
flutter pub get
flutter test
flutter analyze
flutter build apk --release --split-per-abi
```

Requiere Flutter estable, **Java 17 y Gradle 9.5** (AGP 9.3.1). Si tu Android
Studio es viejo, el wrapper `android/gradlew` ya apunta a la versión correcta:
úsalo a él en lugar del Gradle del sistema.

### Versión

Se toma de `pubspec.yaml`:

```yaml
version: 1.0.0+1   # 1.0.0 = versionName, 1 = versionCode
```

Cambia ambos números para publicar una release nueva.

---

## 5. Estructura

```
lib/
├── main.dart                     Arranque y tema
├── core/constants.dart           URLs de scraping, turnos, meses, paleta
├── models/
│   ├── sorteo.dart               Modelo + parseo de fecha dd/MM/aa
│   └── regla_color.dart          Regla y conversión color <-> hex
├── data/
│   ├── repositorio.dart          Persistencia JSON local + semilla
│   ├── scraper.dart              Descarga y parseo del HTML público
│   └── actualizador.dart         Fusión de resultados y progreso
├── logic/
│   ├── color_engine.dart         Resolución de colores por prioridad
│   ├── economia.dart             ROI, coberturas, simulador de banca
│   ├── auditoria.dart            Uniformidad, independencia y memoria
│   ├── backtest.dart             Walk-forward con índice de secuencias
│   ├── descubrimiento.dart       Buscador de 40 métodos con FDR
│   ├── ventana.dart              Ventana de años y su recorte
│   ├── plan.dart                 Cota C/T y cobertura óptima
│   ├── laboratorio_medido.dart   Catálogo generado por el buscador
│   ├── rendimiento.dart          Contrato del rendimiento medido
│   ├── rendimiento_medido.dart   Números generados por el backtest
│   ├── predictor.dart            Motor de predicción
│   ├── tabla_model.dart          Celda/tabla genérica
│   └── tabla_builders.dart       Cubabingo y Turnos → TablaExportable
├── export/
│   ├── imagen_tabla.dart         Tabla → PNG (Canvas)
│   ├── excel_tabla.dart          Tabla → XLSX (colores y merges)
│   └── compartir.dart            Guardar temporal + hoja de compartir
├── state/app_state.dart          Estado central (datos, reglas, filtros)
└── ui/                           Pantallas y widgets
```

La clave del diseño: **una sola estructura de tabla** (`TablaExportable`) alimenta
la vista en pantalla, el PNG y el Excel. Lo que ves es exactamente lo que
exportas; no hay dos maquetados que se puedan desincronizar.

---

## 6. Scraping sin login

Se usa el historial anual público:

```
https://www.lotterycorner.com/fl/pick-3-midday/2025
https://www.lotterycorner.com/ga/cash-3-night/2026
https://www.lotterycorner.com/ny/numbers-evening/2026
```

Cada sorteo aparece así en el HTML:

```html
<li class="lgh-row">
  <time dateTime="2025-12-31" ...>Wednesday, December 31, 2025</time>
  <ul class="lsp-balls">
    <li class="lcp-ball lsp-ball" data-ball="standard" aria-label="4">…
    <li class="lcp-ball lsp-ball" data-ball="fireball" ...>…
```

Reglas del parser (`lib/data/scraper.dart`):

1. Corta el HTML por `<li class="lgh-row"`.
2. Toma la fecha de `dateTime="AAAA-MM-DD"` y la pasa a `dd/MM/aa`.
3. Usa **solo** las bolas con `data-ball="standard"`; la Fire Ball se descarta.
4. Si una fila no tiene 3 bolas estándar, se ignora.

Por defecto se descargan **año actual + anterior**. Para cambiarlo, edita
`Actualizador.aniosObjetivo()` en `lib/data/actualizador.dart`.

Comportamiento ante fallos:

- **404**: se omite esa página y se sigue.
- **Timeout/conexión**: 3 reintentos con espera progresiva.
- **HTML sin filas**: se marca como «sin datos» (posible cambio de maquetado).
- **Todas fallan**: no se toca la base local.

Si LotteryCorner cambia el HTML, solo hay que ajustar las expresiones regulares
de `scraper.dart` (`_marcadorFila`, `_reFecha`, `_reBola`, `_reValor`).

---

## 7. Datos locales

- `sorteos_unificados_con_fijos.json` — base de sorteos.
- `reglas_color.json` — reglas de color.

Ambos viven en el directorio de documentos de la app y **mantienen el mismo
formato** que la versión de Python, así que puedes copiar tu base existente al
teléfono si quieres conservar el historial.

En el primer arranque, si no hay archivo, se copia la semilla incluida
(`assets/data/sorteos_seed.json`): **66.132 sorteos desde 1988**, así que la tabla
tiene contenido incluso sin internet.

Al actualizar se descargan los años que falten **desde el último año de la base
hasta el año actual**, nunca años futuros. Con la semilla al día eso es una sola
tanda de páginas.

---

## 8. Personalización rápida

| Quiero cambiar… | Archivo |
|---|---|
| Colores de la paleta | `lib/core/constants.dart` → `kPaleta` |
| Nombres de meses / días | `lib/core/constants.dart` → `kMeses`, `kDiasSemana*` |
| Años a descargar | `lib/data/actualizador.dart` → `aniosObjetivo()` |
| Prioridad de turnos | `lib/core/constants.dart` → `kPrioridad` |
| Fórmula de los fijos | `lib/data/scraper.dart` (campo `fijos`) |
| Tamaño de celdas | `lib/logic/tabla_builders.dart` (`anchos`, `altoFila`) |
| Icono | `assets/icon/icono_app.png` (1024×1024) |
| Marca de agua del PNG | `assets/icon/marca_agua.png` |
| Nombre visible | `android/app/src/main/AndroidManifest.xml` (`android:label`) |
| applicationId | `android/app/build.gradle` |

---

## 9. Verificación

```bash
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
```

Pruebas incluidas:

- `test/sorteo_test.dart` — fechas (incluido el siglo: `88` → 1988), claves y
  reconstrucción de fijos.
- `test/color_engine_test.dart` — prioridad de reglas, pareja global y mezcla
  decena+terminal.
- `test/scraper_test.dart` — parseo de un fragmento real de HTML, incluida la
  exclusión de la Fire Ball.
- `test/seed_test.dart` — parsea la semilla completa (66.132 registros) y mide
  el predictor con la base entera.
- `test/actualizador_test.dart` — qué años se descargan y el tope del año actual.
- `test/tabla_render_test.dart` — el PNG incluye todos los bloques.
- `test/sizes_test.dart` — la tabla conserva alto útil en pantallas pequeñas.

El APK solo se publica si el análisis y las pruebas pasan, así que una release
siempre implica que el código compila.

---

## 9.1 Rendimiento

La base pasó de 4.746 a 66.132 registros, así que el arranque se reescribió:

- El JSON se lee y se ordena en un **isolate** (`compute`), nunca en el hilo de UI.
- La ordenación usa claves enteras (`aaaammdd`), no `DateTime` por comparación.
- Los sorteos se **indexan por año y lotería** al cargar: filtrar una tabla ya no
  recorre las 64.000 filas.
- El predictor indexa por turno y por fecha y funciona en tiempo lineal; antes
  era O(n²) y bloqueaba la app al abrir.
- Guardar la base también se serializa en un isolate.
- La pestaña Predictor se crea solo cuando se abre.

Medido con la semilla completa: parseo y ordenado ≈ 0,5 s (en isolate) y cálculo
del predictor ≈ 0,1 s.

---

## 10. Estadísticas (sistema FFG)

La pestaña **Análisis** porta el motor de la app de referencia (Biblia FFG).

Filtros: **estado** (FL/GA/NY), **sorteo** (M/E/N según el estado), **año** y
**ventana** de los últimos N sorteos (50, 100, 200, 500, 1000 o todo).

Secciones:

| Sección | Qué muestra |
|---|---|
| Dobles en general | Cuántos dobles salieron, % real vs 10% esperado, atraso, skip máximo y promedio, DC y último doble |
| Puntaje FFG · Top 10 | Fijos ordenados por puntaje (frecuencia + atraso + DC + base 20) |
| Top 20 frecuentes | Los 20 fijos más repetidos en la ventana |
| Análisis de dígitos | Cada dígito en decena o terminal, con % y escala propia |
| Dobles individuales | 00, 11, 22 … 99 con veces, % y atraso |
| Análisis por posición | Centena, decena y terminal por separado, con DC y estado |
| Fijos críticos | Fijos con DC ≥ 50 %, ordenados por riesgo |

Todas las tablas comparten las mismas columnas: **Frec** (veces), **Atr.**
(atraso actual), **Máx** (atraso máximo), **Med.** (mediana real de sus saltos),
**DC** y **Estado**. La tabla de posiciones añade **Próx.**, la estimación de en
cuántos sorteos podría aparecer, y las de puntaje añaden **Punt.**

El atraso promedio se eliminó porque no aporta: la espera es geométrica y sin
memoria. En su lugar se usan los **percentiles empíricos de los saltos** de cada
dígito o fijo (mediana, P80, P95) y la **mediana restante** de los casos que
superaron el atraso actual. Cuando el atraso alcanza el P80 el dígito se marca
con ⚡ como **fulminante**; si supera el P95 queda **vencido** (salida esperada
en el próximo sorteo).

Fórmulas (idénticas a la app original):

- **DC acumulado** = `1 - (1 - p)^atraso` × 100, con `p = 0.01` para fijos,
  `0.10` para posiciones y dobles, `0.19` para dígitos.
- **Atraso**: sorteos desde la última aparición.
- **Skip máximo / promedio**: separación entre apariciones consecutivas.
- **Puntaje**: `min(veces/esperado×20, 25) + atraso + min(DC/50×25, 25) + 20`,
  acotado a 100.

Escala de estado por DC: FRÍO (<10), NORMAL (10-25), ALTO (25-50),
CRÍTICO (50-75) y EXTREMO (≥75).

Todo se ajusta en `lib/logic/estadisticas.dart`: `ConfigFfg` (probabilidades y
medianas), `EstadoFfg` y `EstadoDigito` (umbrales y colores).

---

## 11. Predicción por convergencia

### La jugada principal y el asesor

La **jugada principal** no vive en la tarjeta del sorteo: se guarda junto con la
predicción y aparece dentro de la tarjeta de esa lotería y ese turno en
**Historial → Prdcn**, arriba del top de fijos. Muestra los fijos, cuánto va en
cada uno, cuánto paga si pega y la probabilidad de llegar que tenía al guardarse.
Así la tarjeta se lee como una boleta: qué se jugó y qué pasó.

El **asesor** (`lib/logic/asesor.dart`) no mira una sola herramienta: junta todo
lo que ya calcula la app y cuenta cuántas fuentes independientes coinciden en
cada fijo.

| Fuente | Qué aporta | Peso |
| --- | --- | --- |
| Convergencia | los cinco métodos del motor | 3 |
| Puntaje FFG | el ranking de la pestaña Análisis | 2 |
| Frecuencia | los fijos que más salieron en la serie | 1,5 |
| Fijos críticos | los que FFG marca fuera de rango | 1,2 |
| Racha corta | los más salidos en los últimos 50 sorteos | 1,1 |
| Cuadrante medido | el cuadrante de la ventana que mejor rindió | 1,1 |
| Atraso | los fijos que hace más tiempo no salen | 1 |
| Decena dominante | la decena con más salidas, con sus fijos en el orden de las terminales | 1 |
| Terminal dominante | la terminal con más salidas, con sus fijos en el orden de las decenas | 1 |
| Cuadrante dominante | el cuadrante más cargado del motor | 1 |
| Color dominante | los fijos del color más salido en los últimos 60 sorteos, según las reglas del usuario | 0,9 |

Cada lista aporta sus diez primeros puestos con peso decreciente. La tarjeta
ordena por **cuántas fuentes nombran el fijo** —el peso solo desempata—, así que
la lista se lee de mayor a menor consenso. El **corte** son los fijos que
sostienen tres fuentes o más, con techo de 12; si nadie llega a tres, baja a dos.
El sello de arriba resume el estudio: fuentes, consenso del primer fijo,
confianza (alta, media, baja) y tamaño del corte.

La tarjeta muestra:

- los fijos con más coincidencias, con `n/fuentes` al lado y las razones del
  primero;
- una tabla con 3, 5, 10 fijos y la cobertura que pide la cuenta, con el monto
  en cada uno, lo que se cobra si pega y la probabilidad;
- la **jugada del asesor**: los fijos exactos que entran, con los de tres fuentes
  o más resaltados, el monto por fijo, el premio y la probabilidad de llegar.

La cantidad de fijos no la elige el estudio, la elige la cuenta: con capital `C`,
meta `T` y pago `p`, la cobertura que maximiza la probabilidad de llegar es
`n* = ⌊p·C/T⌋` (`lib/logic/plan.dart`). El asesor solo decide **cuáles**. Si el
estudio sostiene menos fijos de los que pide la cuenta, se completan con los
siguientes del ranking.

**Capital y meta se pueden escribir siempre.** Si se vacía el capital, o la meta
queda igual o por debajo, la tarjeta avisa pero deja los campos en su sitio:
antes desaparecían y había que reiniciar la app para volver a escribir.

El estudio es reproducible, no adivinatorio. Que once herramientas coincidan en
un fijo lo hace defendible con los números de la app, pero no más probable: el
sorteo es una urna justa —está medido— y la esperanza sigue siendo
`pago/100 − 1` sea cual sea la cobertura. Con diez fijos la probabilidad de
pegar no pasa del 10 %, y cubrir más no mejora la probabilidad de llegar a la
meta.

### Secuencia 1, opcional

El motor mide secuencias de 4, 3 y 2. La de **1** (solo el último fijo) se puede
sumar con el interruptor de la tarjeta de filtros. Aparece apagada porque genera
muchísimas coincidencias: cuando se enciende, cada método aporta solo las diez
de mayor peso.


La pestaña **Predicción** sustituye al predictor anterior y porta los métodos de
la app de referencia (Biblia FFG).

| Método | Sigla | Qué compara |
|---|---|---|
| Por horario | EH | Sorteos consecutivos del turno elegido |
| Por estado | EST | Todos los turnos del estado en orden cronológico |
| Hacia arriba | ARR | Mismo turno con salto de 7 (misma fecha de la semana siguiente) |
| Lateral izquierdo | LI | Salto de 8 |
| Lateral derecho | LD | Salto de 6 |

**Cada método toma la secuencia de su propia columna**: los últimos valores
separados por su paso y terminando un paso antes del sorteo objetivo. Con FL
día y secuencia de 2, EH usa los dos últimos sorteos del turno, ARR los que
están a 14 y 7 sorteos, LI a 16 y 8, LD a 12 y 6, y EST los dos últimos de la
línea completa del estado.

Cada método se ejecuta con **las tres secuencias (4, 3 y 2)** y sus pesos se
suman. Siempre con `vire = No` y `modo = normal`:

1. Se toma la secuencia propia del método en su columna (4, 3 o 2 valores).
2. Se busca esa secuencia (o su invertida) en el historial según el salto del método.
3. Se pondera cada aparición: **3** si es de 2023 en adelante, **2** desde 2015, **1** antes;
   y suma 1 cuando el sorteo predicho es del mismo turno.
4. Se descartan los fijos que ya forman parte de la secuencia.

Los pesos de las 15 corridas se suman por fijo: de ahí sale el **top 10**,
la **decena** y el **terminal** con más peso. La pantalla muestra además el
detalle por método (con la secuencia numérica usada) y un patrón de colores de
los últimos 20 sorteos.

Medido sobre todo el historial, cada método acierta su primera predicción
alrededor del 1 % de las veces, que es el azar: EH 0,98 %, EST 0,96 %,
ARR 1,04 %, LI 1,01 %, LD 0,90 % (entre 35.000 y 50.000 cortes por método).
El motor sirve para ordenar el tablero y sostener una disciplina de cobertura;
no adivina el próximo sorteo. Los números viven en
`lib/logic/rendimiento_medido.dart` y los regenera el backtest.

El motor se verificó contra los scripts Python del proyecto con la misma base:
para FL día devuelve exactamente los mismos fijos, frecuencias y
observaciones.

La pantalla muestra arriba el **objetivo** («próximo Florida · Día», para el
último sorteo) y cuántos sorteos se usaron: todo el historial del turno y del
estado, sin ventana de tiempo.

### Cuadrantes, series activas y alertas

- **Cuadrantes**: los fijos se reparten en Q1 00-24, Q2 25-49, Q3 50-74 y
  Q4 75-99 sobre los últimos 30 sorteos. El dominante se marca con estrella y
  suma señal a los fijos que caen dentro.
- **Series activas**: del **top 10 convergente** se agrupan los fijos por decena;
  una serie (por ejemplo 30-39) se considera activa si aporta 2 o más fijos o el
  20 % del peso. Si además cae completa dentro del cuadrante dominante, se
  resalta.
- **Alertas**: cuando hay series activas o un atraso fulminante (decena o
  terminal con atraso ≥ P80), la app muestra un aviso y **guarda la predicción
  automáticamente en el historial**, con el motivo, para comprobar después si
  acertó o falló. Debajo, el top 10 de la convergencia y una
tarjeta con el **resultado de cada modelo** (secuencia usada, observaciones y sus
mejores fijos), además del detalle por tamaño.

### Colores de la tabla: reglas y color manual

Las **reglas de color** se abren con el botón de la paleta de la barra de la
tabla. La ventana es una hoja que se arrastra desde abajo, igual que la de
notificaciones, y mantiene sus funciones y su refresco: al agregar o quitar una
regla la tabla se repinta sola.

**Color manual por casilla**: fuera del modo patrón, mantener pulsada una
casilla de la tabla abre un menú pequeño con la paleta en círculos (seis por
fila, del tamaño que aguante la pantalla). El color que se toca se pinta
**encima de cualquier regla** en esa casilla, se guarda en
`colores_manuales.json` y se quita desde el mismo menú. En modo patrón mantener
pulsada una casilla la marca como objetivo, como siempre.

### Colores y patrones

Desde Predicción, el botón «Predicción por colores y patrones» abre una pantalla
con dos partes:

- **Constructor de secuencia**: eliges 2, 4, 6 u 8 colores (fijos) o 3, 6, 9 o 12
  (números) y el modo normal o inverso. Devuelve las secuencias de colores que
  vinieron después, ordenadas por frecuencia.
- **Patrones**: sugerencia por frecuencia de los últimos 10 sorteos, colores por
  posición (centena, decena y terminal con números; decena y terminal con fijos),
  rotaciones de tres colores más repetidas y el listado de repeticiones cíclicas
  a 3 o 7 días. Incluye una leyenda que asocia cada color con sus dígitos.

---

## 12. Diferencias con la versión de escritorio

- La base ya no se baja como `.txt` ni requiere cuenta: scraping público.
- Desaparecen `EMAIL`/`PASSWORD` del código.
- Las exportaciones se comparten por la hoja del sistema (no se elige carpeta),
  que es el flujo correcto en Android.
- El predictor mantiene la misma lógica, con nombres de días en español.
- La vista previa usa zoom con botones en vez de `InteractiveViewer`, para que
  convivan bien con el desplazamiento en dos ejes.

---

## 13. Buscar un patrón dibujado en la tabla

El botón de la mano (junto a **Filtros**) enciende el **modo patrón**. La tabla
no cambia: se sigue viendo con sus colores, su zoom y sus filtros. Lo único que
pasa es que las casillas se pueden tocar.

1. Tocá las casillas que forman el dibujo: las de M, las de E y las de N que
   quieras, en el mismo día o separadas por varios. Cada toque marca la casilla
   con un contorno azul; otro toque la saca. Sobre un fondo oscuro el contorno
   se pinta celeste, para que se vea igual.
2. **Mantené pulsada** una casilla —con fijo o vacía— para marcarla como
   **objetivo**: es la casilla cuya suerte querés leer en cada aparición. No
   entra en la comparación, así que el patrón puede ser de dos casillas y el
   objetivo la tercera del día siguiente. Se mueve manteniendo pulsada otra, y
   se saca con **Limpiar**.
3. **Buscar** abre la hoja de búsqueda, con dos caminos: **Buscar** tal cual o
   **Buscar con filtro**.

Lo que se busca no es la foto de la pantalla, sino **la distancia entre las
casillas**. Si dibujás un fijo en M y otro dos días después en E, el patrón es
«M en el día 0, E en el día +2»; da igual que el original haya caído lunes. Por
eso encuentra figuras en cualquier semana, mes y año.

### Los filtros

Los filtros aflojan la comparación, uno por uno y combinables mientras no se
contradigan (decena y terminal son excluyentes; global ya incluye sin turno).

| Filtro | Qué afloja |
| --- | --- |
| **Rotativo** | Los mismos fijos, sin importar en qué casilla del dibujo caen. |
| **Fijar con decena** | Compara solo la decena: 73 y 75 son lo mismo. |
| **Fijar con terminal** | Compara solo la terminal: 73 y 43 son lo mismo. |
| **Fijar con parejas** | Si el fijo dibujado es pareja (00, 11…99), cualquier pareja vale. |
| **Búsqueda sin turno** | El dibujo se busca también en los otros turnos de la lotería. |
| **Búsqueda global** | En las tres loterías y en todos los turnos. |
| **Respetar semana** | El dibujo tiene que caer el mismo día de la semana que el original. |
| **Respetar día del mes** | El dibujo tiene que caer el mismo día del mes que el original. |
| **Mantener aspecto** | La figura conserva su forma **visual** dentro de la rejilla: la rejilla es la ventana y la figura entera tiene que caber en ella como se dibujó. Si el ancla cae en un día que deja una casilla del otro lado del borde de la semana, esa casilla salta de fila y la figura se deforma; esas apariciones no cuentan. Con sin turno o global la figura se corre entera de columna, nunca se aplasta en una sola. |

Sin turno y global comparan **el dibujo entero** contra cada turno o cada
lotería, no casilla por casilla: un patrón tomado en FL M se busca en FL M y en
FL E. Semana y día del mes se aplican al ancla (la primera casilla), que es lo
coherente cuando lo que se mide son días de distancia.

**Mantener aspecto** es el filtro que mira la forma visual del dibujo en la
rejilla. La rejilla es la ventana: cada fila es una semana de siete días y la
figura entera tiene que caber en ella igual que se dibujó. Dos figuras con las
mismas distancias en días pueden verse distintas: si el ancla cae un sábado,
una casilla que estaba a la derecha salta a la fila siguiente por la izquierda y
la L se rompe. Esas apariciones no cuentan; solo valen las que dejan la figura
entera dentro de las siete columnas, con cada casilla en su misma posición
relativa. La casilla objetivo también forma parte de la figura.

Con **sin turno** o **global** este filtro cambia lo que hace la búsqueda. Sin
él, las casillas se comparan todas en un mismo turno, y una figura que ocupaba
dos columnas se aplasta en una. Con él, la figura entera se corre de columna: la
misma L dibujada en Mañana y Tarde se busca en Tarde y Noche (Georgia) o se
queda sin resultado en Florida, que solo juega dos turnos y no tiene dónde
meterla. Nunca se inventa una casilla que la lotería no tiene.

Se lleva mal con rotativo —si las casillas cambian de lugar ya no hay figura que
conservar—, así que activar uno apaga el otro.

### La ventana de resultados

- Arriba, el dibujo tal como lo hiciste, con sus colores, y el resumen: cuántas
  casillas, qué filtros, cuántas apariciones y sobre cuántos sorteos se buscó.
  La barra es blanca con letras oscuras, así que la flecha de volver se ve.
- **La rejilla es la de la tabla donde dibujaste.** Si dibujaste en Cubabingo,
  el dibujo y cada aparición se ven en la rejilla de Cubabingo: los días del mes
  en las filas, y cada mes con sus turnos en las columnas, con el mes arriba, el
  turno debajo y el número del día a la izquierda. No se muestra la tabla
  completa: se recorta a la zona de la figura más **dos casillas de margen** por
  cada borde, y la rejilla se mueve en los dos ejes con la primera vista puesta
  en la casilla objetivo. Si dibujaste en la vista por turnos, se ven como
  siempre: una semana completa por encima y otra por debajo, una fila por semana
  y siete columnas por turno.
- **Objetivos**: los fijos que salieron en la casilla objetivo en todas las
  apariciones, agrupados por repeticiones y ordenados de mayor a menor, con su
  barra y su porcentaje. Las que quedaron vacías van al final.
- **Entorno del dibujo** (solo en la vista por turnos): las casillas vecinas
  del dibujo, como en el busca minas. Cada casilla del dibujo tiene hasta ocho
  vecinas (las de al lado y las de las esquinas), la semana es el límite —las
  que se saldrían por el borde no existen— y una casilla que toca a dos casillas
  del dibujo se toma una sola vez. Esas casillas se pintan en **azul fuerte** en
  la rejilla (en el dibujo y en cada aparición) y sus fijos se agrupan por
  repeticiones. Un fijo cuenta una vez por aparición.
- Debajo, una tarjeta por aparición, de la más reciente a la más antigua, con la
  figura en su marco y la casilla objetivo marcada en ámbar.
- **Todas las casillas muestran su fijo**, no solo las del patrón: así se ve qué
  había alrededor. Solo las del patrón llevan color; el objetivo va en ámbar y el
  resto en blanco con un borde tenue.
- Cada tarjeta cierra con **qué salió en el objetivo** en esa aparición
  (`Objetivo: 23 · E 12/01/26`, o `Objetivo: vacío` si esa casilla no tenía
  sorteo). Es un dato histórico: no cambia la probabilidad del próximo sorteo.
- El botón de compartir de la barra **exporta la misma ventana**: el dibujo
  arriba, las tarjetas de objetivos y entorno, y una tarjeta por aparición. La
  rejilla del PNG es siempre la de **meses con turnos** (la de Cubabingo): los
  días del mes en las filas y cada mes con sus turnos en las columnas,
  recortada a la zona de la figura más dos casillas de margen. La imagen mide
  720 puntos de ancho y crece a lo alto; nada se sale del lienzo, porque cada
  rejilla se achica para entrar y los textos largos se parten en líneas. Se
  incluyen las 20 apariciones más recientes de las encontradas, y si hay más se
  avisa al pie.
- **Si el resultado es demasiado alto** (más de 2000 puntos), no se corta: se
  reparte en páginas por tarjetas —ninguna queda partida— y sale un **PDF**
  (`patron_GA_3.pdf`) con la cabecera y el pie en cada página. Lo mismo vale
  para la tabla: la vista por turnos de un año entero es demasiado alta para una
  imagen y se exporta en PDF, con la cabecera repetida arriba y ninguna fila
  cortada; la de Cubabingo, que entra, sigue saliendo como PNG. El PDF se arma
  sin dependencias nuevas (`lib/export/pdf_imagenes.dart`): una imagen RGB por
  página comprimida con zlib.

### Buscar dentro de Cubabingo

La rejilla de Cubabingo no es la de turnos, así que la búsqueda también cambia.
Ahí las filas son **días del mes** y las columnas son **cada mes con sus
turnos**: la figura se mide sobre esa rejilla, no por días de calendario. Una
casilla dos filas abajo y una columna a la derecha del ancla cae siempre ahí,
aunque entre las dos fechas haya veinte días. Por eso **mantener aspecto no se
ofrece en Cubabingo**: la forma ya es la regla de la rejilla.

Los filtros que sí tienen sentido ahí son los de la comparación —rotativo,
decena, terminal, parejas, global, misma semana y mismo día del mes—; sin turno
no aporta nada porque el ancla ya puede caer en cualquier turno de cualquier
mes.

Una advertencia del histórico: **no todas las loterías jugaron todos los turnos
desde el principio**. Florida empezó con un solo turno y después sumó el otro, y
lo mismo pasó en las otras. Cuando la casilla objetivo caía en un turno que
todavía no existía, antes se contaba como «vacío» y ensuciaba el conteo. Ahora
esa aparición no cuenta: no es un vacío, es una casilla que no estaba. Un turno
que ya jugaba y ese día no sorteó sí cuenta, y va como vacío.

El motor está en `lib/logic/patron_tabla.dart` (búsqueda por turnos y por
Cubabingo, objetivos y anillo), la ventana en
`lib/ui/patron_resultados_page.dart` (con las dos rejillas, `RejillaPatron` y
`RejillaCubabingo`) y la imagen en `lib/export/patron_imagen.dart`.
Las series de las tres loterías se indexan una vez y se reusan (`indicesDe`), y
la rejilla memoriza sus casillas para que marcar una no reconstruya las otras
mil.

Si cambiás de lotería, año, mes o vista con casillas elegidas, la selección y el
objetivo se limpian: esas casillas ya no existen en la tabla nueva.
