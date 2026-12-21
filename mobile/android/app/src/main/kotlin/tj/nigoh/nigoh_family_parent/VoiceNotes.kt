// Файл: сабт ва навохтани паёмҳои овозии чат (AAC дар M4A) бо MediaRecorder ва MediaPlayer —
// бе plugin-и иловагӣ, то APK калон нашавад.
package tj.nigoh.nigoh_family_parent

import android.content.Context
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.os.Build
import android.os.SystemClock
import io.flutter.plugin.common.MethodChannel
import java.io.File

class VoiceNotes(private val context: Context, private val channel: MethodChannel) {
    private var recorder: MediaRecorder? = null
    private var recordFile: File? = null
    private var startedAt = 0L
    private var player: MediaPlayer? = null

    fun handle(method: String, args: Map<String, Any?>, result: MethodChannel.Result) {
        when (method) {
            "start" -> result.success(start())
            "stop" -> result.success(stop())
            "cancel" -> { cancel(); result.success(true) }
            "amplitude" -> result.success(runCatching { recorder?.maxAmplitude ?: 0 }.getOrDefault(0))
            "play" -> result.success(play(args["path"] as? String ?: ""))
            "stopPlay" -> { stopPlay(); result.success(true) }
            else -> result.notImplemented()
        }
    }

    private fun start(): Boolean {
        cancel()
        stopPlay()
        val dir = File(context.cacheDir, "voice").apply { mkdirs() }
        val file = File(dir, "rec_${System.currentTimeMillis()}.m4a")
        return try {
            @Suppress("DEPRECATION")
            val r = if (Build.VERSION.SDK_INT >= 31) MediaRecorder(context) else MediaRecorder()
            r.setAudioSource(MediaRecorder.AudioSource.MIC)
            r.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            r.setAudioChannels(1)
            r.setAudioSamplingRate(22050)
            r.setAudioEncodingBitRate(32000)
            r.setMaxDuration(120_000)
            r.setOutputFile(file.absolutePath)
            r.prepare()
            r.start()
            recorder = r
            recordFile = file
            startedAt = SystemClock.elapsedRealtime()
            true
        } catch (_: Throwable) {
            recorder?.release()
            recorder = null
            file.delete()
            false
        }
    }

    /** Сабтро қатъ мекунад: {path, durationMs} ё null, агар хеле кӯтоҳ ё хато бошад. */
    private fun stop(): Map<String, Any>? {
        val r = recorder ?: return null
        val file = recordFile
        val duration = SystemClock.elapsedRealtime() - startedAt
        recorder = null
        recordFile = null
        val ok = runCatching { r.stop() }.isSuccess
        r.release()
        if (!ok || file == null || !file.exists() || duration < 700) {
            file?.delete()
            return null
        }
        return mapOf("path" to file.absolutePath, "durationMs" to duration)
    }

    private fun cancel() {
        recorder?.let { r ->
            runCatching { r.stop() }
            r.release()
        }
        recorder = null
        recordFile?.delete()
        recordFile = null
    }

    /** Файлро менавозад; дарозии он (мс)-ро бармегардонад, ё -1. Охир → onPlayDone. */
    private fun play(path: String): Int {
        stopPlay()
        if (!File(path).exists()) return -1
        return try {
            val p = MediaPlayer()
            p.setDataSource(path)
            p.setOnCompletionListener {
                stopPlay()
                channel.invokeMethod("onPlayDone", path)
            }
            p.prepare()
            p.start()
            player = p
            p.duration
        } catch (_: Throwable) {
            stopPlay()
            -1
        }
    }

    private fun stopPlay() {
        player?.let { p ->
            runCatching { p.stop() }
            p.release()
        }
        player = null
    }

    fun dispose() {
        cancel()
        stopPlay()
    }
}
