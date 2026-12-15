# Boliteros.com — fuente alternativa

Documentación de la única fuente alternativa que usa **VTablasPPL** para cerrar
el hueco cuando el proveedor principal se retrasa. Versión 1.7.0.

---

## 1. Endpoint

```
GET https://boliteros.com/resultados/estado/{Estado}/hoy
Accept: application/json
```

- **No requiere token** ni cuenta.
- `{Estado}` va URL-encoded: `Florida`, `New%20York`, `Georgia`.
- Devuelve **solo los sorteos del día** de todos los juegos de ese estado.

## 2. Respuesta

```json
{
  "ok": true,
  "state": "Georgia",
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

Claves:

| Campo | Uso |
| --- | --- |
| `ok` | Si no es `true`, no hay datos (el error viene en `msg`) |
| `resultados[]` | Un grupo por juego, con `gameId` y `mode` |
| `resultados[].resultados[]` | Los sorteos de ese juego (vacío si aún no se publicó) |
| `lastdraw_date` | Fecha del sorteo en ISO 8601 UTC (medianoche) |
| `lastdraw_numbers` | Bolas con `value`, `order` y `specialBall` |
| `nextdraw_date.date` | Fecha del próximo sorteo (informativa) |

## 3. Juegos que usa la app

| `gameId` | Juego | Estado | Turno |
| --- | --- | --- | --- |
| `FLC` | Pick 3 Midday | FL | M |
| `FLA` | Pick 3 Evening | FL | E |
| `NYA` | Numbers Midday | NY | M |
| `NYB` | Numbers Evening | NY | E |
| `GAA` | Cash 3 Midday | GA | M |
| `GAB` | Cash 3 Evening | GA | E |
| `GAG` | Cash 3 Night | GA | N |

Los juegos de 4 cifras (`FLD`, `FLB`, `NYC`, `NYD`, `GAC`, `GAH`, `GAD`) se
descartan: la app solo trabaja con Pick 3 / Cash 3.

## 4. Cómo se convierte al formato de la app

1. Se ordenan las bolas por `order`.
2. Se descartan las que tienen `specialBall` distinto de `null`: **la Fireball
   de Florida no entra**.
3. Se exigen exactamente 3 dígitos de un carácter; si no, el registro se ignora.
4. `numbers` = `a-b-c`.
5. `fijos` = `[b+c, c+b]` (2.º y 3.er dígito, y su inverso).
6. `date` = `lastdraw_date` en UTC pasado a `dd/MM/aa`.
7. Si el sorteo ya existe con la misma `fecha-estado-turno`, no se duplica.

Resultado:

```json
{ "date": "16/11/26", "state": "GA", "draw": "M", "numbers": "5-2-6", "fijos": ["26", "62"] }
```

## 5. Horarios publicados

Todos en **hora del Este de EE. UU.** (los usa la app para decidir si ya debería
haber resultado).

| Lotería | Turno | Hora |
| --- | --- | --- |
| Florida Pick 3 | Midday | **13:30** |
| Florida Pick 3 | Evening | **21:45** |
| New York Numbers | Midday | **14:30** |
| New York Numbers | Evening | **22:30** |
| Georgia Cash 3 | Midday | **12:29** |
| Georgia Cash 3 | Evening | **18:59** |
| Georgia Cash 3 | Night | **23:34** |

Fuente: calendario "Draw Schedule" de `https://boliteros.com/florida`,
`/new-york` y `/georgia` (consultado el 15/11/2026).

## 6. Hora del servidor, no del dispositivo

La app lee la cabecera `Date` de `https://boliteros.com/`:

```
Date: Mon, 16 Nov 2026 18:43:26 GMT
```

- Se interpreta como UTC (RFC 1123) y se convierte a hora del Este:
  **EDT = UTC−4** (segundo domingo de marzo → primer domingo de noviembre) y
  **EST = UTC−5** el resto del año.
- Si la cabecera falta o no se puede leer, **no se consulta** la fuente
  alternativa: mejor esperar que inventar un resultado.

### Cuándo se consulta

| Situación | ¿Se consulta? |
| --- | --- |
| El sorteo aún no llega según la hora del servidor | No |
| Ya pasó y el resultado está en la base | No |
| Ya pasó y falta el resultado | **Sí** |
| No se pudo leer la hora del servidor | No |

Margen después de la hora del sorteo: **4 minutos**.

## 7. Errores y límites

| Caso | Comportamiento de la app |
| --- | --- |
| `ok: false` con `msg` | Se ignora la respuesta |
| HTTP ≠ 200 | Se ignora, se conserva lo descargado |
| Timeout (20 s) | Se ignora ese estado y se prueban los demás |
| JSON inválido | Se ignora |
| Juego sin sorteos (`resultados: []`) | Se omite ese turno |
| Endpoint de historial (`/resultados/estado/Florida`) | Responde **403**: no se usa |

No hay token, no hay paginación y no se deben hacer ráfagas: la app consulta
como máximo una vez por estado y solo cuando falta el dato del día.

## 8. Verificación manual

```bash
# Georgia Cash 3 de hoy
curl -sS "https://boliteros.com/resultados/estado/Georgia/hoy" | head -c 800

# Florida Pick 3 de hoy
curl -sS "https://boliteros.com/resultados/estado/Florida/hoy" | head -c 800
```

Páginas equivalentes para comprobar a ojo:

- `https://boliteros.com/florida/pick-3-midday`
- `https://boliteros.com/new-york/numbers-evening`
- `https://boliteros.com/georgia/cash-3-night`

## 9. Dónde está en el código

| Archivo | Contenido |
| --- | --- |
| `lib/data/boliteros.dart` | `ClienteBoliteros.hoy(estado)`, mapeo de `gameId`, conversión a `Sorteo`, `horaDelServidor()` e `interpretarFechaHttp()` |
| `lib/data/horarios.dart` | `kHorariosSorteo`, `horaDelEste()`, `enHorarioDeVerano()`, `ultimoSorteoProgramado()`, `faltaResultado()` |
| `lib/data/actualizador.dart` | Decide cuándo pedir el respaldo y fusiona lo que llega |
| `test/boliteros_test.dart` | Hora del servidor, EST/EDT, sorteo pendiente, parseo de Georgia, Fireball de Florida, error 500 y los siete horarios |

---

*Ing.YaeCk · VTablasPPL 1.7.0*
