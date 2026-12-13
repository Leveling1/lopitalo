package com.youngsolver.lopitalo

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity

// FlutterFragmentActivity : demandé par local_auth (verrou du téléphone).
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Données de santé : pas de capture ni d'enregistrement de l'écran,
        // aperçu masqué dans les applications récentes (docs/securite.md §4.6).
        window.setFlags(
            WindowManager.LayoutParams.FLAG_SECURE,
            WindowManager.LayoutParams.FLAG_SECURE,
        )
    }
}
