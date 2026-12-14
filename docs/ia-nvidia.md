# Integración segura de NVIDIA para VTablasPPL

## Objetivo

NVIDIA será una capa de explicación y conversación. El motor Dart de VTablasPPL seguirá calculando rankings, frecuencias, atrasos, consenso, backtests, probabilidades y economía. El modelo no podrá inventar ni recalcular esos resultados.

## Arquitectura prevista

```
Flutter VTablasPPL
    │ HTTPS: resumen estructurado, sin secretos
    ▼
Backend privado / API proxy
    ├── autenticación y límites por usuario
    ├── validación del JSON y tamaño de entrada
    ├── selector de modelo y control de concurrencia
    ├── cliente NVIDIA NIM
    └── validación de salida JSON
             │
             ▼
https://integrate.api.nvidia.com/v1
```

No existe actualmente un backend en el repositorio. No se debe llamar a NVIDIA directamente desde Flutter: una clave incluida en el APK puede extraerse. La clave se guardará como secreto del entorno del backend, con el nombre `NVIDIA_API_KEY`, y nunca en Git, assets, preferencias locales ni logs.

## Funciones permitidas al modelo

- Explicar por qué un fijo aparece en el ranking usando únicamente las razones recibidas.
- Resumir acuerdos y contradicciones entre familias de señales.
- Explicar qué significa el nivel de consenso y qué no significa.
- Convertir métricas verificadas del backtest en lenguaje claro.
- Responder preguntas sobre la pantalla y la metodología.

## Límites obligatorios

- No generar números, rankings, porcentajes, probabilidades ni ROI que no estén en el JSON de entrada.
- No modificar pesos ni seleccionar fijos por cuenta propia.
- No presentar correlación o consenso como probabilidad de acierto.
- Si falta un dato, responder que no está disponible.
- La salida se valida en el backend contra un esquema JSON; si no pasa, se descarta y se muestra una explicación determinista local.

## Selección de modelos

No se fijan identificadores de modelos todavía. El catálogo, la disponibilidad y los límites de NVIDIA cambian. Antes de elegir se probarán los modelos realmente habilitados para la cuenta con el mismo conjunto de prompts y se medirán: fidelidad al JSON, alucinaciones, latencia, errores, coste/cuota y calidad en español.

La selección inicial será pequeña:
1. Un modelo instruct eficiente para explicaciones breves y preguntas habituales.
2. Un modelo de mayor capacidad para análisis de contradicciones o explicaciones largas, solo cuando la tarea lo justifique.

No se usarán modelos de visión, audio, embeddings ni generación de imágenes: no aportan valor al alcance actual del asesor.

## Reintentos y disponibilidad

La rotación será por **enrutamiento de tareas y disponibilidad**, no un mecanismo para saltarse cuotas:

- `429`: respetar `Retry-After` si existe, aplicar backoff exponencial con jitter, encolar o responder temporalmente que el servicio está limitado. No cambiar de modelo para eludir el límite.
- `5xx`, timeout o indisponibilidad confirmada: un único intento de fallback a un modelo alternativo probado, sujeto a su propia cuota.
- `400` o error de validación: no reintentar; corregir la solicitud.
- Circuit breaker por modelo, concurrencia limitada, timeout, máximo de reintentos y presupuesto diario.
- Cachear explicaciones repetidas usando una huella del resumen de entrada y la versión del prompt/modelo.

Una sola clave no equivale a varias cuotas independientes. Cambiar de modelo no garantiza más capacidad y puede seguir sujeto a límites de cuenta o servicio.

## Contrato de entrada y salida

La app enviará un resumen mínimo y versionado, por ejemplo:

- `schema_version`
- estado y turno
- fecha/corte del análisis
- ranking y puntajes ya calculados
- familias y razones asociadas a cada fijo
- métricas del backtest con tamaño de muestra y baseline
- advertencias de evidencia insuficiente

El backend exigirá una respuesta estructurada con:
- `resumen`
- `explicaciones`
- `acuerdos`
- `contradicciones`
- `limitaciones`
- `datos_faltantes`

El cliente mostrará siempre los cálculos originales de VTablasPPL junto a la explicación; la respuesta de IA nunca reemplazará esos datos.

## Condición para activar

La integración no se activará hasta:
1. Revocar la clave expuesta y crear una nueva.
2. Elegir dónde se ejecutará el backend (VPS o servicio serverless).
3. Guardar la clave como secreto del entorno, fuera del repositorio.
4. Probar modelos disponibles y registrar el modelo exacto elegido.
5. Validar respuestas adversariales y comprobar que no inventa cifras.
6. Confirmar límites, concurrencia y presupuesto de la cuenta.

**Estado:** diseño documentado; no hay clave guardada, llamadas a NVIDIA ni despliegue.
