package com.hisn.app

import android.app.AppOpsManager
import android.app.usage.UsageStatsManager
import android.app.usage.UsageEvents
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.os.UserManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    @Suppress("DEPRECATION")
    private fun hasUsageAccess(): Boolean {
        val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
        } else {
            appOps.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName)
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "firasah/usage")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasAccess" -> result.success(hasUsageAccess())
                    "openAppSettings" -> try {
                        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                        result.success(null)
                    } catch (_: Exception) {
                        result.error("settings_unavailable", "Android app settings could not be opened.", null)
                    }
                    "openSettings" -> try {
                        startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                        result.success(null)
                    } catch (_: Exception) {
                        result.error("settings_unavailable", "Android usage access settings could not be opened.", null)
                    }
                    "queryToday" -> {
                        if (!hasUsageAccess()) {
                            result.error("permission_required", "Usage access is not granted.", null)
                        } else {
                            worker.execute {
                                try {
                                    val userManager = getSystemService(Context.USER_SERVICE) as UserManager
                                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && !userManager.isUserUnlocked) {
                                        throw IllegalStateException("Device is locked")
                                    }
                                    if (!hasUsageAccess()) throw SecurityException("Access revoked")
                                    val now = Calendar.getInstance()
                                    val today = (now.clone() as Calendar).apply {
                                        set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0)
                                        set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
                                    }
                                    val manager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
                                    val formatter = SimpleDateFormat("yyyy-MM-dd", Locale.US)
                                    val days = mutableListOf<Map<String, Any>>()
                                    val labels = mutableMapOf<String, String>()
                                    for (offset in 29 downTo 0) {
                                        val start = (today.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, -offset) }
                                        val end = (start.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, 1) }
                                        val until = minOf(end.timeInMillis, now.timeInMillis + 1)
                                        val stats = manager.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, start.timeInMillis, until)
                                            ?: continue
                                        val totals = linkedMapOf<String, Long>()
                                        for (item in stats) {
                                            // Android may expand a requested interval. Ignore buckets beginning outside it.
                                            if (item.firstTimeStamp < start.timeInMillis || item.firstTimeStamp >= end.timeInMillis) continue
                                            if (item.totalTimeInForeground <= 0 || item.packageName.isNullOrBlank()) continue
                                            if (!labels.containsKey(item.packageName)) {
                                                try {
                                                    val info = packageManager.getApplicationInfo(item.packageName, 0)
                                                    labels[item.packageName] = packageManager.getApplicationLabel(info).toString()
                                                } catch (_: Exception) { /* package name remains the fallback */ }
                                            }
                                            totals[item.packageName] = (totals[item.packageName] ?: 0L) + item.totalTimeInForeground
                                        }
                                        if (totals.isNotEmpty()) {
                                            val apps = totals.map { (name, millis) -> mapOf("package" to name, "foregroundMillis" to millis) }
                                            days.add(mapOf("day" to formatter.format(start.time), "apps" to apps))
                                        }
                                    }
                                    val eventStart = (today.clone() as Calendar).apply { add(Calendar.DAY_OF_YEAR, -7) }
                                    val rawEvents = if (call.argument<Boolean>("includeEvents") == true) manager.queryEvents(eventStart.timeInMillis, now.timeInMillis + 1) else null
                                    val event = UsageEvents.Event()
                                    val events = mutableListOf<Map<String, Any>>()
                                    while (rawEvents != null && rawEvents.hasNextEvent() && events.size < 100000) {
                                        rawEvents.getNextEvent(event)
                                        val type = when (event.eventType) {
                                            UsageEvents.Event.MOVE_TO_FOREGROUND -> "resume"
                                            UsageEvents.Event.MOVE_TO_BACKGROUND -> "pause"
                                            UsageEvents.Event.DEVICE_SHUTDOWN -> "boundary"
                                            else -> null
                                        }
                                        if (type != null) {
                                            val pkg = if (type == "boundary") "" else event.packageName ?: continue
                                            events.add(mapOf("package" to pkg, "timestamp" to event.timeStamp, "type" to type))
                                        }
                                    }
                                    if (!hasUsageAccess()) throw SecurityException("Access revoked")
                                    mainHandler.post { result.success(mapOf("days" to days, "events" to events, "labels" to labels)) }
                                } catch (_: SecurityException) {
                                    mainHandler.post { result.error("permission_required", "Usage access is not granted.", null) }
                                } catch (_: Exception) {
                                    mainHandler.post { result.error("usage_unavailable", "Android usage data is unavailable.", null) }
                                }
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        worker.shutdown()
        super.onDestroy()
    }
}
