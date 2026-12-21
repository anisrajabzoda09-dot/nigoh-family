// Файл: қулфи барномаи NIGOH — PIN-и 4-рақама (намак + SHA-256, муқоисаи бехатар, пас аз 5 хато
// 30 сония интизорӣ) ва изи ангушт тавассути androidx.biometric. Аз PIN-и ҳимоя аз нест кардан ҷудо аст.
package tj.nigoh.nigoh_family_parent

import android.content.Context
import android.util.Base64
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import java.nio.charset.StandardCharsets
import java.security.MessageDigest
import java.security.SecureRandom

object AppLock {
    private const val PREFS = "nigoh_app_lock"
    private const val RECORD = "record"
    private const val SET_AT = "set_at"
    private const val FAILS = "fails"
    private const val LOCKED_UNTIL = "locked_until"
    private const val MAX_FAILS = 5
    private const val LOCKOUT_MS = 30_000L

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun isSet(context: Context): Boolean = prefs(context).contains(RECORD)

    /** Вақти гузоштани рамз (мс) — бо вақти «бекор кардан»-и волид муқоиса мешавад. */
    fun setAt(context: Context): Long = prefs(context).getLong(SET_AT, 0L)

    fun setPin(context: Context, pin: String): Boolean {
        if (!Regex("^\\d{4}$").matches(pin)) return false
        val salt = Base64.encodeToString(ByteArray(24).also { SecureRandom().nextBytes(it) }, Base64.NO_WRAP)
        prefs(context).edit()
            .putString(RECORD, "$salt:${hash(pin, salt)}")
            .putLong(SET_AT, System.currentTimeMillis())
            .remove(FAILS).remove(LOCKED_UNTIL)
            .apply()
        return true
    }

    fun clear(context: Context) {
        prefs(context).edit().clear().apply()
    }

    /** Натиҷа: ok, ё wrong (бо кӯшишҳои боқимонда), ё locked (бо сонияҳо). */
    fun verify(context: Context, pin: String): Map<String, Any> {
        val p = prefs(context)
        val now = System.currentTimeMillis()
        val until = p.getLong(LOCKED_UNTIL, 0L)
        if (until > now) return mapOf("ok" to false, "error" to "locked", "seconds" to ((until - now + 999) / 1000))
        val record = p.getString(RECORD, null) ?: return mapOf("ok" to true)
        val sep = record.indexOf(':')
        val good = sep > 0 && Regex("^\\d{4}$").matches(pin) && MessageDigest.isEqual(
            hash(pin, record.substring(0, sep)).toByteArray(StandardCharsets.UTF_8),
            record.substring(sep + 1).toByteArray(StandardCharsets.UTF_8),
        )
        if (good) {
            p.edit().remove(FAILS).remove(LOCKED_UNTIL).apply()
            return mapOf("ok" to true)
        }
        val fails = p.getInt(FAILS, 0) + 1
        return if (fails >= MAX_FAILS) {
            p.edit().putInt(FAILS, 0).putLong(LOCKED_UNTIL, now + LOCKOUT_MS).apply()
            mapOf("ok" to false, "error" to "locked", "seconds" to LOCKOUT_MS / 1000)
        } else {
            p.edit().putInt(FAILS, fails).apply()
            mapOf("ok" to false, "error" to "wrong", "left" to (MAX_FAILS - fails))
        }
    }

    private fun hash(pin: String, salt: String): String = Base64.encodeToString(
        MessageDigest.getInstance("SHA-256").digest("nigoh-app-lock:$salt:$pin".toByteArray(StandardCharsets.UTF_8)),
        Base64.NO_WRAP,
    )

    private const val AUTHENTICATORS = BiometricManager.Authenticators.BIOMETRIC_WEAK

    fun biometricAvailable(context: Context): Boolean =
        BiometricManager.from(context).canAuthenticate(AUTHENTICATORS) == BiometricManager.BIOMETRIC_SUCCESS

    /** Изи ангушт (ё чеҳра); натиҷа: true — тасдиқ шуд, false — бекор/хато. */
    fun authenticate(activity: FragmentActivity, title: String, subtitle: String, cancel: String, done: (Boolean) -> Unit) {
        if (!biometricAvailable(activity)) return done(false)
        var answered = false
        fun answer(value: Boolean) {
            if (!answered) {
                answered = true
                done(value)
            }
        }
        val prompt = BiometricPrompt(activity, ContextCompat.getMainExecutor(activity),
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) = answer(true)
                override fun onAuthenticationError(errorCode: Int, errString: CharSequence) = answer(false)
            })
        val info = BiometricPrompt.PromptInfo.Builder()
            .setTitle(title)
            .setSubtitle(subtitle)
            .setNegativeButtonText(cancel)
            .setAllowedAuthenticators(AUTHENTICATORS)
            .build()
        runCatching { prompt.authenticate(info) }.onFailure { answer(false) }
    }
}
