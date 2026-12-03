
package tn.isetbizerte.tp3_channels

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel

class MainActivity : FlutterActivity() {

    // Les quatre fonctionnalités
    private val CHANNEL_INFOS = "appareil/infos"
    private val CHANNEL_VIBRER = "appareil/vibrer"
    private val CHANNEL_LUMIERE = "capteur/lumiere"

    private val CHANNEL_PERMISSION = "audio/permission"
    private val CHANNEL_AUDIO = "audio/niveau"

    // Capteur de lumière
    private var lightSensorManager: SensorManager? = null
    private var lightSensorListener: SensorEventListener? = null

    // Coroutine scope
    private val scope = MainScope()

    // Permission microphone
    private var resultatPermission: MethodChannel.Result? = null

    companion object {
        private const val REQ_MICRO = 42
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // =====================================
        // CANAL 1 : INFORMATIONS DU TELEPHONE
        // =====================================

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_INFOS
        ).setMethodCallHandler { call, result ->

            if (call.method == "lire") {

                val infos = mapOf(
                    "fabricant" to Build.MANUFACTURER,
                    "modele" to Build.MODEL,
                    "version" to Build.VERSION.RELEASE,
                    "sdk" to Build.VERSION.SDK_INT
                )

                result.success(infos)

            } else {
                result.notImplemented()
            }
        }

        // =====================================
        // CANAL 2 : VIBRATION
        // =====================================

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_VIBRER
        ).setMethodCallHandler { call, result ->

            if (call.method == "vibrer") {

                val motif = call.argument<String>("motif")

                val motifs = mapOf(
                    "court" to longArrayOf(0, 200),
                    "long" to longArrayOf(0, 700),
                    "sos" to longArrayOf(
                        0, 150, 100, 150, 100, 150,
                        300, 450, 100, 450, 100, 450,
                        300, 150, 100, 150, 100, 150
                    )
                )

                val pattern = motifs[motif]

                if (pattern == null) {

                    result.error(
                        "MOTIF_INCONNU",
                        "Motif de vibration inconnu",
                        motif
                    )

                } else {

                    val vibrator =
                        getSystemService(Vibrator::class.java)

                    if (vibrator == null || !vibrator.hasVibrator()) {

                        result.error(
                            "PAS_DE_VIBREUR",
                            "Aucun vibreur disponible",
                            null
                        )

                    } else {

                        vibrator.vibrate(
                            VibrationEffect.createWaveform(pattern, -1)
                        )

                        result.success(true)
                    }
                }

            } else {
                result.notImplemented()
            }
        }

        // =====================================
        // CANAL 3 : CAPTEUR DE LUMIERE
        // =====================================

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_LUMIERE
        ).setStreamHandler(object : EventChannel.StreamHandler {

            override fun onListen(
                arguments: Any?,
                events: EventChannel.EventSink
            ) {

                lightSensorManager =
                    getSystemService(Context.SENSOR_SERVICE) as SensorManager

                val sensor = lightSensorManager?.getDefaultSensor(
                    Sensor.TYPE_LIGHT
                )

                if (sensor == null) {

                    events.error(
                        "CAPTEUR_ABSENT",
                        "Aucun capteur de lumière disponible",
                        null
                    )

                    return
                }

                lightSensorListener = object : SensorEventListener {

                    override fun onSensorChanged(event: SensorEvent) {
                        val lux = event.values[0].toDouble()
                        events.success(lux)
                    }

                    override fun onAccuracyChanged(
                        sensor: Sensor?,
                        accuracy: Int
                    ) {
                    }
                }

                val registered = lightSensorManager?.registerListener(
                    lightSensorListener,
                    sensor,
                    SensorManager.SENSOR_DELAY_NORMAL
                ) ?: false

                if (!registered) {
                    events.error(
                        "ERREUR_CAPTEUR",
                        "Impossible de démarrer le capteur",
                        null
                    )
                }
            }

            override fun onCancel(arguments: Any?) {

                lightSensorListener?.let {
                    lightSensorManager?.unregisterListener(it)
                }

                lightSensorListener = null
                lightSensorManager = null
            }
        })

        // =====================================
        // CANAL 4 : PERMISSION MICROPHONE
        // =====================================

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_PERMISSION
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                "demander" -> {

                    if (
                        checkSelfPermission(
                            Manifest.permission.RECORD_AUDIO
                        ) == PackageManager.PERMISSION_GRANTED
                    ) {

                        result.success(true)

                    } else {

                        resultatPermission = result

                        requestPermissions(
                            arrayOf(Manifest.permission.RECORD_AUDIO),
                            REQ_MICRO
                        )
                    }
                }

                else -> result.notImplemented()
            }
        }

        // =====================================
        // CANAL 5 : NIVEAU SONORE
        // =====================================

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_AUDIO
        ).setStreamHandler(NiveauSonore(scope))
    }

    // =====================================
    // RESULTAT DE LA PERMISSION
    // =====================================

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {

        super.onRequestPermissionsResult(
            requestCode,
            permissions,
            grantResults
        )

        if (requestCode == REQ_MICRO) {

            val accordee =
                grantResults.isNotEmpty() &&
                        grantResults[0] == PackageManager.PERMISSION_GRANTED

            resultatPermission?.success(accordee)
            resultatPermission = null
        }
    }

    // =====================================
    // LIBERATION DES RESSOURCES
    // =====================================

    override fun onDestroy() {

        lightSensorListener?.let {
            lightSensorManager?.unregisterListener(it)
        }

        lightSensorListener = null
        lightSensorManager = null

        scope.cancel()

        super.onDestroy()
    }
}
