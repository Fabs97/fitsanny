package com.fabs.fitsanny

// SPIKE (throwaway): hosts upstream ExercisePlayerView (talktofit-3d-exercises v2.2.4) in a Flutter platform view.

import android.content.Context
import android.graphics.Bitmap
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.PixelCopy
import android.view.View
import app.talktofit.exerciseplayer.Exercise
import app.talktofit.exerciseplayer.ExerciseLibrary
import app.talktofit.exerciseplayer.ExercisePlayerView
import app.talktofit.exerciseplayer.ExerciseSex
import app.talktofit.exerciseplayer.ExerciseTheme
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import java.io.File
import kotlin.concurrent.thread

private const val TAG = "TalkSpike"

/** Android 12+ only. Below that the Dart side must not create the view (the AAR declares minSdk 31). */
const val TALKTOFIT_MIN_SDK = 31

fun registerTalkToFitSpike(binding: FlutterPlugin.FlutterPluginBinding, context: Context) {
    val messenger = binding.binaryMessenger
    binding.platformViewRegistry.registerViewFactory("fitsanny/talktofit-player", TalkToFitFactory(messenger))
    MethodChannel(messenger, "fitsanny/talktofit").setMethodCallHandler { call, result ->
        when (call.method) {
            "supported" -> result.success(Build.VERSION.SDK_INT >= TALKTOFIT_MIN_SDK)
            "sdkInt" -> result.success(Build.VERSION.SDK_INT)
            "dataDir" -> result.success(File(context.filesDir, "talktofit").apply { mkdirs() }.absolutePath)
            else -> result.notImplemented()
        }
    }
}

private class TalkToFitFactory(private val messenger: BinaryMessenger) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        TalkToFitView(context, messenger, viewId)
}

private class TalkToFitView(context: Context, messenger: BinaryMessenger, id: Int) : PlatformView {
    private val created = SystemClock.elapsedRealtime()
    private val player = ExercisePlayerView(context)
    private val channel = MethodChannel(messenger, "fitsanny/talktofit-player/$id")
    private var loadedAt = 0L
    private var exercises: List<Exercise> = emptyList()
    private var library: ExerciseLibrary? = null

    // Rate of distinct clip frames drawn (onFrame fires when the shown frame changes).
    private var windowStart = 0L
    private var windowFrames = 0
    private var totalFrames = 0

    init {
        player.theme = ExerciseTheme.DARK
        player.onReady = {
            val now = SystemClock.elapsedRealtime()
            Log.i(TAG, "onReady viewCreated->ready=${now - created}ms load->ready=${now - loadedAt}ms")
            channel.invokeMethod("ready", mapOf("sinceCreateMs" to now - created, "sinceLoadMs" to now - loadedAt))
        }
        player.onError = {
            Log.e(TAG, "onError", it)
            channel.invokeMethod("error", it.toString())
        }
        player.onMuscle = { channel.invokeMethod("muscle", it) }
        player.onFrame = {
            val now = SystemClock.elapsedRealtime()
            if (windowStart == 0L) windowStart = now
            windowFrames++
            totalFrames++
            if (now - windowStart >= 2000) {
                val fps = windowFrames * 1000f / (now - windowStart)
                Log.i(TAG, "distinct-frames/s=$fps (total=$totalFrames)")
                channel.invokeMethod("fps", fps.toDouble())
                windowStart = now
                windowFrames = 0
            }
        }
        channel.setMethodCallHandler(::onCall)
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "open" -> {
                // Reads files, so off the main thread (as the upstream docs ask).
                val dir = File(call.argument<String>("dir")!!)
                val id = call.argument<String>("id")!!
                val sex = ExerciseSex.valueOf(call.argument<String>("sex")!!)
                thread {
                    val t0 = SystemClock.elapsedRealtime()
                    try {
                        val lib = library ?: ExerciseLibrary(dir).also { library = it }
                        if (exercises.isEmpty()) exercises = lib.exercises()
                        val parsed = SystemClock.elapsedRealtime() - t0
                        val exercise = exercises.first { it.id == id }
                        player.post {
                            loadedAt = SystemClock.elapsedRealtime()
                            player.load(exercise, sex, lib)
                            result.success(
                                mapOf(
                                    "catalogParseMs" to parsed,
                                    "catalogSize" to exercises.size,
                                    "name" to exercise.name,
                                    "muscles" to exercise.muscles.map { it.name },
                                    "mistakes" to exercise.mistakes.map { it.label },
                                )
                            )
                        }
                    } catch (e: Exception) {
                        Log.e(TAG, "open failed", e)
                        player.post { result.error("open", e.toString(), null) }
                    }
                }
            }
            "sex" -> {
                // Same exercise, other body.
                val exercise = exercises.first { it.id == call.argument<String>("id")!! }
                loadedAt = SystemClock.elapsedRealtime()
                player.load(exercise, ExerciseSex.valueOf(call.argument<String>("sex")!!), library!!)
                result.success(null)
            }
            "speed" -> { player.speed = (call.arguments as Double).toFloat(); result.success(null) }
            "snapshot" -> {
                // Reads the GL surface itself (PixelCopy), so the check does not depend on the screen compositor.
                val name = call.arguments as String
                val bitmap = Bitmap.createBitmap(player.width, player.height, Bitmap.Config.ARGB_8888)
                PixelCopy.request(player, bitmap, { code ->
                    if (code == PixelCopy.SUCCESS) {
                        val dir = player.context.getExternalFilesDir(null)
                        File(dir, "snap-$name.png").outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
                    }
                    result.success(code)
                }, Handler(Looper.getMainLooper()))
            }
            "playing" -> { player.playing = call.arguments as Boolean; result.success(null) }
            "muscle" -> { player.muscle = call.arguments as Int; result.success(null) }
            "mistake" -> {
                // index into the exercise's mistakes, or -1 for none; "wrong" false shows the good form there.
                val index = call.argument<Int>("index")!!
                val ex = exercises.first { it.id == call.argument<String>("id")!! }
                player.compare(ex.mistakes.getOrNull(index), call.argument<Boolean>("wrong")!!)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    override fun getView(): View = player

    override fun dispose() {
        channel.setMethodCallHandler(null)
        player.onReady = null
        player.onError = null
        player.onMuscle = null
        player.onFrame = null
    }
}
