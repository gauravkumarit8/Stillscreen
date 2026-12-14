package app.stillscreen.focus

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    // Listing apps is slow (each app name is a resource lookup), so it runs off
    // the main thread and names are remembered between calls.
    private val appLoader = Executors.newSingleThreadExecutor()
    private val labelCache = ConcurrentHashMap<String, String>()
    private var pendingNotificationResult: MethodChannel.Result? = null

    // Set when a shortcut or the Quick Settings tile opens the app asking to
    // start a session. Dart reads it once; it expires so a stale request can
    // never start a session later by surprise.
    private var launchAction: String? = null
    private var launchActionAt = 0L

    private fun rememberLaunchAction(intent: Intent?) {
        if (intent?.action == ACTION_START_FOCUS) {
            launchAction = "start_focus"
            launchActionAt = System.currentTimeMillis()
        }
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        rememberLaunchAction(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        rememberLaunchAction(intent)
    }

    override fun onResume() {
        super.onResume()
        updateRecentsVisibility()
    }

    /**
     * While a session runs, hide Stillscreen from the recent apps list, so it
     * cannot be swiped away by mistake. Some phones (Xiaomi, for one) stop an
     * app that is swiped away, and that switches blocking off. It comes back
     * in the list when the session ends.
     */
    private fun updateRecentsVisibility() {
        val hide = BlockStore.isSessionActive(this)
        try {
            val am = getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
            for (task in am.appTasks) {
                val component = task.taskInfo.baseIntent?.component
                if (component?.className == MainActivity::class.java.name) {
                    task.setExcludeFromRecents(hide)
                }
            }
        } catch (e: Exception) {
            // Not available on this phone. Nothing else depends on it.
        }
    }

    override fun onDestroy() {
        appLoader.shutdown()
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_NOTIFICATIONS) {
            pendingNotificationResult?.success(
                grantResults.firstOrNull() == android.content.pm.PackageManager.PERMISSION_GRANTED
            )
            pendingNotificationResult = null
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAccessibilityEnabled" -> result.success(isAccessibilityEnabled())

                    "openAccessibilitySettings" -> {
                        startActivity(
                            Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        )
                        result.success(null)
                    }

                    "getInstalledApps" -> appLoader.execute {
                        val apps = try {
                            launchableApps()
                        } catch (e: Exception) {
                            null
                        }
                        runOnUiThread {
                            if (apps != null) {
                                result.success(apps)
                            } else {
                                result.error("apps_failed", "Could not list apps", null)
                            }
                        }
                    }

                    "setBlockedApps" -> {
                        val packages = (call.arguments as? List<*>)
                            ?.filterIsInstance<String>()
                            ?.toSet()
                            ?: emptySet()
                        BlockStore.setBlocked(this, packages)
                        result.success(null)
                    }

                    "startSession" -> {
                        val durationMs = (call.arguments as Number).toLong()
                        BlockStore.startSession(this, durationMs)
                        updateRecentsVisibility()
                        result.success(null)
                    }

                    "setWindDown" -> {
                        val args = call.arguments as Map<*, *>
                        BlockStore.setWindDown(
                            this,
                            enabled = args["enabled"] as? Boolean ?: false,
                            days = (args["days"] as? List<*>)
                                ?.filterIsInstance<Int>()?.toSet() ?: emptySet(),
                            startMinute = (args["startMinute"] as? Number)?.toInt() ?: 0,
                            endMinute = (args["endMinute"] as? Number)?.toInt() ?: 0,
                            packages = (args["packages"] as? List<*>)
                                ?.filterIsInstance<String>()?.toSet() ?: emptySet(),
                            study = args["study"] as? Boolean ?: false
                        )
                        result.success(null)
                    }

                    "consumeLaunchAction" -> {
                        val fresh = System.currentTimeMillis() - launchActionAt < 15_000L
                        result.success(if (fresh) launchAction else null)
                        launchAction = null
                    }

                    "getManufacturer" -> result.success(Build.MANUFACTURER ?: "")

                    "isBatteryOptimizationIgnored" -> {
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    }

                    "openBatterySettings" -> {
                        // Opens the system list, so no special permission is needed.
                        val opened = tryStart(
                            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                        )
                        if (!opened) openAppInfo()
                        result.success(null)
                    }

                    "openAutostartSettings" -> result.success(openAutostart())

                    "openAppInfo" -> {
                        openAppInfo()
                        result.success(null)
                    }

                    "requestNotificationPermission" -> {
                        val granted = Build.VERSION.SDK_INT < 33 ||
                            androidx.core.content.ContextCompat.checkSelfPermission(
                                this, NOTIFICATION_PERMISSION
                            ) == android.content.pm.PackageManager.PERMISSION_GRANTED
                        if (granted) {
                            result.success(true)
                        } else {
                            pendingNotificationResult?.success(false)
                            pendingNotificationResult = result
                            androidx.core.app.ActivityCompat.requestPermissions(
                                this, arrayOf(NOTIFICATION_PERMISSION), REQUEST_NOTIFICATIONS
                            )
                        }
                    }

                    "notificationsAllowed" -> result.success(
                        androidx.core.app.NotificationManagerCompat.from(this)
                            .areNotificationsEnabled()
                    )

                    "configureReminder" -> {
                        val args = call.arguments as Map<*, *>
                        Reminder.configure(
                            this,
                            enabled = args["enabled"] as? Boolean ?: false,
                            minuteOfDay = (args["minuteOfDay"] as? Number)?.toInt() ?: 18 * 60,
                            title = args["title"] as? String ?: "Time to focus",
                            body = args["body"] as? String
                                ?: "A short session keeps your streak going.",
                            goalMinutes = (args["goalMinutes"] as? Number)?.toInt() ?: 10
                        )
                        result.success(null)
                    }

                    "markGoalReached" -> {
                        Reminder.markGoalReached(this, call.arguments as? String ?: "")
                        result.success(null)
                    }

                    "setMindfulPause" -> {
                        val args = call.arguments as Map<*, *>
                        PauseStore.configure(
                            this,
                            enabled = args["enabled"] as? Boolean ?: false,
                            seconds = (args["seconds"] as? Number)?.toInt() ?: 10,
                            graceMinutes = (args["graceMinutes"] as? Number)?.toInt() ?: 5,
                            packages = (args["packages"] as? List<*>)
                                ?.filterIsInstance<String>()?.toSet() ?: emptySet()
                        )
                        result.success(null)
                    }

                    "getPauseSummary" -> result.success(PauseStore.summary(this))

                    "getAppInfo" -> {
                        try {
                            val info = packageManager.getPackageInfo(packageName, 0)
                            result.success(
                                mapOf(
                                    "versionName" to (info.versionName ?: ""),
                                    "versionCode" to
                                        androidx.core.content.pm.PackageInfoCompat
                                            .getLongVersionCode(info),
                                    "device" to "${Build.MANUFACTURER} ${Build.MODEL}",
                                    "androidVersion" to
                                        "${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})"
                                )
                            )
                        } catch (e: Exception) {
                            result.error("app_info_failed", e.message, null)
                        }
                    }

                    "sendFeedback" -> {
                        val args = call.arguments as Map<*, *>
                        val intent = Intent(Intent.ACTION_SENDTO).apply {
                            data = Uri.parse("mailto:")
                            putExtra(Intent.EXTRA_EMAIL, arrayOf(args["to"] as? String ?: ""))
                            putExtra(Intent.EXTRA_SUBJECT, args["subject"] as? String ?: "")
                            putExtra(Intent.EXTRA_TEXT, args["body"] as? String ?: "")
                        }
                        result.success(tryStart(intent))
                    }

                    "openUrl" -> result.success(
                        tryStart(Intent(Intent.ACTION_VIEW, Uri.parse(call.arguments as? String ?: "")))
                    )

                    "getAppIcon" -> {
                        val args = call.arguments as Map<*, *>
                        val pkg = args["package"] as? String ?: ""
                        val size = (args["size"] as? Number)?.toInt() ?: 96
                        appLoader.execute {
                            val png = try {
                                iconPng(pkg, size)
                            } catch (e: Exception) {
                                null
                            }
                            runOnUiThread { result.success(png) }
                        }
                    }

                    "openPipSettings" -> result.success(
                        tryStart(Intent("android.settings.PICTURE_IN_PICTURE_SETTINGS"))
                    )

                    "extendSession" -> result.success(
                        BlockStore.extendSession(this, (call.arguments as Number).toLong() * 60_000L)
                    )

                    "focusChosenHistory" -> result.success(BlockStore.focusChosenHistory(this))

                    "setStreak" -> {
                        val a = call.arguments as? Map<*, *>
                        BlockStore.setStreak(
                            this,
                            (a?.get("days") as? Number)?.toInt() ?: 0,
                            a?.get("goalDone") as? Boolean ?: false,
                            (a?.get("minutesToGoal") as? Number)?.toInt() ?: 0
                        )
                        result.success(null)
                    }

                    "setExam" -> {
                        val a = call.arguments as? Map<*, *>
                        BlockStore.setExam(
                            this,
                            a?.get("name") as? String,
                            (a?.get("y") as? Number)?.toInt(),
                            (a?.get("m") as? Number)?.toInt(),
                            (a?.get("d") as? Number)?.toInt()
                        )
                        result.success(null)
                    }

                    "setSessionSubject" -> {
                        BlockStore.setSessionSubject(this, call.arguments as? String ?: "")
                        result.success(null)
                    }

                    "setReason" -> {
                        BlockStore.setReason(this, call.arguments as? String ?: "")
                        result.success(null)
                    }

                    "lastActive" -> result.success(BlockStore.lastActive(this))

                    "isServiceConnected" -> result.success(
                        // A service that handled an app change a moment ago is
                        // certainly running, even if Android's bookkeeping lags.
                        BlockerAccessibilityService.connected ||
                            System.currentTimeMillis() - BlockStore.lastActive(this) < 25_000L
                    )

                    "blockDiagnostics" -> result.success(BlockStore.diagnostics(this))

                    "processExits" -> result.success(recentExits())

                    "openAppPermissions" -> result.success(openMiuiPermissions())

                    "shareImage" -> {
                        val args = call.arguments as Map<*, *>
                        val bytes = args["bytes"] as? ByteArray
                        val text = args["text"] as? String ?: ""
                        if (bytes == null) {
                            result.error("no_image", "No image data", null)
                        } else {
                            try {
                                shareImage(bytes, text)
                                result.success(null)
                            } catch (e: Exception) {
                                result.error("share_failed", e.message, null)
                            }
                        }
                    }

                    "shareText" -> {
                        val text = (call.arguments as? Map<*, *>)?.get("text") as? String ?: ""
                        try {
                            shareText(text)
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("share_failed", e.message, null)
                        }
                    }

                    "stopSession" -> {
                        BlockStore.stopSession(this)
                        updateRecentsVisibility()
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun isAccessibilityEnabled(): Boolean {
        val ours = ComponentName(this, BlockerAccessibilityService::class.java)
        val enabled = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return enabled.split(':').any { ComponentName.unflattenFromString(it) == ours }
    }

    private fun launchableApps(): List<Map<String, Any>> {
        val pm = packageManager
        val protectedApps = BlockStore.protectedPackages(this)
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        return pm.queryIntentActivities(launcher, 0)
            .filter { it.activityInfo.packageName !in protectedApps }
            .distinctBy { it.activityInfo.packageName }
            .map { info ->
                val pkg = info.activityInfo.packageName
                val label = labelCache.getOrPut(pkg) { info.loadLabel(pm).toString() }
                val category = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    info.activityInfo.applicationInfo.category
                } else {
                    -1
                }
                mapOf("package" to pkg, "label" to label, "category" to category)
            }
            .sortedBy { (it["label"] as String).lowercase() }
    }

    /** Saves the image to our cache and opens Android's share sheet. */
    private fun shareImage(bytes: ByteArray, text: String) {
        val dir = java.io.File(cacheDir, "share").apply { mkdirs() }
        val file = java.io.File(dir, "stillscreen-streak.png")
        file.writeBytes(bytes)
        val uri = androidx.core.content.FileProvider.getUriForFile(
            this, "$packageName.fileprovider", file
        )
        val send = Intent(Intent.ACTION_SEND).apply {
            type = "image/png"
            putExtra(Intent.EXTRA_STREAM, uri)
            if (text.isNotEmpty()) putExtra(Intent.EXTRA_TEXT, text)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivity(Intent.createChooser(send, "Share your streak"))
    }

    /** Opens Android's share sheet with plain text. */
    private fun shareText(text: String) {
        val send = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_TEXT, text)
        }
        startActivity(Intent.createChooser(send, "Challenge a friend"))
    }

    /** An app's icon as a small PNG. Runs on the background thread. */
    private fun iconPng(pkg: String, sizePx: Int): ByteArray {
        val drawable = packageManager.getApplicationIcon(pkg)
        val bitmap = android.graphics.Bitmap.createBitmap(
            sizePx, sizePx, android.graphics.Bitmap.Config.ARGB_8888
        )
        drawable.setBounds(0, 0, sizePx, sizePx)
        drawable.draw(android.graphics.Canvas(bitmap))
        val out = java.io.ByteArrayOutputStream()
        bitmap.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, out)
        bitmap.recycle()
        return out.toByteArray()
    }

    private fun tryStart(intent: Intent): Boolean = try {
        startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (e: Exception) {
        false
    }

    /**
     * Xiaomi (MIUI and HyperOS) keeps "Display pop-up windows while running in
     * the background" in its own permission screen. Without it the phone
     * silently refuses to open the block screen. Returns false when the Xiaomi
     * screen is not there, and the Flutter side falls back to app info.
     */
    private fun openMiuiPermissions(): Boolean {
        val editor = Intent("miui.intent.action.APP_PERM_EDITOR").apply {
            setClassName(
                "com.miui.securitycenter",
                "com.miui.permcenter.permissions.PermissionsEditorActivity"
            )
            putExtra("extra_pkgname", packageName)
        }
        if (tryStart(editor)) return true
        val plain = Intent("miui.intent.action.APP_PERM_EDITOR").apply {
            setPackage("com.miui.securitycenter")
            putExtra("extra_pkgname", packageName)
        }
        return tryStart(plain)
    }

    /** Why Android last stopped this app, newest first. Needs Android 11. */
    private fun recentExits(): List<Map<String, Any>> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return emptyList()
        return try {
            val am = getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
            am.getHistoricalProcessExitReasons(packageName, 0, 4).map { info ->
                mapOf(
                    "reason" to exitReasonText(info.reason),
                    "at" to info.timestamp,
                    "detail" to (info.description ?: ""),
                )
            }
        } catch (e: Exception) {
            emptyList()
        }
    }

    private fun exitReasonText(code: Int): String = when (code) {
        1 -> "the app closed itself"
        2 -> "killed by the system"
        3 -> "killed for low memory"
        4 -> "crashed"
        5 -> "crashed (native code)"
        6 -> "stopped responding"
        7 -> "failed to start"
        8 -> "a permission changed"
        9 -> "used too many resources"
        10 -> "closed by you"
        11 -> "stopped by a user switch"
        12 -> "a service it needed stopped"
        14 -> "frozen by the phone"
        15 -> "app state changed"
        16 -> "app was updated"
        else -> "stopped for another reason"
    }

    private fun openAppInfo(): Boolean = tryStart(
        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
    )

    /**
     * Best effort: these manufacturer screens are not part of Android and can
     * change between phone models and software versions. Returns false when
     * none opened, and the Flutter side falls back to app info.
     */
    private fun openAutostart(): Boolean {
        val candidates = listOf(
            "com.miui.securitycenter" to "com.miui.permcenter.autostart.AutoStartManagementActivity",
            "com.coloros.safecenter" to "com.coloros.safecenter.permission.startup.StartupAppListActivity",
            "com.oppo.safe" to "com.oppo.safe.permission.startup.StartupAppListActivity",
            "com.vivo.permissionmanager" to "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
            "com.huawei.systemmanager" to "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"
        )
        return candidates.any { (pkg, cls) ->
            tryStart(Intent().setComponent(ComponentName(pkg, cls)))
        }
    }

    companion object {
        const val CHANNEL = "app.stillscreen.focus/blocking"
        const val ACTION_START_FOCUS = "app.stillscreen.focus.START_FOCUS"
        const val NOTIFICATION_PERMISSION = "android.permission.POST_NOTIFICATIONS"
        const val REQUEST_NOTIFICATIONS = 7001
    }
}
