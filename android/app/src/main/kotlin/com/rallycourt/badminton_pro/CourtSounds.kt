package com.rallycourt.badminton_pro

import android.content.res.AssetManager
import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.FlutterInjector
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.IOException

/**
 * Plays the court sounds away from the main thread. Starting a sound can hold
 * its thread for longer than a frame, and Flutter draws on the main thread.
 */
class CourtSounds(private val assets: AssetManager, messenger: BinaryMessenger) {
    private val pool = SoundPool.Builder()
        .setMaxStreams(32)
        .setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build(),
        )
        .build()
    private val loading = HashMap<Int, MethodChannel.Result>()
    private val channel = MethodChannel(
        messenger,
        "rally_court/sounds",
        StandardMethodCodec.INSTANCE,
        messenger.makeBackgroundTaskQueue(),
    )

    init {
        pool.setOnLoadCompleteListener { _, id, status -> loaded(id, status == 0) }
        channel.setMethodCallHandler(::handle)
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "load" -> load(call.arguments as String, result)
            "play" -> {
                val volume = call.argument<Double>("volume")!!.toFloat()
                result.success(pool.play(call.argument<Int>("id")!!, volume, volume, 0, 0, 1f))
            }
            "stop" -> {
                pool.stop(call.arguments as Int)
                result.success(null)
            }
            "unload" -> {
                pool.unload(call.arguments as Int)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun load(asset: String, result: MethodChannel.Result) {
        val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)
        try {
            assets.openFd(key).use { file ->
                // The listener must find the answer waiting, however soon it calls.
                synchronized(loading) { loading[pool.load(file, 1)] = result }
            }
        } catch (error: IOException) {
            result.error("load", error.message, null)
        }
    }

    private fun loaded(id: Int, ready: Boolean) {
        val result = synchronized(loading) { loading.remove(id) } ?: return
        if (ready) result.success(id) else result.error("load", "Cannot decode sound $id", null)
    }

    fun release() {
        channel.setMethodCallHandler(null)
        pool.release()
    }
}
