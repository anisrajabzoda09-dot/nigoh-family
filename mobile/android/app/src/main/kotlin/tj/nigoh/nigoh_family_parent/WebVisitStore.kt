// Файл: сайтҳоеро, ки фарзанд дар браузер мекушояд, то фиристодан ба сервер нигоҳ медорад.

package tj.nigoh.nigoh_family_parent

import android.content.Context
import android.view.accessibility.AccessibilityNodeInfo
import org.json.JSONObject

/**
 * Танҳо домен (бе роҳ ва бе матни ҷустуҷӯ) аз сатри суроғаи браузер гирифта мешавад.
 * Сабтҳо дар SharedPreferences ҷамъ шуда, ҳангоми sync ба сервер мераванд.
 */
object WebVisitStore {
    private const val PREFS = "nigoh_web_visits"
    private const val KEY = "pending"
    private const val MAX_ENTRIES = 400
    private const val REPEAT_WINDOW_MS = 5 * 60_000L

    /** Браузерҳо ва view-id-и сатри суроғаи онҳо. */
    val URL_BAR_IDS: Map<String, List<String>> = mapOf(
        "com.android.chrome" to listOf("com.android.chrome:id/url_bar"),
        "com.chrome.beta" to listOf("com.chrome.beta:id/url_bar"),
        "com.brave.browser" to listOf("com.brave.browser:id/url_bar"),
        "com.kiwibrowser.browser" to listOf("com.kiwibrowser.browser:id/url_bar"),
        "com.vivaldi.browser" to listOf("com.vivaldi.browser:id/url_bar"),
        "com.microsoft.emmx" to listOf("com.microsoft.emmx:id/url_bar"),
        "com.sec.android.app.sbrowser" to listOf(
            "com.sec.android.app.sbrowser:id/location_bar_edit_text",
            "com.sec.android.app.sbrowser:id/custom_tab_toolbar_url_bar_text",
        ),
        "org.mozilla.firefox" to listOf(
            "org.mozilla.firefox:id/mozac_browser_toolbar_url_view",
            "org.mozilla.firefox:id/url_bar_title",
        ),
        "com.opera.browser" to listOf("com.opera.browser:id/url_field"),
        "com.opera.mini.native" to listOf("com.opera.mini.native:id/url_field"),
        "com.yandex.browser" to listOf(
            "com.yandex.browser:id/bro_omnibar_address_title_text",
            "com.yandex.browser:id/bro_omnibar_address_title_view",
        ),
        "com.mi.globalbrowser" to listOf("com.mi.globalbrowser:id/url"),
        "com.duckduckgo.mobile.android" to listOf("com.duckduckgo.mobile.android:id/omnibarTextInput"),
    )

    private val lastSeen = mutableMapOf<String, Pair<String, Long>>()
    private val domainRe = Regex("^(?=.{3,253}$)(?!-)[a-z0-9-]{1,63}(?<!-)(\\.(?!-)[a-z0-9-]{1,63}(?<!-))+$")

    /** Матни сатри суроғаро ба домен табдил медиҳад; ҷустуҷӯи навишташударо рад мекунад. */
    fun domainOf(raw: String?): String? {
        var text = raw?.trim()?.lowercase() ?: return null
        if (text.isEmpty() || text.contains(' ')) return null
        text = text.substringAfter("://")
        text = text.substringBefore('/').substringBefore('?').substringBefore('#').substringBefore(':')
        if (text.startsWith("www.")) text = text.removePrefix("www.")
        if (text.startsWith("m.") && text.count { it == '.' } >= 2) text = text.removePrefix("m.")
        return text.takeIf { domainRe.matches(it) }
    }

    /** Сатри суроғаи браузери фаъолро хонда, доменро сабт мекунад. */
    fun captureFrom(context: Context, browser: String, root: AccessibilityNodeInfo?) {
        val ids = URL_BAR_IDS[browser] ?: return
        root ?: return
        for (id in ids) {
            val nodes = runCatching { root.findAccessibilityNodeInfosByViewId(id) }.getOrNull() ?: continue
            val node = nodes.firstOrNull() ?: continue
            // Ҳангоми навиштан суроға ҳанӯз кушода нашудааст.
            if (node.isFocused) return
            val domain = domainOf(node.text?.toString()) ?: return
            record(context, browser, domain)
            return
        }
    }

    /** Як кушодани доменро сабт мекунад; такрори ҳамон домен то 5 дақиқа ҳисоб намешавад. */
    @Synchronized
    fun record(context: Context, browser: String, domain: String, now: Long = System.currentTimeMillis()) {
        val previous = lastSeen[browser]
        if (previous != null && previous.first == domain && now - previous.second < REPEAT_WINDOW_MS) return
        lastSeen[browser] = domain to now
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val items = runCatching { JSONObject(prefs.getString(KEY, null) ?: "{}") }.getOrElse { JSONObject() }
        val key = "$browser|$domain"
        val entry = items.optJSONObject(key) ?: JSONObject().put("visits", 0)
        entry.put("visits", entry.optInt("visits") + 1).put("last", now)
        items.put(key, entry)
        if (items.length() > MAX_ENTRIES) {
            // Сабти аз ҳама кӯҳнаро хориҷ мекунем, то хотира пур нашавад.
            val oldest = items.keys().asSequence().minByOrNull { items.optJSONObject(it)?.optLong("last") ?: 0L }
            if (oldest != null) items.remove(oldest)
        }
        prefs.edit().putString(KEY, items.toString()).apply()
    }

    /** Ҳамаи сабтҳои интизорро гирифта, захираро тоза мекунад. */
    @Synchronized
    fun take(context: Context): List<Map<String, Any>> {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val items = runCatching { JSONObject(prefs.getString(KEY, null) ?: "{}") }.getOrElse { JSONObject() }
        prefs.edit().remove(KEY).apply()
        return items.keys().asSequence().mapNotNull { key ->
            val entry = items.optJSONObject(key) ?: return@mapNotNull null
            val browser = key.substringBefore('|')
            val domain = key.substringAfter('|')
            mapOf(
                "packageName" to browser,
                "domain" to domain,
                "visits" to entry.optInt("visits", 1),
                "lastVisitAt" to entry.optLong("last"),
            )
        }.toList()
    }

    /** Агар фиристодан нашуд, сабтҳоро бармегардонад (бо сабтҳои нав якҷоя мекунад). */
    @Synchronized
    fun restore(context: Context, raw: List<*>) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val items = runCatching { JSONObject(prefs.getString(KEY, null) ?: "{}") }.getOrElse { JSONObject() }
        raw.forEach { value ->
            val map = value as? Map<*, *> ?: return@forEach
            val browser = map["packageName"]?.toString() ?: return@forEach
            val domain = map["domain"]?.toString() ?: return@forEach
            val visits = (map["visits"] as? Number)?.toInt() ?: 1
            val last = (map["lastVisitAt"] as? Number)?.toLong() ?: System.currentTimeMillis()
            val key = "$browser|$domain"
            val entry = items.optJSONObject(key) ?: JSONObject().put("visits", 0).put("last", 0L)
            entry.put("visits", entry.optInt("visits") + visits)
            entry.put("last", maxOf(entry.optLong("last"), last))
            items.put(key, entry)
        }
        prefs.edit().putString(KEY, items.toString()).apply()
    }
}
