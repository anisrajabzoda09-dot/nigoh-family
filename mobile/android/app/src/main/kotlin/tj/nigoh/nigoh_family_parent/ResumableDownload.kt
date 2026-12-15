// Файл: боргирии давомдор барои навсозии барнома. Дар интернети суст ва ноустувор файли
// калон (≈95 МБ) аксар вақт дар нимароҳ қатъ мешуд ва телефон «пакет недействителен» мегуфт.
// Ҳоло қисми боргиришуда нигоҳ дошта мешавад, боргирӣ бо `Range` аз ҳамон ҷо давом мекунад
// (ҳатто пас аз бастан ва кушодани барнома), то 8 бор худкор такрор мешавад ва андозаи
// ниҳоӣ бо андозаи сервер дақиқ муқоиса мешавад.
package tj.nigoh.nigoh_family_parent

import java.io.File
import java.io.IOException
import java.io.RandomAccessFile
import java.net.HttpURLConnection
import java.net.URL

class ResumableDownload(
    private val target: File,
    private val open: (URL) -> HttpURLConnection = { it.openConnection() as HttpURLConnection },
    private val sleep: (Long) -> Unit = { Thread.sleep(it) },
    private val maxAttempts: Int = 8,
) {
    /** Хатои сервер (на шабака) — такрор кардан бефоида аст. */
    class ServerError(val code: Int) : IOException("HTTP $code")

    /** Андозаи ниҳоӣ бо андозаи сервер мувофиқ нест. */
    class SizeMismatch(val got: Long, val expected: Long) : IOException("size $got != $expected")

    private val meta = File(target.parentFile, target.name + ".meta")

    /**
     * Файлро боргирӣ мекунад; [onProgress] (байтҳо, ҳамагӣ ё null). Агар ҳамон файл
     * (бо ҳамон URL ва андоза) қаблан нопурра монда бошад, аз ҳамон ҷо давом медиҳад.
     */
    fun fetch(url: String, onProgress: (Long, Long?) -> Unit = { _, _ -> }): File {
        var total: Long? = null
        var lastError: IOException? = null
        // Агар файли нопурра аз URL-и дигар бошад, аз нав сар мекунем.
        if (readMeta()?.url != url) reset()
        for (attempt in 1..maxAttempts) {
            try {
                total = attemptOnce(url, readMeta()?.total ?: total, readMeta()?.etag, onProgress)
                val have = target.length()
                if (total != null && have != total) throw SizeMismatch(have, total)
                meta.delete()
                return target
            } catch (e: ServerError) {
                throw e
            } catch (e: SizeMismatch) {
                // Аз ҳаҷми сервер зиёд — файл вайрон аст, аз нав.
                if (e.got > e.expected) reset()
                lastError = e
            } catch (e: IOException) {
                lastError = e
            }
            if (attempt < maxAttempts) sleep(backoffMs(attempt))
        }
        throw lastError ?: IOException("download failed")
    }

    /** Як кӯшиш: аз байти `have` давом медиҳад; ҳаҷми умумии файлро бармегардонад. */
    private fun attemptOnce(url: String, knownTotal: Long?, etag: String?, onProgress: (Long, Long?) -> Unit): Long? {
        var have = if (target.exists()) target.length() else 0L
        if (knownTotal != null && have >= knownTotal) return knownTotal
        var connection = open(URL(url))
        var redirects = 0
        var code: Int
        while (true) {
            connection.connectTimeout = 15_000
            connection.readTimeout = 30_000
            connection.instanceFollowRedirects = true
            if (have > 0) {
                connection.setRequestProperty("Range", "bytes=$have-")
                // Агар файл дар сервер иваз шуда бошад (версияи нав), сервер файли пурраро медиҳад.
                if (etag != null) connection.setRequestProperty("If-Range", etag)
            }
            code = connection.responseCode
            if (code in 300..399 && redirects < 5) {
                val next = connection.getHeaderField("Location") ?: break
                connection.disconnect()
                connection = open(URL(URL(url), next))
                redirects++
                continue
            }
            break
        }
        try {
            val total: Long? = when (code) {
                206 -> {
                    val t = contentRangeTotal(connection.getHeaderField("Content-Range")) ?: knownTotal
                    // Файли сервер дигар шуд — қисми кӯҳнаро бо нав омехта намекунем.
                    if (knownTotal != null && t != null && t != knownTotal) {
                        reset()
                        throw IOException("file changed on server")
                    }
                    t
                }
                200 -> {
                    // Сервер Range-ро қабул накард — аз аввал.
                    have = 0
                    target.delete()
                    connection.contentLengthLong.takeIf { it > 0 }
                }
                416 -> {
                    // Қисми мавҷуда аз файли сервер зиёд ё баробар аст.
                    val t = contentRangeTotal(connection.getHeaderField("Content-Range"))
                    if (t != null && have == t) return t
                    reset()
                    throw IOException("range not satisfiable")
                }
                else -> throw ServerError(code)
            }
            if (total != null) writeMeta(url, total, connection.getHeaderField("ETag"))
            RandomAccessFile(target, "rw").use { file ->
                file.seek(have)
                connection.inputStream.use { input ->
                    val buffer = ByteArray(64 * 1024)
                    var done = have
                    onProgress(done, total)
                    while (true) {
                        val read = input.read(buffer)
                        if (read < 0) break
                        file.write(buffer, 0, read)
                        done += read
                        onProgress(done, total)
                    }
                }
            }
            return total
        } finally {
            connection.disconnect()
        }
    }

    private fun reset() {
        target.delete()
        meta.delete()
    }

    private data class Meta(val url: String, val total: Long, val etag: String?)

    private fun readMeta(): Meta? = runCatching {
        val lines = meta.readLines()
        Meta(lines[0], lines[1].toLong(), lines.getOrNull(2)?.takeIf { it.isNotBlank() })
    }.getOrNull()

    private fun writeMeta(url: String, total: Long, etag: String?) {
        // ETag-и нав танҳо ҳангоми оғози файл; дар давом ҳамонро нигоҳ медорем.
        val keep = readMeta()?.takeIf { it.url == url && it.total == total }?.etag
        runCatching { meta.writeText("$url\n$total\n${keep ?: etag.orEmpty()}\n") }
    }

    companion object {
        /** `bytes 100-199/12345` → 12345; `*` ё хато → null. */
        fun contentRangeTotal(header: String?): Long? =
            header?.substringAfterLast('/', "")?.trim()?.toLongOrNull()

        /** 2, 4, 8 … то 30 сония байни кӯшишҳо. */
        fun backoffMs(attempt: Int): Long = minOf(30_000L, 1000L shl attempt.coerceIn(1, 5))
    }
}
