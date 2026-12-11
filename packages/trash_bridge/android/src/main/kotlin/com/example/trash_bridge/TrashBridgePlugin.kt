package com.example.trash_bridge

import android.app.Activity
import android.content.ContentUris
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

class TrashBridgePlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.ActivityResultListener {

    private lateinit var channel: MethodChannel
    private var activity: Activity? = null
    private var activityBinding: ActivityPluginBinding? = null
    private var pendingResult: MethodChannel.Result? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, CHANNEL)
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        activityBinding = binding
        binding.addActivityResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        detachActivity()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        onAttachedToActivity(binding)
    }

    override fun onDetachedFromActivity() {
        detachActivity()
    }

    private fun detachActivity() {
        activityBinding?.removeActivityResultListener(this)
        activityBinding = null
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isSupported" -> result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.R)
            "moveToTrash" -> moveToTrash(call, result)
            else -> result.notImplemented()
        }
    }

    private fun moveToTrash(call: MethodCall, result: MethodChannel.Result) {
        val host = activity
        if (host == null) {
            result.error("no_activity", "No foreground activity is attached.", null)
            return
        }
        val ids = call.argument<List<String>>("ids").orEmpty()
        if (ids.isEmpty()) {
            result.success(true)
            return
        }
        if (pendingResult != null) {
            result.error("busy", "Another trash request is already running.", null)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            result.error(
                "unsupported",
                "Moving photos to the recycle bin requires Android 11 or newer.",
                null,
            )
            return
        }

        val uris = ArrayList<Uri>(ids.size)
        for (id in ids) {
            val numericId = id.toLongOrNull() ?: continue
            uris.add(
                ContentUris.withAppendedId(
                    MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                    numericId,
                ),
            )
        }
        if (uris.isEmpty()) {
            result.success(false)
            return
        }

        try {
            val pendingIntent = MediaStore.createTrashRequest(
                host.contentResolver,
                uris,
                true,
            )
            pendingResult = result
            host.startIntentSenderForResult(
                pendingIntent.intentSender,
                REQUEST_TRASH,
                null,
                0,
                0,
                0,
            )
        } catch (e: Exception) {
            pendingResult = null
            result.error("trash_failed", e.message, null)
        }
    }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ): Boolean {
        if (requestCode != REQUEST_TRASH) {
            return false
        }
        val result = pendingResult ?: return true
        pendingResult = null
        result.success(resultCode == Activity.RESULT_OK)
        return true
    }

    private companion object {
        const val CHANNEL = "photo_sweep/trash"
        const val REQUEST_TRASH = 47219
    }
}
