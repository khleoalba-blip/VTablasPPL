# Cómo obtiene la app los resultados de las loterías

Documentación técnica del módulo de datos de **VTablasPPL** (versión 1.7.0).
Cubre las dos fuentes, los horarios de cada sorteo, la hora del servidor, el
formato de los registros y las reglas de fusión.

---

## 1. Mapa del código

| Archivo | Responsabilidad |
| --- | --- |
| `lib/core/constants.dart` | URL base, rutas de scraping por estado/turno, prioridad de turnos, estados, versión y autor |
| `lib/data/scraper.dart` | Descarga el HTML del proveedor principal y lo convierte en `Sorteo` |
| `lib/data/parser_sorteos.dart` | Parsea el JSON completo, ordena y fusiona listas (se ejecuta en un isolate) |
| `lib/data/horarios.dart` | Horarios oficiales, conversión a hora del Este y cálculo del sorteo pendiente |
| `lib/data/boliteros.dart` | Fuente alternativa del día y lectura de la hora del servidor |
| `lib/data/actualizador.dart` | Orquesta la descarga por años, aplica el respaldo y fusiona con la base local |
| `lib/models/sorteo.dart` | Modelo y validación de cada registro |
| `lib/data/repositorio.dart` | Persistencia en JSON dentro del almacenamiento de la app |
| `lib/state/app_state.dart` | Estado en memoria, índices por año/estado y disparo de la actualización |

---

## 2. Flujo de una actualización

```
[Usuario pulsa Actualizar base]
            │
            ▼
1. Calcular años objetivo (último año de la base → año actual)
            │
            ▼
2. Para cada año × cada una de las 7 loterías:
   GET página anual  ──►  HTML  ──►  parsear filas  ──►  List<Sorteo>
            │
            ▼
3. ¿Quedó algún sorteo de hoy sin publicar?
   hora del SERVIDOR + horario del sorteo  ──►  sí  ──►  fuente alternativa
            │
            ▼
4. Fusionar con la base local (clave = fecha-estado-turno)
            │
            ▼
5. Ordenar, guardar JSON y reindexar el estado
```

Progreso que se muestra en pantalla: 5 % al enumerar, hasta 75 % durante las
descargas, 78 % al comprobar pendientes, 82 % al fusionar y 95 % al guardar.

---

## 3. Fuente principal

### 3.1 Rutas

`kBaseUrl` + una ruta por lotería, con `{anio}` sustituido:

| Clave | Ruta | Lotería |
| --- | --- | --- |
| `FL_M` | `/fl/pick-3-midday/{anio}` | Florida Pick 3 Midday |
| `FL_E` | `/fl/pick-3-evening/{anio}` | Florida Pick 3 Evening |
| `GA_M` | `/ga/cash-3-midday/{anio}` | Georgia Cash 3 Midday |
| `GA_E` | `/ga/cash-3-evening/{anio}` | Georgia Cash 3 Evening |
| `GA_N` | `/ga/cash-3-night/{anio}` | Georgia Cash 3 Night |
| `NY_M` | `/ny/numbers-midday/{anio}` | New York Numbers Midday |
| `NY_E` | `/ny/numbers-evening/{anio}` | New York Numbers Evening |

No requieren cuenta ni cookies: las páginas anuales traen el histórico completo
en el HTML del servidor.

### 3.2 Estructura que se busca en el HTML

Cada sorteo es un bloque `<li class="lgh-row" …>` con:

- una fecha `<time … dateTime="AAAA-MM-DD">`;
- tres bolas `<li class="… lcp-ball …" data-ball="standard">` con `aria-label` de un dígito.

Expresiones usadas (`lib/data/scraper.dart`):

```dart
static const String _marcadorFila = '<li class="lgh-row"';
static final RegExp _reFecha =
    RegExp(r'<time[^>]*dateTime="(\d{4})-(\d{2})-(\d{2})"');
static final RegExp _reBola =
    RegExp(r'<li class="[^"]*lcp-ball[^"]*"[^>]*>');
static final RegExp _reValor = RegExp(r'aria-label="(\d)"');
```

### 3.3 Reglas de parseo

1. Se corta el HTML por `_marcadorFila` y se procesa cada bloque.
2. Solo cuentan las bolas con `data-ball="standard"`: **la Fire Ball de Florida
   se descarta**.
3. Si el bloque no tiene al menos 3 dígitos, se ignora.
4. La fecha se normaliza a `dd/MM/aa`.
5. Se descartan duplicados dentro de la misma página (misma fecha).
6. Los **fijos** se calculan con el 2.º y 3.er dígito: `fijos = [b+c, c+b]`.
   Ejemplo: `5-2-6` → `26` y `62`.

### 3.4 Reintentos y errores

```dart
Future<String?> descargarHtml(String url, {
  int reintentos = 3,
  Duration espera = const Duration(seconds: 30),
})
```

- `404` → devuelve `null` y la tarea se marca como “sin datos” (normal en años
  que aún no existen para esa lotería).
- `>= 400` o timeout → reintenta hasta 3 veces con espera creciente
  (1,5 s × intento) y luego lanza excepción; la tarea se marca como fallo.
- Si **ninguna** página se pudo leer y no hubo respaldo, se aborta la
  actualización y **la base anterior queda intacta**.

---

## 4. Horarios de los sorteos

Tomados del calendario publicado por la fuente alternativa (consultado el
15/11/2026). Todos en **hora del Este de EE. UU.**

| Lotería | Turno | Hora del sorteo |
| --- | --- | --- |
| Florida Pick 3 | Midday | **13:30** |
| Florida Pick 3 | Evening | **21:45** |
| New York Numbers | Midday | **14:30** |
| New York Numbers | Evening | **22:30** |
| Georgia Cash 3 | Midday | **12:29** |
| Georgia Cash 3 | Evening | **18:59** |
| Georgia Cash 3 | Night | **23:34** |

En código: `kHorariosSorteo` (`lib/data/horarios.dart`), con la clave
`ESTADO_TURNO`.

### 4.1 Hora del servidor, no del dispositivo

El reloj del teléfono no es fiable (zona horaria mal puesta, hora manipulada).
La app lee la cabecera `Date` de la respuesta HTTP:

```dart
final respuesta = await cliente.get(Uri.parse('https://boliteros.com/'));
final cabecera = respuesta.headers['date']; // Mon, 16 Nov 2026 18:43:26 GMT
return interpretarFechaHttp(cabecera);      // DateTime en UTC
```

`interpretarFechaHttp` convierte el formato RFC 1123 a `DateTime.utc` sin
dependencias externas. Si la cabecera falta o no se puede leer, se devuelve
`null` y **no se usa** el respaldo (mejor no arriesgar un dato inventado).

### 4.2 Conversión a hora del Este

```dart
bool enHorarioDeVerano(DateTime utc) {
  final inicio = _enesimoDomingo(utc.year, 3, 2).add(const Duration(hours: 7));
  final fin = _enesimoDomingo(utc.year, 11, 1).add(const Duration(hours: 6));
  return !utc.isBefore(inicio) && utc.isBefore(fin);
}

DateTime horaDelEste(DateTime utc) =>
    utc.subtract(Duration(hours: enHorarioDeVerano(utc) ? 4 : 5));
```

- **EDT** (UTC−4): del segundo domingo de marzo al primer domingo de noviembre.
- **EST** (UTC−5): el resto del año.

### 4.3 Cuándo se considera pendiente

```dart
DateTime? ultimoSorteoProgramado(DateTime utcAhora, String estado, String turno)
```

Devuelve la fecha del último sorteo que **ya debería** tener resultado, con un
margen de **4 minutos** después de la hora programada. Si aún no se ha jugado,
devuelve el del día anterior.

`faltaResultado(...)` combina eso con la base:

| Situación | ¿Se consulta el respaldo? |
| --- | --- |
| El sorteo aún no llega (según hora del servidor) | No |
| Ya pasó y el resultado está en la base | No |
| Ya pasó y el resultado **no** está | **Sí** |
| No se pudo leer la hora del servidor | No |

---

## 5. Fuente alternativa

Se usa solo para cerrar el hueco del día cuando el proveedor principal se
retrasa un par de horas.

### 5.1 Endpoint

```
GET https://boliteros.com/resultados/estado/{Estado}/hoy
Accept: application/json
```

`{Estado}` va URL-encoded: `Florida`, `New%20York`, `Georgia`. No requiere token.

### 5.2 Respuesta

```json
{
  "ok": true,
  "resultados": [
    {
      "gameId": "GAA",
      "mode": "Cash 3 Midday",
      "resultados": [
        {
          "lastdraw_date": "2026-11-16T00:00:00.000Z",
          "lastdraw_numbers": [
            { "specialBall": null, "value": "6", "order": 3 },
            { "specialBall": null, "value": "5", "order": 1 },
            { "specialBall": null, "value": "2", "order": 2 }
          ],
          "nextdraw_date": { "date": "2026-11-17T05:00:00.000Z" }
        }
      ]
    }
  ]
}
```

### 5.3 Mapeo de juegos

| `gameId` | Estado | Turno |
| --- | --- | --- |
| `FLC` | FL | M |
| `FLA` | FL | E |
| `NYA` | NY | M |
| `NYB` | NY | E |
| `GAA` | GA | M |
| `GAB` | GA | E |
| `GAG` | GA | N |

Los juegos de 4 cifras (`FLD`, `GAC`, `NYC`, …) se descartan por no tener
exactamente 3 dígitos principales.

### 5.4 Conversión al formato de la app

1. Se ordenan las bolas por `order`.
2. Se toman solo las de `specialBall == null` (fuera Fireball).
3. Se exigen 3 dígitos de un carácter.
4. `numbers` = `a-b-c`; `fijos` = `[b+c, c+b]`.
5. `date` = `dd/MM/aa` a partir de `lastdraw_date` en UTC.
6. Se descarta cualquier registro que ya exista con la misma
   `fecha-estado-turno`.

### 5.5 Tolerancia a fallos

- Código ≠ 200, `ok != true`, JSON inválido o timeout (20 s) → se ignora el
  respaldo y se conserva lo descargado.
- Un estado que falle no impide probar los otros dos.
- Lo completado por esta vía se informa en *Actualizar base*:
  “N sorteo(s) completados por la fuente alternativa”.

---

## 6. Formato de los datos

### 6.1 Registro

```json
{
  "date": "16/11/26",
  "state": "GA",
  "draw": "M",
  "numbers": "5-2-6",
  "fijos": ["26", "62"]
}
```

| Campo | Tipo | Regla |
| --- | --- | --- |
| `date` | string | `dd/MM/aa`, obligatorio, longitud 8 con barras en 2 y 5 |
| `state` | string | `FL`, `GA` o `NY` |
| `draw` | string | `M`, `E` o `N` |
| `numbers` | string | tres dígitos separados por `-` |
| `fijos` | string[] | dos elementos; si faltan se recalculan de `numbers` |

### 6.2 Campos derivados en memoria

| Getter | Cálculo |
| --- | --- |
| `anio` | siglo con **pivote en 70**: `88` → 1988, `25` → 2025 |
| `mes`, `dia` | partes de `date` |
| `orden` | `anio * 10000 + mes * 100 + dia` (ordenable como entero) |
| `clave` | `date-state-draw` (identidad única) |
| `clavePrioridad` | `state_draw` |

### 6.3 Orden final

Por `orden` ascendente y, dentro del mismo día, por `kPrioridad`:
`GA_M (0)`, `FL_M (1)`, `NY_M (2)`, `GA_E (3)`, `FL_E (4)`, `NY_E (5)`,
`GA_N (6)`.

---

## 7. Fusión e integridad

`Actualizador.ejecutar` construye un mapa `clave → Sorteo` con la base local y
luego aplica lo descargado:

- clave nueva → **nuevo** (contador `nuevos`);
- clave existente con `numbers` distinto → **reemplazo** (el dato nuevo gana,
  por si hubo corrección oficial);
- clave existente con los mismos números → se conserva sin contar.

Al final se ordena y se guarda. El repositorio usa un archivo JSON
(`sorteos_unificados_con_fijos.json`) y una semilla de 1988 que solo se fusiona
una vez, marcada con `semilla_1988_v1.ok`.

Si el archivo local se corrompe, el parseo devuelve lista vacía y la semilla
vuelve a aplicarse; nunca se pierde la base empaquetada con la app.

---

## 8. Casos límite y decisiones

| Caso | Comportamiento |
| --- | --- |
| Página de un año futuro (404) | Se omite, no es error |
| HTML del proveedor cambia | La tarea queda “sin datos”; hay que ajustar las regex |
| Fireball de Florida | Se ignora; solo cuentan los 3 dígitos estándar |
| Sorteo duplicado en la misma página | Se descarta por fecha repetida |
| Proveedor principal retrasado | Respaldo por horario (sección 5) |
| Reloj del teléfono alterado | No se usa: manda la cabecera `Date` del servidor |
| Sin internet | Fallo controlado; la base anterior se conserva |
| Ambas fuentes sin el sorteo | No se inventa nada; se reintenta en la próxima actualización |
| Juego de 4 cifras en el respaldo | Se descarta por longitud |

---

## 9. Guía de mantenimiento

**Cambiar la URL del proveedor principal** → `kBaseUrl` en
`lib/core/constants.dart`.

**Agregar o quitar una lotería/turno** → `kRutasScraping`,
`kTurnosPorState`, `kPrioridad` y `kHorariosSorteo`. Si es de la fuente
alternativa, añadir su `gameId` en `ClienteBoliteros.juegos`.

**Ajustar horarios** → `kHorariosSorteo`. Los minutos se expresan en hora del
Este; no hay que tocar la conversión.

**El HTML cambió** → reajustar `_marcadorFila`, `_reFecha`, `_reBola` y
`_reValor` en `lib/data/scraper.dart`. Las pruebas de `test/scraper_test.dart`
avisan si el parser deja de reconocer filas.

**Cambiar el margen tras el sorteo** → `kMargenSorteo` (por defecto 4 min).

**Verificar sin la app**:

```bash
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
```

---

## 10. Pruebas que cubren este módulo

| Archivo | Qué verifica |
| --- | --- |
| `test/scraper_test.dart` | Parseo de filas, Fireball ignorada, fijos correctos |
| `test/parser_test.dart` | JSON completo, orden y validación de fechas |
| `test/sorteo_test.dart` | Clave, orden, siglo con pivote 70 |
| `test/actualizador_test.dart` | Descarga por años, fusión y contadores |
| `test/actualizacion_caliente_test.dart` | Actualización sin reiniciar la app |
| `test/boliteros_test.dart` | Hora del servidor, EST/EDT, sorteo pendiente, parseo del respaldo |
| `test/seed_test.dart` | Semilla de 1988 y base completa |

---

## 11. Referencia rápida

```text
Proveedor principal : GET {kBaseUrl}{ruta con año}
Respaldo del día    : GET https://boliteros.com/resultados/estado/{Estado}/hoy
Hora del servidor   : cabecera Date de https://boliteros.com/
Identidad           : date-state-draw
Fijos               : [2.º+3.er dígito, 3.º+2.º dígito]
Margen post-sorteo  : 4 minutos
Zona horaria        : America/New_York (EST/EDT calculado a mano)
```

---

*Autor: Ing.YaeCk · VTablasPPL 1.7.0 · Documento generado a partir del código
en `master`.*
