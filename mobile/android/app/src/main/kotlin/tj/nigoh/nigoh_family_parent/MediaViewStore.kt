// Файл: видеоҳо ва рилсҳое, ки фарзанд дар YouTube тамошо мекунад, то фиристодан ба сервер.

package tj.nigoh.nigoh_family_parent

import android.content.Context
import android.view.accessibility.AccessibilityNodeInfo
import org.json.JSONArray
import org.json.JSONObject

/**
 * Номи видеоро аз экрани YouTube (Accessibility) мехонад. Танҳо сарлавҳа сабт мешавад;
 * такрори ҳамон сарлавҳа то 10 дақиқа ҳисоб намешавад.
 */
object MediaViewStore {
    private const val PREFS = "nigoh_media_views"
    private const val KEY = "pending"
    private const val MAX_ENTRIES = 300
    private const val REPEAT_WINDOW_MS = 10 * 60_000L

    const val YOUTUBE = "com.google.android.youtube"
    val PACKAGES = setOf(YOUTUBE)

    /** view-id-ҳои маълуми сарлавҳаи Shorts ва видеои оддӣ (версияҳои гуногуни YouTube). */
    private val SHORT_IDS = listOf(
        "$YOUTUBE:id/reel_main_title",
        "$YOUTUBE:id/reel_multi_format_title",
        "$YOUTUBE:id/shorts_video_title",
    )
    private val VIDEO_IDS = listOf(
        "$YOUTUBE:id/title",
        "$YOUTUBE:id/video_title",
        "$YOUTUBE:id/watch_title",
    )

    private var lastTitle: String? = null
    private var lastAt = 0L

    /** Сарлавҳаро тоза мекунад; матнҳои хизматӣ ва хеле кӯтоҳ/дарозро рад мекунад. */
    fun cleanTitle(raw: CharSequence?): String? {
        val text = raw?.toString()?.replace(Regex("\\s+"), " ")?.trim() ?: return null
        if (text.length !in 4..200) return null
        if (text.all { it.isDigit() || it == ':' || it == ' ' }) return null
        return text
    }

    /** Аз дарахти экрани YouTube сарлавҳаи видео ё рилсро меёбад ва сабт мекунад. */
    fun captureFrom(context: Context, pkg: String, root: AccessibilityNodeInfo?) {
        if (pkg != YOUTUBE || root == null) return
        for ((ids, kind) in listOf(SHORT_IDS to "short", VIDEO_IDS to "video")) {
            for (id in ids) {
                val node = runCatching { root.findAccessibilityNodeInfosByViewId(id) }
                    .getOrNull()?.firstOrNull() ?: continue
                val title = cleanTitle(node.text ?: node.contentDescription) ?: continue
                record(context, pkg, title, kind)
                return
            }
        }
    }

    @Synchronized
    fun record(context: Context, pkg: String, title: String, kind: String, now: Long = System.currentTimeMillis()) {
        if (title == lastTitle && now - lastAt < REPEAT_WINDOW_MS) return
        lastTitle = title
        lastAt = now
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val items = runCatching { JSONArray(prefs.getString(KEY, null) ?: "[]") }.getOrElse { JSONArray() }
        items.put(JSONObject().put("packageName", pkg).put("title", title).put("kind", kind).put("viewedAt", now))
        while (items.length() > MAX_ENTRIES) items.remove(0)
        prefs.edit().putString(KEY, items.toString()).apply()
    }

    /** Ҳамаи сабтҳоро гирифта, захираро тоза мекунад. */
    @Synchronized
    fun take(context: Context): List<Map<String, Any>> {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val items = runCatching { JSONArray(prefs.getString(KEY, null) ?: "[]") }.getOrElse { JSONArray() }
        prefs.edit().remove(KEY).apply()
        return (0 until items.length()).mapNotNull { i ->
            val item = items.optJSONObject(i) ?: return@mapNotNull null
            mapOf(
                "packageName" to item.optString("packageName"),
                "title" to item.optString("title"),
                "kind" to item.optString("kind", "video"),
                "viewedAt" to item.optLong("viewedAt"),
            )
        }
    }

    /** Агар фиристодан нашуд, сабтҳоро бармегардонад. */
    @Synchronized
    fun restore(context: Context, raw: List<*>) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val items = runCatching { JSONArray(prefs.getString(KEY, null) ?: "[]") }.getOrElse { JSONArray() }
        raw.forEach { value ->
            val map = value as? Map<*, *> ?: return@forEach
            val title = map["title"]?.toString() ?: return@forEach
            items.put(JSONObject()
                .put("packageName", map["packageName"]?.toString() ?: YOUTUBE)
                .put("title", title)
                .put("kind", map["kind"]?.toString() ?: "video")
                .put("viewedAt", (map["viewedAt"] as? Number)?.toLong() ?: System.currentTimeMillis()))
        }
        while (items.length() > MAX_ENTRIES) items.remove(0)
        prefs.edit().putString(KEY, items.toString()).apply()
    }
}
