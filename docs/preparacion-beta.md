# Preparación de la beta pública de VTablasPPL

## Qué hace la compilación automática

El workflow **Beta Android (sin publicar)**:
1. Instala dependencias y analiza el proyecto.
2. Ejecuta todas las pruebas, incluido el backtest del asesor.
3. Compila un APK universal.
4. Guarda el APK como artefacto de GitHub Actions durante 14 días.
5. Comprueba también que iOS compile sin firma.

Este workflow no crea una Release ni publica el APK en una dirección pública.

## Firma Android estable

La compilación usa firma debug únicamente si no existen secretos de firma. Esa firma es para pruebas iniciales: no debe usarse como canal de actualización estable, porque el certificado debug de un runner puede cambiar entre ejecuciones.

Para distribuir actualizaciones sin obligar a los usuarios a desinstalar la aplicación, crea una clave de firma propia y guárdala de forma segura.

En Windows, con Java JDK instalado, genera una vez el keystore:

```powershell
keytool -genkeypair -v -keystore vtablasppl-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias vtablasppl
```

Guarda una copia de seguridad del archivo `vtablasppl-upload.jks` y de sus contraseñas fuera del repositorio. Si pierdes esa clave, no podrás firmar futuras actualizaciones con el mismo certificado.

Convierte el archivo a Base64 en PowerShell:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("vtablasppl-upload.jks"))
```

En GitHub, abre **Settings → Secrets and variables → Actions** y crea estos secretos del repositorio:

- `ANDROID_KEYSTORE_BASE64`: texto Base64 completo.
- `ANDROID_KEYSTORE_PASSWORD`: contraseña del keystore.
- `ANDROID_KEY_ALIAS`: `vtablasppl`.
- `ANDROID_KEY_PASSWORD`: contraseña de la clave.

El workflow los usa solo durante la compilación y no los imprime. Nunca subas el keystore ni las contraseñas al repositorio.

## Distribución pública sin exponer el código

El repositorio VTablasPPL es privado. Por eso, los artefactos de Actions y sus enlaces requieren acceso al repositorio; no sirven como descarga pública para testers externos.

La vía recomendada es mantener este repositorio privado y publicar únicamente el APK en un canal separado de distribución (por ejemplo, un repositorio público dedicado a Releases o un hosting estático). No se debe cambiar la visibilidad de VTablasPPL solo para distribuir el instalador.

## iOS

La configuración iOS usa el identificador `com.khleoalba.vtablasppl` y el mínimo iOS 13.0, requerido por la versión actual de `share_plus`.

El workflow compila iOS sin firma y empaqueta una IPA para que cada tester la importe en SideStore/AltStore y la firme con su propio Apple ID. La IPA no se instala directamente ni es una distribución TestFlight; cada tester debe completar la firma en su dispositivo. Para TestFlight/App Store se necesitaría el proceso de firma y aprovisionamiento de Apple.

## Funciones y límites de la beta

- El consenso del asesor describe coincidencias entre familias de señales; no es una probabilidad de acierto.
- El backtest excluye el día objetivo y usa solo el histórico disponible antes de ese día. Sus intervalos y z son descriptivos, no una prueba de ventaja predictiva.
- La integración NVIDIA BYOK está documentada, pero todavía no está implementada en la interfaz de la aplicación. No anunciar el asistente IA como función disponible hasta terminar su implementación y pruebas.
- No se debe ajustar el asesor ni prometer resultados basándose en una muestra pequeña.

## Publicación de una versión estable

El workflow de Release ya no se ejecuta por cada push a `master`: solo responde a un tag `v*` o a una ejecución manual desde `master`. Antes de crear el tag, la versión del tag debe coincidir con la versión declarada en `pubspec.yaml`.

Aunque el APK se firme con el keystore estable, la Release creada dentro de este repositorio privado seguirá siendo privada. Para que testers externos descarguen el APK se necesita el canal público separado descrito arriba.
