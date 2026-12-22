# Preparación de la beta de VTablasPPL

## Compilación y publicación

El workflow **Beta Android y publicación en Releases** se ejecuta con cada push a `mejora/asesor-validacion-honesta` y:
1. Instala dependencias con Flutter estable.
2. Ejecuta `flutter analyze` y toda la suite `flutter test`.
3. Cuando se solicita la publicación final, compila APK Android separadas por arquitectura (`--split-per-abi`).
4. Adjunta los APK a una GitHub Release prerelease ligada al commit exacto.
5. Limpia los artefactos temporales de GitHub Actions al finalizar.

Los pushes normales solo validan; no generan APK. La Release de este repositorio privado requiere acceso al repositorio para descargarla.

## Firma Android

Si no se configuran secretos de firma, el workflow usa firma debug para pruebas iniciales. Para distribuir actualizaciones instalables sobre una versión anterior, configura una clave de firma propia y mantenla fuera del repositorio.

En Windows, con Java JDK instalado, genera una vez el keystore:

```powershell
keytool -genkeypair -v -keystore vtablasppl-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias vtablasppl
```

Guarda una copia de seguridad del archivo y sus contraseñas fuera del repositorio. Convierte el archivo a Base64:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("vtablasppl-upload.jks"))
```

En GitHub > Settings > Secrets and variables > Actions, configura:
- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

No subas el keystore ni las contraseñas al repositorio.

## Funciones incluidas y límites

- El motor Dart calcula rankings, estadísticas, consenso y backtests; NVIDIA no modifica esos resultados.
- El consenso describe coincidencias entre familias de señales; no es una probabilidad de acierto.
- El backtest walk-forward usa datos históricos anteriores al corte evaluado. Sus métricas son descriptivas y no garantizan resultados futuros.
- NVIDIA BYOK está integrado en la pantalla Herramientas > Inteligencia artificial · NVIDIA. Cada usuario introduce su propia API Key, que se guarda en almacenamiento seguro del dispositivo y no se incluye en el APK.
- La disponibilidad de modelos, límites y consumo depende de la cuenta NVIDIA del usuario.
- La conexión real con una API Key propia debe probarse en el dispositivo; nunca se debe compartir la clave en el chat ni en el repositorio.

## Criterio para entregar la beta

La entrega queda lista cuando:
- `flutter analyze` termina sin errores.
- `flutter test` termina correctamente.
- La compilación Android release termina correctamente.
- La Release contiene los APK esperados y está asociada al commit beta correcto.

La prueba de conexión NVIDIA con la credencial del usuario y la validación visual en el teléfono se completan después de instalar el APK.
