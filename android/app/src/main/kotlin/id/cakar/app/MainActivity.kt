package id.cakar.app

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val lockExecutor = Executors.newSingleThreadExecutor()

    override fun onCreate(savedInstanceState: Bundle?) {
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val preferences = getSharedPreferences("appearance-v1", MODE_PRIVATE)
        val locks = DevicePin(applicationContext)
        val pending = PendingTransactionKeys(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "id.cakar.app/device").setMethodCallHandler { call, result ->
            if (call.method == "readAppearance") {
                result.success(mapOf(
                    "locale" to preferences.getString("locale", null),
                    "theme" to preferences.getString("theme", "system"),
                    "hide" to preferences.getBoolean("hide", false)
                ))
            } else if (call.method == "writeAppearance") {
                val theme = call.argument<String>("theme")
                val locale = call.argument<String>("locale")
                val hide = call.argument<Boolean>("hide")
                if (theme !in listOf("system", "light", "dark") || locale !in listOf(null, "id", "en") || hide == null) {
                    result.error("SETTINGS_INVALID", null, null)
                } else {
                    lockExecutor.execute {
                        val saved = preferences.edit().putString("theme", theme)
                            .putString("locale", locale).putBoolean("hide", hide).commit()
                        runOnUiThread { result.success(saved) }
                    }
                }
            } else if (call.method in listOf("acquirePendingTransaction", "resolvePendingTransaction")) {
                val intent = call.argument<String>("intent")
                val key = call.argument<String>("key")
                if (intent == null || key == null) {
                    result.error("TRANSACTION_RETRY_UNAVAILABLE", null, null)
                } else {
                    lockExecutor.execute {
                        try {
                            val value = if (call.method == "acquirePendingTransaction") pending.acquire(intent, key)
                                else { pending.resolve(intent, key); null }
                            runOnUiThread { result.success(value) }
                        } catch (_: Exception) {
                            runOnUiThread { result.error("TRANSACTION_RETRY_UNAVAILABLE", null, null) }
                        }
                    }
                }
            } else if (call.method == "receiptPickerPending") {
                val pendingSelection = call.argument<Boolean>("pending")
                val pickerState = getSharedPreferences("receipt-picker-v1", MODE_PRIVATE)
                lockExecutor.execute {
                    val wasPending = pickerState.getBoolean("pending", false)
                    val saved = pickerState.edit().putBoolean("pending", pendingSelection ?: false).commit()
                    runOnUiThread {
                        if (saved) result.success(wasPending)
                        else result.error("RECEIPT_PICKER_STATE_UNAVAILABLE", null, null)
                    }
                }
            } else if (call.method == "openNotificationSettings") {
                val opened = tryOpen(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName)) ||
                    tryOpen(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", packageName, null)))
                result.success(opened)
            } else if (call.method in listOf("pinStatus", "setPin", "verifyPin", "clearPin")) {
                val owner = call.argument<String>("owner")
                if (owner.isNullOrBlank() || owner.length > 128) {
                    result.error("PIN_OWNER_INVALID", null, null)
                } else {
                    lockExecutor.execute {
                        try {
                            val data: Any? = when (call.method) {
                                "pinStatus" -> locks.status(owner)
                                "setPin" -> {
                                    locks.configure(owner, call.argument<String>("pin"), call.argument<Int>("seconds"))
                                    null
                                }
                                "verifyPin" -> locks.verify(owner, call.argument<String>("pin"))
                                "clearPin" -> {
                                    locks.clear(owner)
                                    null
                                }
                                else -> error("Unsupported operation")
                            }
                            runOnUiThread { result.success(data) }
                        } catch (_: Exception) {
                            runOnUiThread { result.error("DEVICE_LOCK_UNAVAILABLE", null, null) }
                        }
                    }
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun tryOpen(intent: Intent): Boolean = try {
        startActivity(intent)
        true
    } catch (_: ActivityNotFoundException) {
        false
    } catch (_: SecurityException) {
        false
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "id.cakar.app/device").setMethodCallHandler(null)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        lockExecutor.shutdown()
        super.onDestroy()
    }
}
