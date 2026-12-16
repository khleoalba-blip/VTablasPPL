# Integración NVIDIA BYOK para VTablasPPL

## Decisión de arquitectura

VTablasPPL utilizará inicialmente el modelo **BYOK (Bring Your Own Key)**: cada usuario introduce su propia clave de NVIDIA desde los ajustes de la aplicación y consume la cuota de su propia cuenta. No habrá una clave global compartida por todos los usuarios ni se cargará el consumo de IA a una cuenta central del proyecto.

La clave no debe enviarse al repositorio, a los desarrolladores, a telemetría ni a otros usuarios. La app la utilizará para llamar a la API oficial mediante HTTPS.

## Seguridad de la clave en Flutter

- Solicitar la clave manualmente en Ajustes > Inteligencia artificial > NVIDIA.
- Ofrecer acciones explícitas: **Probar conexión**, **Guardar clave**, **Eliminar clave**.
- Guardar la clave mediante almacenamiento seguro del sistema (Android Keystore / iOS Keychain), por ejemplo con un plugin mantenido de secure storage.
- Nunca guardarla en SharedPreferences, archivos JSON, SQLite sin cifrado, logs, analytics, crash reports, exportaciones, backups de configuración ni repositorio.
- Mostrarla enmascarada después de guardarla; no volver a mostrar el secreto completo.
- Permitir eliminarla y borrar el valor almacenado.
- Enviar la clave solo como credencial HTTPS a la API de NVIDIA; no incluirla en prompts ni mensajes de error.
- No registrar cabeceras HTTP ni cuerpos que puedan contener secretos.
- No solicitar ni almacenar la clave de NVIDIA del desarrollador para distribuir la aplicación.

**Advertencia honesta:** el almacenamiento seguro protege el secreto en reposo frente a accesos casuales, pero no hace imposible extraerlo de un dispositivo comprometido, rooteado o durante la ejecución. BYOK evita compartir una clave del proyecto, pero cada usuario debe proteger su propia credencial y puede revocarla desde NVIDIA.

## Endpoint y compatibilidad

Usar el endpoint de inferencia compatible con chat completions de NVIDIA:
`https://integrate.api.nvidia.com/v1/chat/completions`

Catálogo oficial consultado el 14/12/2026. Modelos iniciales configurados: `nvidia/nemotron-3.5-bolt-e4b` (rápido) y `nvidia/nemotron-3.5-lightning-30b-a3b` (avanzado). NVIDIA publica ambos en su catálogo de Chat Completions. La disponibilidad efectiva y el acceso pueden variar por cuenta y endpoint; el selector no garantiza que todos los usuarios tengan acceso.

## Selección y rotación de modelos

La app tendrá una configuración simple con:
1. Modelo rápido predeterminado para explicaciones breves.
2. Modelo alternativo, opcional, para análisis más largos, si la cuenta del usuario tiene acceso.

El usuario podrá elegir automático o manual. El modo automático seleccionará solo modelos configurados y comprobados por ese usuario.

La rotación es para continuidad y selección de tarea, **no para evadir cuotas**:
- Ante `429`, respetar `Retry-After` si aparece, aplicar espera progresiva con jitter y detener/encolar solicitudes. No saltar a otro modelo para eludir el límite.
- Ante timeout o error temporal `5xx`, permitir un único fallback a un modelo alternativo habilitado, sin exceder límites.
- Ante `401/403`, informar que la clave no es válida o no tiene permisos; no reintentar ni cambiar silenciosamente de credencial.
- Ante `400`, mostrar un error controlado y corregir el formato; no reintentar a ciegas.
- Aplicar timeout, límite de concurrencia, máximo de reintentos y cache local de explicaciones no sensibles cuando sea apropiado.
- Nunca asumir que varios modelos implican cuotas independientes.

## Rol de la IA

NVIDIA será una capa de explicación y conversación. El motor Dart de VTablasPPL seguirá calculando rankings, frecuencias, atrasos, consenso y backtests.

La IA puede:
- Explicar por qué un fijo aparece en el ranking usando únicamente razones recibidas.
- Resumir acuerdos y contradicciones entre familias de señales.
- Explicar qué significa el nivel de consenso y qué no significa.
- Explicar métricas verificadas del backtest con su tamaño de muestra y baseline.
- Responder preguntas sobre la pantalla y la metodología.

La IA no puede:
- Crear números, rankings, porcentajes, probabilidades ni ROI ausentes de los datos.
- Modificar pesos ni seleccionar fijos por su cuenta.
- Presentar consenso como probabilidad real de acierto.
- Afirmar que un método predice resultados si la validación no lo demuestra.

## Contrato de datos y privacidad

Enviar el mínimo contexto necesario: versión del esquema, estado/turno, corte temporal, ranking ya calculado, puntajes, familias/razones, métricas verificadas y advertencias. No enviar datos personales ni la clave en el prompt.

Validar las respuestas estructuradas antes de mostrarlas. La UI conservará los cálculos originales y distinguirá visualmente las explicaciones generadas por IA. Si la respuesta no cumple el esquema o inventa cifras, descartarla y mostrar el resultado determinista de VTablasPPL.

## Backend opcional futuro

El BYOK directo desde Flutter es la primera versión más sencilla y no requiere un backend propio para enviar consultas a NVIDIA. Si en el futuro se necesita un proxy para control central, caché compartida o políticas empresariales, cada usuario tendría que autenticar su cuenta y su clave se manejaría en un servicio seguro; nunca se sustituirá por una clave global incrustada en la app. Ese proxy añade complejidad y debe diseñarse con cifrado en tránsito y en reposo, controles de acceso, retención mínima y eliminación de credenciales.

## Condiciones antes de activar

1. El usuario revoca cualquier clave que haya compartido en conversaciones o repositorios y genera una nueva.
2. Verificar endpoint, catálogo, modelos habilitados y límites vigentes.
3. Implementar almacenamiento seguro y controles para no filtrar la clave.
4. Probar conexión, errores `401/403/429/5xx`, timeouts y revocación.
5. Probar prompts adversariales para comprobar que el modelo no inventa estadísticas.
6. Documentar que el consumo y los límites pertenecen a la cuenta NVIDIA de cada usuario.

## Estado de implementación (14/12/2026)

- [x] Cliente HTTP para `POST /v1/chat/completions`, respuesta JSON sin streaming y timeout de 45 segundos.
- [x] Almacenamiento de API Key y modelo con `flutter_secure_storage` (Android cifrado).
- [x] Pantalla de configuración: guardar, probar conexión, seleccionar modelo y eliminar clave.
- [x] Acceso desde Herramientas > Inteligencia artificial · NVIDIA.
- [x] Mensajes diferenciados para 400, 401, 403, 404, 429 y 5xx; sin reintentos automáticos ni rotación para evadir cuotas.
- [x] Android Auto Backup desactivado para evitar respaldar datos de almacenamiento cifrado.
- [x] Explicación del asesor con contexto estructurado y aportes tipados por familia.
- [x] Interpretación NVIDIA del backtest walk-forward, por serie y en agregado.
- [x] Análisis estático, pruebas automatizadas y build/publicación beta Android.
- [ ] Probar conexión real desde el dispositivo con la API Key propia del usuario; la clave no debe compartirse ni subirse al repositorio.
- [x] Medir el backtest conjunto automatizado: 160 cortes en FL M, FL E, GA M y NY E; conservar métricas descriptivas sin exigir superar el azar.

**Estado:** integración de NVIDIA, asesor explicativo y evaluación conjunta implementada en la rama beta. La evaluación conjunta está validada por CI. La comprobación de credenciales es local al dispositivo del usuario.


## Contrato de salida y familias estructuradas

Cada aporte que el motor atribuye a un fijo se transmite con familia, descripción,
peso, puntuación y posición. La etiqueta visible de una familia no se utiliza
como sustituto de su evidencia: los aportes se agrupan por su identificador y
las razones textuales se conservan solo para lectura.

La explicación textual no puede crear métricas. El validador comprueba cada cifra
contra los valores recibidos y excluye únicamente las etiquetas fijas de
presentación (Top 1/3/5/10 e IC95); una cifra como "95%" sigue siendo rechazada
si no existe en el contexto. Las métricas y sus valores visibles proceden siempre
del motor Dart, no del texto generado.

El backtest conjunto admite una o varias series FL/GA/NY y sus turnos disponibles.
El agregado suma cortes y aciertos de las series evaluadas; el desglose conserva
los resultados individuales. Una misma serie duplicada no se pondera dos veces.

## Interpretación del backtest

NVIDIA puede interpretar las métricas históricas del backtest walk-forward. Recibe aciertos, cortes, referencia de azar e intervalos descriptivos; no calcula métricas nuevas ni modifica el resultado.
