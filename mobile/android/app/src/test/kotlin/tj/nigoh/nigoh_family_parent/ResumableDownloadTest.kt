// Файл: санҷишҳои JUnit барои ResumableDownload — қатъи интернет, давом бо Range, сервере,
// ки Range-ро намефаҳмад, хатои сервер, давом пас аз кушодани нав ва файли нав дар сервер.
package tj.nigoh.nigoh_family_parent

import java.io.ByteArrayInputStream
import java.io.File
import java.io.IOException
import java.io.InputStream
import java.net.HttpURLConnection
import java.net.URL
import java.nio.file.Files
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test

class ResumableDownloadTest {
    /** Сервери сохта: файли [body], ETag, ва ихтиёран қатъи пайваст пас аз [dropAfter] байт. */
    private class FakeServer(var body: ByteArray, var etag: String = "\"v1\"") {
        var supportsRange = true
        var failCode: Int? = null
        val dropAfter = ArrayDeque<Int>()
        val ranges = mutableListOf<String?>()

        fun connection(url: URL): HttpURLConnection = object : HttpURLConnection(url) {
            private val headers = mutableMapOf<String, String>()
            private var start = 0
            private var code = 0

            override fun setRequestProperty(key: String, value: String) { headers[key] = value }
            override fun connect() {}
            override fun disconnect() {}
            override fun usingProxy() = false

            override fun getResponseCode(): Int {
                failCode?.let { return it }
                val range = headers["Range"]
                ranges += range
                val ifRange = headers["If-Range"]
                start = 0
                code = 200
                if (range != null && supportsRange && (ifRange == null || ifRange == etag)) {
                    start = range.removePrefix("bytes=").removeSuffix("-").toInt()
                    code = if (start >= body.size) 416 else 206
                }
                return code
            }

            override fun getHeaderField(name: String): String? = when (name) {
                "Content-Range" -> if (code == 206) "bytes $start-${body.size - 1}/${body.size}" else if (code == 416) "bytes */${body.size}" else null
                "ETag" -> etag
                else -> null
            }

            override fun getContentLengthLong(): Long = (body.size - start).toLong()

            override fun getInputStream(): InputStream {
                val data = body.copyOfRange(start, body.size)
                val limit = dropAfter.removeFirstOrNull()
                if (limit == null) return ByteArrayInputStream(data)
                // Пас аз [limit] байт «интернет канда мешавад».
                return object : InputStream() {
                    var pos = 0
                    override fun read(): Int {
                        if (pos >= limit) throw IOException("connection reset")
                        return if (pos < data.size) data[pos++].toInt() and 0xFF else -1
                    }
                    override fun read(b: ByteArray, off: Int, len: Int): Int {
                        if (pos >= data.size) return -1
                        if (pos >= limit) throw IOException("connection reset")
                        val n = minOf(len, limit - pos, data.size - pos)
                        System.arraycopy(data, pos, b, off, n)
                        pos += n
                        return n
                    }
                }
            }
        }
    }

    private fun bytes(n: Int, seed: Int = 7) = ByteArray(n) { ((it * 31 + seed) and 0xFF).toByte() }
    private fun dir(): File = Files.createTempDirectory("nigoh-dl").toFile()
    private fun download(target: File, server: FakeServer, attempts: Int = 8) =
        ResumableDownload(target, open = { server.connection(it) }, sleep = {}, maxAttempts = attempts)

    @Test fun downloadsInOneGo() {
        val server = FakeServer(bytes(300_000))
        val target = File(dir(), "a.apk")
        download(target, server).fetch("https://x/download/android")
        assertArrayEquals(server.body, target.readBytes())
        assertFalse(File(target.parentFile, "a.apk.meta").exists())
    }

    @Test fun resumesAfterTheConnectionDropsSeveralTimes() {
        val server = FakeServer(bytes(500_000))
        server.dropAfter.addAll(listOf(120_000, 90_000, 200_000))
        val target = File(dir(), "a.apk")
        val progress = mutableListOf<Long>()
        download(target, server).fetch("https://x/u") { done, total ->
            progress += done
            assertEquals(500_000L, total)
        }
        assertArrayEquals(server.body, target.readBytes())
        // Се бор аз ҷои қатъшуда давом дод, на аз аввал.
        assertEquals(listOf(null, "bytes=120000-", "bytes=210000-", "bytes=410000-"), server.ranges)
        assertEquals(500_000L, progress.last())
    }

    @Test fun restartsWhenTheServerIgnoresRange() {
        val server = FakeServer(bytes(200_000)).apply { supportsRange = false }
        server.dropAfter.add(50_000)
        val target = File(dir(), "a.apk")
        download(target, server).fetch("https://x/u")
        assertArrayEquals(server.body, target.readBytes())
    }

    @Test fun serverErrorIsNotRetried() {
        val server = FakeServer(bytes(1000)).apply { failCode = 500 }
        val target = File(dir(), "a.apk")
        try {
            download(target, server).fetch("https://x/u")
            fail("expected ServerError")
        } catch (e: ResumableDownload.ServerError) {
            assertEquals(500, e.code)
        }
        assertTrue(server.ranges.isEmpty())
    }

    @Test fun givesUpAfterMaxAttemptsButKeepsThePartForLater() {
        val server = FakeServer(bytes(400_000))
        server.dropAfter.addAll(listOf(100_000, 100_000))
        val target = File(dir(), "a.apk")
        try {
            download(target, server, attempts = 2).fetch("https://x/u")
            fail("expected IOException")
        } catch (_: IOException) {
        }
        assertEquals(200_000L, target.length())
        // Барнома аз нав кушода шуд — боргирӣ аз 200 000 давом мекунад.
        download(target, server).fetch("https://x/u")
        assertArrayEquals(server.body, target.readBytes())
        assertEquals("bytes=200000-", server.ranges.last())
    }

    @Test fun aNewVersionOnTheServerIsNotMixedWithTheOldPart() {
        val server = FakeServer(bytes(300_000, seed = 1), etag = "\"v1\"")
        server.dropAfter.addAll(listOf(100_000, 100_000))
        val target = File(dir(), "a.apk")
        try {
            download(target, server, attempts = 1).fetch("https://x/u")
        } catch (_: IOException) {
        }
        assertEquals(100_000L, target.length())
        // Дар сервер версияи нав гузошта шуд (андоза ва ETag дигар).
        server.body = bytes(350_000, seed = 9)
        server.etag = "\"v2\""
        server.dropAfter.clear()
        download(target, server).fetch("https://x/u")
        assertArrayEquals(server.body, target.readBytes())
    }

    @Test fun anotherUrlStartsFresh() {
        val server = FakeServer(bytes(100_000))
        val target = File(dir(), "a.apk")
        target.writeBytes(bytes(5000, seed = 3))
        download(target, server).fetch("https://x/other")
        assertArrayEquals(server.body, target.readBytes())
    }

    @Test fun helpers() {
        assertEquals(95_768_751L, ResumableDownload.contentRangeTotal("bytes 100-200/95768751"))
        assertEquals(42L, ResumableDownload.contentRangeTotal("bytes */42"))
        assertNull(ResumableDownload.contentRangeTotal("bytes 0-1/*"))
        assertNull(ResumableDownload.contentRangeTotal(null))
        assertEquals(2000L, ResumableDownload.backoffMs(1))
        assertEquals(30_000L, ResumableDownload.backoffMs(9))
    }
}
