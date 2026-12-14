// Файл: кэши ҷавобҳои DNS барои филтри сайтҳо. Бе кэш ҳар суроға (ҳатто такрорӣ) ба сервери
// дур мерафт ва бо интернети суст телефон хеле суст мешуд. Ҷавоб то мӯҳлати TTL-аш (на камтар
// аз 30 сония ва на зиёдтар аз 1 соат) нигоҳ дошта мешавад; агар интернет набошад, ҷавоби
// кӯҳнашуда низ то 1 соат дода мешавад, то сайтҳои ошно кушода шаванд.
package tj.nigoh.nigoh_family_parent

class DnsCache(
    private val maxEntries: Int = 2000,
    private val clock: () -> Long = { System.currentTimeMillis() },
) {
    private class Entry(val response: ByteArray, val expiresAt: Long, val staleUntil: Long)

    private val map = object : LinkedHashMap<String, Entry>(256, 0.75f, true) {
        override fun removeEldestEntry(eldest: MutableMap.MutableEntry<String, Entry>?): Boolean = size > maxEntries
    }

    /** Ҷавоби тоза аз кэш бо ID-и дархости ҷорӣ, ё `null`. */
    fun get(query: ByteArray): ByteArray? = lookup(query, allowStale = false)

    /** Ҷавоби кӯҳнашуда (вақте ки серверҳо ҷавоб намедиҳанд). */
    fun getStale(query: ByteArray): ByteArray? = lookup(query, allowStale = true)

    fun put(query: ByteArray, response: ByteArray) {
        val key = key(query) ?: return
        if (response.size < HEADER || key != key(response)) return
        val rcode = response[3].toInt() and 0x0F
        // Танҳо ҷавобҳои муваффақ (0) ва «нест» (3) нигоҳ дошта мешаванд; хатоҳои сервер не.
        if (rcode != 0 && rcode != 3) return
        val ttl = if (rcode == 3) NEGATIVE_TTL else (minTtl(response) ?: DEFAULT_TTL).coerceIn(MIN_TTL, MAX_TTL)
        val now = clock()
        synchronized(map) { map[key] = Entry(response.copyOf(), now + ttl * 1000L, now + ttl * 1000L + STALE_MS) }
    }

    fun size(): Int = synchronized(map) { map.size }

    fun clear() = synchronized(map) { map.clear() }

    private fun lookup(query: ByteArray, allowStale: Boolean): ByteArray? {
        val key = key(query) ?: return null
        val entry = synchronized(map) { map[key] } ?: return null
        val now = clock()
        if (now > (if (allowStale) entry.staleUntil else entry.expiresAt)) return null
        val out = entry.response.copyOf()
        out[0] = query[0]
        out[1] = query[1]
        return out
    }

    companion object {
        private const val HEADER = 12
        const val MIN_TTL = 30L
        const val MAX_TTL = 3600L
        const val DEFAULT_TTL = 300L
        const val NEGATIVE_TTL = 60L
        const val STALE_MS = 3_600_000L

        /** Калид: савол (ном бо ҳарфҳои хурд + навъ + класс), бе ID ва флагҳо. */
        fun key(dns: ByteArray): String? {
            if (dns.size < HEADER + 5) return null
            if (u16(dns, 4) != 1) return null
            var i = HEADER
            val sb = StringBuilder()
            while (i < dns.size) {
                val len = dns[i].toInt() and 0xFF
                if (len == 0) break
                if (len and 0xC0 != 0 || i + 1 + len > dns.size) return null
                for (j in 1..len) sb.append(Character.toLowerCase((dns[i + j].toInt() and 0xFF).toChar()))
                sb.append('.')
                i += 1 + len
            }
            if (i + 5 > dns.size) return null
            return "$sb|${u16(dns, i + 1)}|${u16(dns, i + 3)}"
        }

        /** Хурдтарин TTL-и бахши ҷавобҳо (answer); агар ҷавоб набошад, `null`. */
        fun minTtl(dns: ByteArray): Long? {
            try {
                val qd = u16(dns, 4)
                val an = u16(dns, 6)
                if (an == 0) return null
                var i = HEADER
                repeat(qd) { i = skipName(dns, i) + 4 }
                var best: Long? = null
                repeat(an) {
                    i = skipName(dns, i)
                    val ttl = ((dns[i + 4].toLong() and 0xFF) shl 24) or ((dns[i + 5].toLong() and 0xFF) shl 16) or
                        ((dns[i + 6].toLong() and 0xFF) shl 8) or (dns[i + 7].toLong() and 0xFF)
                    val rdLen = u16(dns, i + 8)
                    best = if (best == null) ttl else minOf(best!!, ttl)
                    i += 10 + rdLen
                }
                return best
            } catch (_: IndexOutOfBoundsException) {
                return null
            }
        }

        private fun skipName(dns: ByteArray, start: Int): Int {
            var i = start
            while (true) {
                val len = dns[i].toInt() and 0xFF
                if (len == 0) return i + 1
                if (len and 0xC0 == 0xC0) return i + 2
                i += 1 + len
            }
        }

        private fun u16(b: ByteArray, i: Int): Int = ((b[i].toInt() and 0xFF) shl 8) or (b[i + 1].toInt() and 0xFF)
    }
}
