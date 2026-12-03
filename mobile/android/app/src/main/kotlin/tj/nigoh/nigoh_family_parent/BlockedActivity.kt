// Файл: экрани пурраи NIGOH барои барномае, ки волидайн маҳкам кардаанд.
// Барнома ба фарзанд кушода намешавад: дар ҷояш ҳамин экран бо сабаби аниқ меояд.

package tj.nigoh.nigoh_family_parent

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/**
 * Ба ҷои барномаи маҳкам кушода мешавад: сабаб (дарс, хоб, лимит, ҷадвал, ҷой ё
 * манъи волидайн), номи барнома ва тугмаи бозгашт ба Home-ро нишон медиҳад.
 * Садои бозӣ бо гирифтани audio focus қатъ мешавад.
 */
class BlockedActivity : Activity() {
    private var focusRequest: AudioFocusRequest? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED)
        render(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        render(intent)
    }

    override fun onResume() {
        super.onResume()
        visiblePackage = intent.getStringExtra(EXTRA_PACKAGE)
        silenceOtherApps()
    }

    override fun onPause() {
        visiblePackage = null
        super.onPause()
    }

    override fun onDestroy() {
        releaseFocus()
        super.onDestroy()
    }

    /** Back набояд фарзандро ба барномаи маҳкам баргардонад. */
    @Deprecated("Activity API")
    override fun onBackPressed() {
        goHome()
    }

    /** Корбарро ба экрани асосии телефон мебарад ва ин экранро мепӯшад. */
    private fun goHome() {
        startActivity(Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        })
        finish()
    }

    /** Audio focus-и доимӣ мегирад, то бозӣ ё видеои пасзамина садояшро қатъ кунад. */
    @Suppress("DEPRECATION")
    private fun silenceOtherApps() {
        val audio = getSystemService(AUDIO_SERVICE) as AudioManager
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    .setOnAudioFocusChangeListener { }
                    .build()
                focusRequest = request
                audio.requestAudioFocus(request)
            } else {
                audio.requestAudioFocus(null, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN)
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun releaseFocus() {
        val audio = getSystemService(AUDIO_SERVICE) as AudioManager
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                focusRequest?.let(audio::abandonAudioFocusRequest)
            } else {
                audio.abandonAudioFocus(null)
            }
        }
        focusRequest = null
    }

    /** Экранро барои маълумоти intent месозад. */
    private fun render(intent: Intent) {
        val blockedPackage = intent.getStringExtra(EXTRA_PACKAGE).orEmpty()
        val kind = intent.getStringExtra(EXTRA_KIND) ?: KIND_BLOCKED
        val usedMinutes = intent.getIntExtra(EXTRA_USED, -1)
        val limitMinutes = intent.getIntExtra(EXTRA_LIMIT, 0)
        val until = intent.getStringExtra(EXTRA_UNTIL)
        val label = runCatching {
            packageManager.getApplicationLabel(packageManager.getApplicationInfo(blockedPackage, 0)).toString()
        }.getOrDefault(blockedPackage.ifBlank { "NIGOH" })
        val appIcon = runCatching { packageManager.getApplicationIcon(blockedPackage) }.getOrNull()

        val dark = (resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
            Configuration.UI_MODE_NIGHT_YES
        val palette = if (dark) Palette.DARK else Palette.LIGHT
        val accent = accentFor(kind, dark)
        window.statusBarColor = palette.background
        window.navigationBarColor = palette.background

        val density = resources.displayMetrics.density
        fun dp(value: Int) = (value * density).toInt()
        fun rounded(color: Int, radius: Int, stroke: Int? = null) = GradientDrawable().apply {
            setColor(color)
            cornerRadius = dp(radius).toFloat()
            if (stroke != null) setStroke(dp(1), stroke)
        }
        fun text(value: String, size: Float, color: Int, bold: Boolean = false) = TextView(this).apply {
            text = value
            textSize = size
            setTextColor(color)
            gravity = Gravity.CENTER
            setLineSpacing(0f, 1.15f)
            if (bold) typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
        }
        fun space(parent: LinearLayout, height: Int) =
            parent.addView(View(this), LinearLayout.LayoutParams(1, dp(height)))

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(40), dp(24), dp(28))
        }

        // Бренд: NIGOH Family.
        root.addView(text("NIGOH FAMILY", 12f, palette.muted, true).apply { letterSpacing = .22f })
        space(root, 28)

        // Нишонаи калон: доираи рангаи сабаб бо эмодзи.
        val badge = FrameLayout(this).apply {
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                colors = intArrayOf(withAlpha(accent, 70), withAlpha(accent, 18))
                gradientType = GradientDrawable.RADIAL_GRADIENT
                gradientRadius = dp(70).toFloat()
            }
        }
        badge.addView(text(emojiFor(kind), 54f, accent), FrameLayout.LayoutParams(-1, -1, Gravity.CENTER))
        root.addView(badge, LinearLayout.LayoutParams(dp(132), dp(132)))
        space(root, 24)

        root.addView(text(UiStrings.blockTitle(this, kind), 25f, palette.text, true))
        space(root, 10)
        root.addView(text(UiStrings.blockBody(this, kind, label), 15f, palette.muted))
        space(root, 26)

        // Корти барнома: нишона, ном ва ҳолати «маҳкам».
        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(14), dp(16), dp(14))
            background = rounded(palette.surface, 22, palette.outline)
        }
        val row = LinearLayout(this).apply { gravity = Gravity.CENTER_VERTICAL }
        if (appIcon != null) {
            row.addView(ImageView(this).apply { setImageDrawable(appIcon) }, LinearLayout.LayoutParams(dp(46), dp(46)))
        }
        val names = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(12), 0, dp(8), 0)
        }
        names.addView(text(label, 17f, palette.text, true).apply { gravity = Gravity.START })
        names.addView(text(UiStrings.guardedBy(this), 12f, palette.muted).apply { gravity = Gravity.START })
        row.addView(names, LinearLayout.LayoutParams(0, -2, 1f))
        row.addView(text("🔒 " + UiStrings.blockedBadge(this), 11f, accent, true).apply {
            setPadding(dp(10), dp(6), dp(10), dp(6))
            background = rounded(withAlpha(accent, 34), 99)
        })
        card.addView(row)
        val facts = buildList {
            if (kind == KIND_LIMIT && usedMinutes >= 0 && limitMinutes > 0) {
                add(UiStrings.usedOfLimit(this@BlockedActivity, usedMinutes, limitMinutes))
            }
            if (kind == KIND_DATA && usedMinutes >= 0 && limitMinutes > 0) {
                add(UiStrings.usedOfData(this@BlockedActivity, usedMinutes, limitMinutes))
            }
            if (!until.isNullOrBlank()) add(UiStrings.closedUntil(this@BlockedActivity, until))
        }
        facts.forEach { fact ->
            space(card, 10)
            card.addView(text("●  $fact", 13f, accent, true).apply { gravity = Gravity.START })
        }
        root.addView(card, LinearLayout.LayoutParams(-1, -2))
        space(root, 26)

        root.addView(Button(this).apply {
            text = UiStrings.goHomeButton(this@BlockedActivity)
            isAllCaps = false
            textSize = 16f
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(palette.onAccent)
            background = rounded(accent, 18)
            setOnClickListener { goHome() }
        }, LinearLayout.LayoutParams(-1, dp(56)))
        space(root, 10)
        root.addView(Button(this).apply {
            text = UiStrings.askParent(this@BlockedActivity)
            isAllCaps = false
            textSize = 15f
            setTextColor(palette.text)
            background = rounded(palette.surface, 18, palette.outline)
            setOnClickListener {
                packageManager.getLaunchIntentForPackage(packageName)?.let { launch ->
                    launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(launch)
                }
                finish()
            }
        }, LinearLayout.LayoutParams(-1, dp(54)))
        space(root, 22)
        root.addView(text(UiStrings.emergencyCalls(this), 12f, palette.muted))

        val scroll = ScrollView(this).apply {
            isFillViewport = true
            setBackgroundColor(palette.background)
            addView(root, ViewGroup.LayoutParams(-1, -2))
        }
        setContentView(scroll)
    }

    private data class Palette(
        val background: Int,
        val surface: Int,
        val outline: Int,
        val text: Int,
        val muted: Int,
        val onAccent: Int,
    ) {
        companion object {
            // Ҳамон чор ранги торики NIGOH 3: Abyss, Midnight, Dusk, Indigo.
            val DARK = Palette(
                background = Color.parseColor("#080B14"),
                surface = Color.parseColor("#171E35"),
                outline = Color.parseColor("#242C4B"),
                text = Color.parseColor("#E8EBF7"),
                muted = Color.parseColor("#98A0BC"),
                onAccent = Color.parseColor("#080B14"),
            )
            val LIGHT = Palette(
                background = Color.parseColor("#F3F5FB"),
                surface = Color.WHITE,
                outline = Color.parseColor("#D9DFEE"),
                text = Color.parseColor("#0E1428"),
                muted = Color.parseColor("#5B6380"),
                onAccent = Color.WHITE,
            )
        }
    }

    companion object {
        const val EXTRA_PACKAGE = "blocked_package"
        const val EXTRA_KIND = "block_kind"
        const val EXTRA_USED = "used_minutes"
        const val EXTRA_LIMIT = "limit_minutes"
        const val EXTRA_UNTIL = "until"

        const val KIND_BLOCKED = "blocked"
        const val KIND_STUDY = "study"
        const val KIND_BEDTIME = "bedtime"
        const val KIND_PLACE = "place"
        const val KIND_SCHEDULE = "schedule"
        const val KIND_LIMIT = "limit"
        /** Экотрафик: мегабайтҳои рӯзонаи барнома тамом шуданд (used/limit — бо МБ). */
        const val KIND_DATA = "data"

        private const val RELAUNCH_GAP_MS = 400L
        private var lastPackage: String? = null
        private var lastShownAt = 0L

        /** Package-е, ки экрани маҳкам ҳозир барояш намоён аст (null — пинҳон). */
        @Volatile
        private var visiblePackage: String? = null

        private fun emojiFor(kind: String) = when (kind) {
            KIND_STUDY -> "📚"
            KIND_BEDTIME -> "🌙"
            KIND_LIMIT -> "⏰"
            KIND_DATA -> "📶"
            KIND_SCHEDULE -> "🗓"
            KIND_PLACE -> "📍"
            else -> "🛡"
        }

        private fun accentFor(kind: String, dark: Boolean): Int = Color.parseColor(
            when (kind) {
                KIND_STUDY -> if (dark) "#52D6C4" else "#0C9F94"
                KIND_BEDTIME -> if (dark) "#B49CFF" else "#6D4CE0"
                KIND_LIMIT -> if (dark) "#FFC15E" else "#C77700"
                KIND_DATA -> if (dark) "#5CC8FF" else "#0A7BC2"
                KIND_SCHEDULE, KIND_PLACE -> if (dark) "#8E9DFF" else "#4357E0"
                else -> if (dark) "#FF7A85" else "#D93A45"
            }
        )

        private fun withAlpha(color: Int, alpha: Int) =
            Color.argb(alpha, Color.red(color), Color.green(color), Color.blue(color))

        /**
         * Сабаби маҳкамшавиро аз қоидаи native муайян мекунад: «reason»-и Flutter
         * (study/bedtime/place) ё манъи оддии волидайн.
         */
        fun kindForBlockedRule(reason: String?): String = when (reason) {
            KIND_STUDY, KIND_BEDTIME, KIND_PLACE -> reason
            else -> KIND_BLOCKED
        }

        /**
         * Ба ҷои барномаи маҳкам экрани NIGOH-ро мекушояд. Агар экран аллакай барои ҳамин
         * барнома намоён бошад ё ҳозир кушода шуда бошад, такрор намекунад. Агар кушодан нашуд, false.
         */
        @Synchronized
        fun show(
            context: Context,
            blockedPackage: String,
            kind: String,
            usedMinutes: Int = -1,
            limitMinutes: Int = 0,
            until: String? = null,
        ): Boolean {
            val now = SystemClock.elapsedRealtime()
            if (visiblePackage == blockedPackage) return true
            if (blockedPackage == lastPackage && now - lastShownAt < RELAUNCH_GAP_MS) return true
            val intent = Intent(context, BlockedActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_NO_ANIMATION
                )
                putExtra(EXTRA_PACKAGE, blockedPackage)
                putExtra(EXTRA_KIND, kind)
                putExtra(EXTRA_USED, usedMinutes)
                putExtra(EXTRA_LIMIT, limitMinutes)
                if (until != null) putExtra(EXTRA_UNTIL, until)
            }
            return runCatching { context.startActivity(intent) }.fold(
                onSuccess = {
                    lastPackage = blockedPackage
                    lastShownAt = now
                    true
                },
                onFailure = { false },
            )
        }
    }
}
