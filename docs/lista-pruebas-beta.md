# Lista de pruebas para usuarios beta

Esta lista sirve para validar la aplicación, no para evaluar si una lotería es predecible.

## Instalación y arranque
- [ ] Instalar el APK en un Android compatible.
- [ ] Abrir la aplicación y comprobar que llega a la pantalla principal.
- [ ] Cerrar y volver a abrir; verificar que conserva filtros y datos locales.
- [ ] Confirmar que no solicita acceso total a todos los archivos.

## Datos y tablas
- [ ] Abrir Tabla y cambiar de estado.
- [ ] Cambiar año y mes; revisar que la tabla se actualiza.
- [ ] Usar Actualizar base con conexión.
- [ ] Probar la aplicación sin conexión después de cargar los datos.

## Análisis y predicción
- [ ] Abrir Análisis y cambiar estado/turno.
- [ ] Abrir Predicción y revisar que los resultados aparecen sin congelar la pantalla.
- [ ] Revisar que el asesor muestra «consenso» y no lo presenta como probabilidad.
- [ ] Cambiar capital y meta; comprobar que la tabla de jugadas se actualiza.
- [ ] Abrir Historial y comprobar que las predicciones guardadas siguen presentes.

## Reglas y datos personales
- [ ] Crear, editar o borrar una regla de color y confirmar que se refleja en la tabla.
- [ ] Comprobar que el historial local sigue disponible al reiniciar.
- [ ] No enviar claves API, contraseñas, números de cuenta ni capturas con datos personales al reportar errores.

## Cómo reportar un fallo

Incluye:
1. Versión de la beta.
2. Marca/modelo del teléfono y versión de Android.
3. Pantalla y acción exacta que causó el problema.
4. Qué esperabas y qué ocurrió.
5. Captura recortada si ayuda, sin datos privados.

La integración NVIDIA BYOK sí está incluida. La prueba real de conexión requiere la API Key propia del tester, que debe introducirse únicamente en la app. No pegues claves API en formularios, issues, capturas ni en el chat de pruebas.
