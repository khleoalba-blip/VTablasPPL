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
| **Tabla** | Barra con el resumen activo y botón **Filtros** (hoja inferior: año, mes, lotería, vista y zoom). El último filtro usado se guarda y se restaura al volver a entrar. Tabla coloreada con desplazamiento en los dos ejes y barra vertical visible; exporta a PNG (con marca de agua) y XLSX. |
| **Análisis** | Estadísticas FFG: dobles en conjunto, puntaje de fijos, top de frecuencias, dígitos, centena/decena/terminal y fijos críticos. |
| **Predicción** | Convergencia de cinco métodos (horario, estado, arriba, lateral izquierdo y derecho) con secuencias 4, 3 y 2; top 10, decena y terminal dominantes, detalle por método y patrón de colores. |
| **Jugada** | Economía del juego: pago configurable de la banca, ROI por tipo de jugada (fijo, series, cuadrante, centena), tabla de cobertura según presupuesto, simulador de banca y auditoría estadística del turno (uniformidad, independencia y memoria). |
| **Historial** | Resultados de hoy, historial por mes, predicciones guardadas con su resultado y extras (adivinanza, charada numérica y cadena de charada). |
| **Reglas** | Alta y borrado de reglas de color: fijo completo, pareja (todas: 00…99), dígito, decena, terminal. |
| **Predictor** | Motor de sugerencias para Florida (midday y evening) con resonancia cromática, radar temporal y transición M→E. |
| **Ayuda** | Se abre con el icono de interrogación: glosario de columnas, cuándo jugar, rendimiento medido, versión y autor. |
| **Notificaciones** | La campana de la barra superior reúne las alertas guardadas. |
| **Datos** | Se abre con el icono de nube: primero la aclaración de la actualización, después el estado de la base local. |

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

Sobre **63.907 sorteos** (1988-2026):

| Prueba | p-valor | Lectura |
|---|---|---|
| Uniformidad del fijo (100 casillas) | 0,26 – 0,82 | sin sesgo |
| Independencia decena × terminal | 0,31 – 0,88 | sin combinación privilegiada |
| Memoria del sorteo | 0,03 – 0,89 | una celda baja a 0,03; no resiste el control |

Ninguna sobrevive a la corrección de Bonferroni.

### Las estrategias rinden lo que dice la cuenta

Backtest walk-forward sobre todo el histórico, pago 80. Se evalúan
**61.807 sorteos** fuera de muestra: los 300 primeros de cada una de las
7 series quedan como calentamiento.

| Estrategia | Acierto | Azar | z | ROI |
|---|---|---|---|---|
| Cuadrante dominante (50) | 25,15 % | 25,00 % | +0,88 | −19,5 % |
| Decena caliente (30) | 10,09 % | 10,00 % | +0,75 | −19,3 % |
| Solo dobles | 10,10 % | 10,00 % | +0,81 | −19,2 % |
| 10 más atrasados | 9,97 % | 10,00 % | −0,28 | −20,3 % |

Todas caen entre −19 % y −21 %, que es el −20 % de la fórmula. La versión 1.7
mostraba «29,9 % frente al 25 %» para el cuadrante dominante: ese número salía
de 566 sorteos y no se sostiene con 61.807.

El detalle completo, con la metodología, está en
[`docs/juego-y-numeros.md`](docs/juego-y-numeros.md).

### Regenerar los números

```bash
flutter test tool/generar_rendimiento_test.dart
```

Escribe `lib/logic/rendimiento_medido.dart` con lo recién medido. Ningún
porcentaje de rendimiento está escrito a mano.

---

## 3. Compilar el APK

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

## 4. Estructura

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

## 5. Scraping sin login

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

## 6. Datos locales

- `sorteos_unificados_con_fijos.json` — base de sorteos.
- `reglas_color.json` — reglas de color.

Ambos viven en el directorio de documentos de la app y **mantienen el mismo
formato** que la versión de Python, así que puedes copiar tu base existente al
teléfono si quieres conservar el historial.

En el primer arranque, si no hay archivo, se copia la semilla incluida
(`assets/data/sorteos_seed.json`): **63.907 sorteos desde 1988**, así que la tabla
tiene contenido incluso sin internet.

Al actualizar se descargan los años que falten **desde el último año de la base
hasta el año actual**, nunca años futuros. Con la semilla al día eso es una sola
tanda de páginas.

---

## 7. Personalización rápida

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

## 8. Verificación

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
- `test/seed_test.dart` — parsea la semilla completa (63.907 registros) y mide
  el predictor con la base entera.
- `test/actualizador_test.dart` — qué años se descargan y el tope del año actual.
- `test/tabla_render_test.dart` — el PNG incluye todos los bloques.
- `test/sizes_test.dart` — la tabla conserva alto útil en pantallas pequeñas.

El APK solo se publica si el análisis y las pruebas pasan, así que una release
siempre implica que el código compila.

---

## 8.1 Rendimiento

La base pasó de 4.746 a 63.907 registros, así que el arranque se reescribió:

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

## 9. Estadísticas (sistema FFG)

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

## 10. Predicción por convergencia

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
Midday y secuencia de 2, EH usa los dos últimos sorteos del turno, ARR los que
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
para FL Midday devuelve exactamente los mismos fijos, frecuencias y
observaciones.

La pantalla muestra arriba el **objetivo** («próximo Florida Midday», después del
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

## 11. Diferencias con la versión de escritorio

- La base ya no se baja como `.txt` ni requiere cuenta: scraping público.
- Desaparecen `EMAIL`/`PASSWORD` del código.
- Las exportaciones se comparten por la hoja del sistema (no se elige carpeta),
  que es el flujo correcto en Android.
- El predictor mantiene la misma lógica, con nombres de días en español.
- La vista previa usa zoom con botones en vez de `InteractiveViewer`, para que
  convivan bien con el desplazamiento en dos ejes.
