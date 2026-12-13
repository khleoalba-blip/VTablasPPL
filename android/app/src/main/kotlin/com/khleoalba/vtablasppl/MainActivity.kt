package com.khleoalba.vtablasppl

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pedirAlmacenamiento()
    }

    // El historial de Prdcn se guarda en Descargas/vtablasppl/Prdcn.json. Para
    // escribir en la carpeta pública de descargas, Android 11 o más exige el
    // acceso a todos los archivos. Se pide una sola vez: si no se concede, la
    // app sigue trabajando con su copia interna y no molesta más.
    private fun pedirAlmacenamiento() {
        if (Build.VERSION.SDK_INT < 30) return
        if (Environment.isExternalStorageManager()) return
        val preferencias = getSharedPreferences("vtablasppl", MODE_PRIVATE)
        if (preferencias.getBoolean("permiso_almacenamiento", false)) return
        preferencias.edit().putBoolean("permiso_almacenamiento", true).apply()
        try {
            startActivity(
                Intent(
                    Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                    Uri.parse("package:$packageName")
                )
            )
        } catch (e: Exception) {
            try {
                startActivity(Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION))
            } catch (e2: Exception) {
                // Sin pantalla de permisos: queda la copia interna.
            }
        }
    }
}
