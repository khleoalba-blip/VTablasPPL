# VTablasPPL 1.19.0-beta.1

## Cambios para esta beta

- El asesor muestra el consenso por familias de señales y aclara que no equivale a probabilidad de acierto.
- Se agrupan aportes de una misma familia para no inflar el número de coincidencias.
- Se mejora el cálculo de cuadrantes con una ventana deslizante, conservando el resultado anterior.
- Se prepara validación walk-forward del asesor completo, sin usar sorteos del día objetivo ni posteriores.
- Se retira el permiso Android de acceso global a archivos; la copia del historial usa almacenamiento privado cuando no puede escribir en Descargas.
- Se corrige el identificador de paquete iOS y se alinea el mínimo a iOS 13.

## Antes de probar

- Es una versión beta; conserva una copia de seguridad del historial importante.
- No se garantiza que el ranking tenga ventaja sobre el azar. El consenso es una explicación de señales, no una probabilidad.
- El asistente IA/NVIDIA todavía no forma parte de esta beta.
- La compilación Android debe usar el keystore estable del proyecto para permitir futuras actualizaciones sin reinstalar. Si se instala una compilación firmada con debug, puede ser necesario desinstalarla para instalar una compilación firmada con otro certificado.
- Esta beta no se distribuye por Play Store ni por App Store.

## Qué reportar

Al reportar un fallo, indica el modelo de teléfono, versión de Android/iOS, pantalla donde ocurrió y pasos para reproducirlo. No adjuntes claves API, contraseñas ni datos privados.
