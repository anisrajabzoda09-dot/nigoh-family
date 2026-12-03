package tj.nigoh.nigoh_family_parent

import android.app.usage.NetworkStats
import android.app.usage.NetworkStatsManager
import android.content.Context
import android.net.ConnectivityManager
import android.os.SystemClock
import java.util.Calendar

/**
 * Экотрафик: чанд байт интернет (мобилӣ ва Wi-Fi) ҳар барнома имрӯз истифода кард.
 *
 * Аз NetworkStatsManager-и Android хонда мешавад (иҷозати «Вақти истифода» кофист). Натиҷа 30 сония
 * нигоҳ дошта мешавад, то хидмати маҳкамкунӣ ҳар сония системаро барнагардонад.
 */
object DataUsage {
    data class Bytes(val mobile: Long, val wifi: Long) {
        val total: Long get() = mobile + wifi
    }

    private const val CACHE_MS = 30_000L
    private var cachedAt = 0L
    private var cachedDay = -1
    private var cache: Map<String, Bytes> = emptyMap()

    /** Оғози рӯзи ҷорӣ (00:00, вақти маҳаллӣ) бо millis. */
    private fun startOfDay(): Long = Calendar.getInstance().apply {
        set(Calendar.HOUR_OF_DAY, 0)
        set(Calendar.MINUTE, 0)
        set(Calendar.SECOND, 0)
        set(Calendar.MILLISECOND, 0)
    }.timeInMillis

    /** Трафики имрӯзаи ҳамаи барномаҳо: package → (мобилӣ, Wi-Fi). */
    @Synchronized
    fun today(context: Context, fresh: Boolean = false): Map<String, Bytes> {
        val now = SystemClock.elapsedRealtime()
        val day = Calendar.getInstance().get(Calendar.DAY_OF_YEAR)
        if (!fresh && day == cachedDay && now - cachedAt < CACHE_MS) return cache
        val result = runCatching { query(context) }.getOrElse { cache }
        cache = result
        cachedAt = now
        cachedDay = day
        return result
    }

    /** Байтҳои имрӯзаи як барнома (мобилӣ + Wi-Fi). */
    fun todayBytes(context: Context, packageName: String): Long =
        today(context)[packageName]?.total ?: 0L

    private fun query(context: Context): Map<String, Bytes> {
        val manager = context.getSystemService(Context.NETWORK_STATS_SERVICE) as NetworkStatsManager
        val start = startOfDay()
        val end = System.currentTimeMillis() + 60_000L
        val mobileByUid = sumByUid(manager, ConnectivityManager.TYPE_MOBILE, start, end)
        val wifiByUid = sumByUid(manager, ConnectivityManager.TYPE_WIFI, start, end)
        val pm = context.packageManager
        val out = HashMap<String, Bytes>()
        for (uid in mobileByUid.keys + wifiByUid.keys) {
            if (uid < 10_000) continue // барномаҳои системавии асосӣ
            val packages = runCatching { pm.getPackagesForUid(uid) }.getOrNull() ?: continue
            if (packages.isEmpty()) continue
            // Якчанд барнома бо як UID: трафик ба аввалин (асосӣ) навишта мешавад.
            val name = packages.sorted().first()
            val previous = out[name] ?: Bytes(0, 0)
            out[name] = Bytes(
                previous.mobile + (mobileByUid[uid] ?: 0L),
                previous.wifi + (wifiByUid[uid] ?: 0L),
            )
        }
        return out
    }

    @Suppress("DEPRECATION")
    private fun sumByUid(manager: NetworkStatsManager, type: Int, start: Long, end: Long): Map<Int, Long> {
        val totals = HashMap<Int, Long>()
        val stats = runCatching { manager.querySummary(type, null, start, end) }.getOrNull() ?: return totals
        try {
            val bucket = NetworkStats.Bucket()
            while (stats.hasNextBucket()) {
                stats.getNextBucket(bucket)
                val bytes = bucket.rxBytes + bucket.txBytes
                if (bytes > 0) totals[bucket.uid] = (totals[bucket.uid] ?: 0L) + bytes
            }
        } finally {
            stats.close()
        }
        return totals
    }

    /** Барои Flutter: рӯйхати {packageName, mobileBytes, wifiBytes}. */
    fun todayForFlutter(context: Context): List<Map<String, Any>> =
        today(context, fresh = true).entries
            .filter { it.value.total > 0 && it.key != context.packageName }
            .sortedByDescending { it.value.total }
            .take(300)
            .map {
                mapOf(
                    "packageName" to it.key,
                    "mobileBytes" to it.value.mobile,
                    "wifiBytes" to it.value.wifi,
                )
            }
}
