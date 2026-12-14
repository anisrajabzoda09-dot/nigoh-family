// Файл: санҷишҳои JUnit барои DnsCache — TTL, ID-и дархост, ҷавоби кӯҳна ва маҳдудияти андоза.
package tj.nigoh.nigoh_family_parent

import java.io.ByteArrayOutputStream
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

class DnsCacheTest {
    private fun question(out: ByteArrayOutputStream, name: String, type: Int) {
        name.split('.').forEach { out.write(it.length); out.write(it.toByteArray()) }
        out.write(0); out.write(0); out.write(type); out.write(0); out.write(1)
    }

    private fun query(name: String, id: Int, type: Int = 1): ByteArray {
        val out = ByteArrayOutputStream()
        out.write(id ushr 8); out.write(id and 0xFF); out.write(1); out.write(0)
        out.write(0); out.write(1); repeat(6) { out.write(0) }
        question(out, name, type)
        return out.toByteArray()
    }

    /** Ҷавоби A бо як сабт ва TTL-и додашуда (rcode 0) ё «нест» (rcode 3). */
    private fun response(name: String, id: Int, ttl: Long, rcode: Int = 0): ByteArray {
        val out = ByteArrayOutputStream()
        out.write(id ushr 8); out.write(id and 0xFF); out.write(0x81); out.write(0x80 or rcode)
        out.write(0); out.write(1); out.write(0); out.write(if (rcode == 0) 1 else 0); repeat(4) { out.write(0) }
        question(out, name, 1)
        if (rcode == 0) {
            out.write(0xC0); out.write(12); out.write(0); out.write(1); out.write(0); out.write(1)
            out.write((ttl ushr 24).toInt() and 0xFF); out.write((ttl ushr 16).toInt() and 0xFF)
            out.write((ttl ushr 8).toInt() and 0xFF); out.write(ttl.toInt() and 0xFF)
            out.write(0); out.write(4); out.write(byteArrayOf(1, 2, 3, 4))
        }
        return out.toByteArray()
    }

    @Test fun hitUsesTheNewQueryIdAndIgnoresCase() {
        var now = 1_000_000L
        val cache = DnsCache(clock = { now })
        cache.put(query("YouTube.com", 0x1111), response("YouTube.com", 0x1111, 600))
        val hit = cache.get(query("youtube.com", 0x2222))
        assertNotNull(hit)
        assertEquals(0x22, hit!![0].toInt() and 0xFF)
        assertEquals(0x22, hit[1].toInt() and 0xFF)
        // Дигар навъи сабт (AAAA) — калиди дигар.
        assertNull(cache.get(query("youtube.com", 0x3333, type = 28)))
    }

    @Test fun respectsTtlWithBoundsAndServesStaleWhenOffline() {
        var now = 0L
        val cache = DnsCache(clock = { now })
        val q = query("a.tj", 1)
        cache.put(q, response("a.tj", 1, 5)) // TTL 5 с → ҳадди ақал 30 с
        now = 29_000; assertNotNull(cache.get(q))
        now = 31_000; assertNull(cache.get(q))
        assertNotNull(cache.getStale(q)) // интернет нест — ҷавоби кӯҳна
        now = 31_000 + DnsCache.STALE_MS; assertNull(cache.getStale(q))

        cache.put(q, response("a.tj", 1, 999_999)) // ҳадди аксар 1 соат
        now += 3_599_000; assertNotNull(cache.get(q))
        now += 2_000; assertNull(cache.get(q))
    }

    @Test fun negativeAnswersShortAndServerErrorsNotCached() {
        var now = 0L
        val cache = DnsCache(clock = { now })
        val q = query("nope.tj", 7)
        cache.put(q, response("nope.tj", 7, 0, rcode = 3))
        now = 59_000; assertNotNull(cache.get(q))
        now = 61_000; assertNull(cache.get(q))
        val q2 = query("broken.tj", 8)
        cache.put(q2, response("broken.tj", 8, 0, rcode = 2)) // SERVFAIL
        assertNull(cache.getStale(q2))
    }

    @Test fun mismatchedAnswerIsIgnoredAndSizeIsBounded() {
        val cache = DnsCache(maxEntries = 3)
        cache.put(query("a.tj", 1), response("b.tj", 1, 300))
        assertEquals(0, cache.size())
        for (i in 0 until 10) cache.put(query("s$i.tj", i), response("s$i.tj", i, 300))
        assertEquals(3, cache.size())
        assertNotNull(cache.get(query("s9.tj", 99)))
        assertNull(cache.get(query("s0.tj", 99)))
        cache.clear(); assertEquals(0, cache.size())
    }

    @Test fun minTtlReadsTheAnswerSection() {
        assertEquals(600L, DnsCache.minTtl(response("x.tj", 1, 600)))
        assertNull(DnsCache.minTtl(response("x.tj", 1, 0, rcode = 3)))
        val bytes = response("x.tj", 5, 600)
        assertArrayEquals(bytes, bytes.copyOf())
    }
}
