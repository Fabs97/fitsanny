package com.fabs.fitsanny

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    // SPIKE (throwaway): registers the TalktoFit platform view. See TalkToFitSpike.kt.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(object : io.flutter.embedding.engine.plugins.FlutterPlugin {
            override fun onAttachedToEngine(binding: io.flutter.embedding.engine.plugins.FlutterPlugin.FlutterPluginBinding) {
                registerTalkToFitSpike(binding, applicationContext)
            }

            override fun onDetachedFromEngine(binding: io.flutter.embedding.engine.plugins.FlutterPlugin.FlutterPluginBinding) {}
        })
    }
}
