package com.fabs.fitsanny

// Hosts the upstream ExercisePlayerView (talktofit-3d-exercises v2.2.4, plain View, no Compose) as a Flutter platform view.
//
// Contract with lib/components/talktofit_player.dart:
//   view type  "talktofit/player-view", creation params {"dataDir": String}: the folder with catalog.json, clips/, rigs/ ...
//   channel    "talktofit/player", one channel for all views; every call carries "viewId".
//   Dart -> native  load(viewId, exerciseId, sex "male"|"female"), setSpeed(viewId, speed), setPlaying(viewId, playing Boolean),
//                   selectMuscle(viewId, muscle Int? where 1 is the first muscle, null shows all),
//                   setMistake(viewId, mistakeId String?, wrong Boolean = true), dispose(viewId)
//   native -> Dart  ready(viewId), error(viewId, message), muscle(viewId, muscle Int; 0 is none)

import android.content.Context
import android.view.View
import app.talktofit.exerciseplayer.Exercise
import app.talktofit.exerciseplayer.ExerciseLibrary
import app.talktofit.exerciseplayer.ExercisePlayerView
import app.talktofit.exerciseplayer.ExerciseSex
import app.talktofit.exerciseplayer.ExerciseTheme
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import java.io.File
import kotlin.concurrent.thread

class TalktoFitPlayerPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private val views = HashMap<Int, TalktoFitPlayerView>()
    private val libraries = HashMap<String, Pair<ExerciseLibrary, List<Exercise>>>()

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val channel = MethodChannel(binding.binaryMessenger, CHANNEL).also { it.setMethodCallHandler(this) }
        this.channel = channel
        binding.platformViewRegistry.registerViewFactory(VIEW_TYPE, Factory(channel))
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        views.values.forEach { it.release() }
        views.clear()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val viewId = call.argument<Int>("viewId")
        val view = viewId?.let { views[it] }
        if (view == null) {
            result.error("no_view", "No player view with id $viewId", null)
            return
        }
        when (call.method) {
            "load" -> view.load(call.argument<String>("exerciseId"), call.argument<String>("sex"), result)
            "setSpeed" -> {
                val speed = call.argument<Double>("speed")
                if (speed == null) result.error("bad_args", "speed is required", null) else {
                    view.player.speed = speed.toFloat()
                    result.success(null)
                }
            }
            "setPlaying" -> {
                val playing = call.argument<Boolean>("playing")
                if (playing == null) result.error("bad_args", "playing is required", null) else {
                    view.player.playing = playing
                    result.success(null)
                }
            }
            "selectMuscle" -> {
                // Null shows all muscles, which the player calls 0.
                view.player.muscle = call.argument<Int>("muscle") ?: 0
                result.success(null)
            }
            "setMistake" -> {
                view.setMistake(call.argument<String>("mistakeId"), call.argument<Boolean>("wrong") ?: true, result)
            }
            "dispose" -> {
                view.release()
                views.remove(viewId)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun library(dir: File): Pair<ExerciseLibrary, List<Exercise>> = synchronized(libraries) {
        // Reads catalog.json, so callers are off the main thread. Cached so the catalog is parsed once per folder.
        libraries.getOrPut(dir.absolutePath) { ExerciseLibrary(dir).let { it to it.exercises() } }
    }

    private inner class Factory(private val channel: MethodChannel) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
        override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
            val dataDir = (args as? Map<*, *>)?.get("dataDir") as? String
            return TalktoFitPlayerView(context, viewId, dataDir?.let(::File), channel).also { views[viewId] = it }
        }
    }

    private inner class TalktoFitPlayerView(
        context: Context,
        private val viewId: Int,
        private val dataDir: File?,
        private val channel: MethodChannel,
    ) : PlatformView {
        val player = ExercisePlayerView(context)
        private var exercise: Exercise? = null
        private var released = false

        init {
            player.theme = ExerciseTheme.DARK
            player.onReady = { notify("ready", null) }
            player.onError = { notify("error", it.toString()) }
            player.onMuscle = { notify("muscle", it) }
        }

        private fun notify(method: String, value: Any?) {
            if (released) return
            channel.invokeMethod(method, mapOf("viewId" to viewId, "value" to value))
        }

        fun load(exerciseId: String?, sex: String?, result: MethodChannel.Result) {
            val body = when (sex) {
                "male" -> ExerciseSex.MALE
                "female" -> ExerciseSex.FEMALE
                else -> null
            }
            if (exerciseId == null || body == null) {
                result.error("bad_args", "exerciseId and sex (male|female) are required", null)
                return
            }
            val dir = dataDir
            if (dir == null) {
                result.error("no_data_dir", "The view was created without a dataDir", null)
                return
            }
            // Reads files, so off the main thread (as the upstream docs ask).
            thread {
                try {
                    val (library, exercises) = library(dir)
                    val found = exercises.firstOrNull { it.id == exerciseId }
                    player.post {
                        if (released) return@post result.success(null)
                        if (found == null) return@post result.error("unknown_exercise", "No exercise $exerciseId", null)
                        exercise = found
                        player.load(found, body, library)
                        result.success(null)
                    }
                } catch (e: Exception) {
                    player.post { result.error("load_failed", e.toString(), null) }
                }
            }
        }

        fun setMistake(mistakeId: String?, wrong: Boolean, result: MethodChannel.Result) {
            val mistake = mistakeId?.let { id -> exercise?.mistakes?.firstOrNull { it.id == id } }
            if (mistakeId != null && mistake == null) {
                result.error("unknown_mistake", "No mistake $mistakeId on the loaded exercise", null)
                return
            }
            player.compare(mistake, wrong)
            result.success(null)
        }

        fun release() {
            released = true
            player.onReady = null
            player.onError = null
            player.onMuscle = null
        }

        override fun getView(): View = player

        override fun dispose() {
            release()
            views.remove(viewId)
        }
    }

    companion object {
        const val CHANNEL = "talktofit/player"
        const val VIEW_TYPE = "talktofit/player-view"
    }
}
