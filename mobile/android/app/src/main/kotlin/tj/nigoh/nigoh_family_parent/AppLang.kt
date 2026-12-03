// Файл: маҳаллигардонии қисми Android — забони Flutter-ро мехонад ва
// матнҳои экранҳои native, overlay, PIN ва навсозиро медиҳад.

package tj.nigoh.nigoh_family_parent

import android.content.Context

/**
 * Забони интихобшудаи барномаро аз shared_preferences-и Flutter мехонад.
 * Қиматҳои имконпазир 'tg', 'ru', 'en' буда, қимати пешфарз 'tg' аст.
 */
object AppLang {
    const val PREFS = "FlutterSharedPreferences"
    const val KEY = "flutter.nigoh.locale"

    /** Рамзи забони ҷории барномаро аз танзимоти Flutter мехонад. */
    fun of(context: Context): String =
        when (runCatching {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null)
        }.getOrNull()) {
            "ru" -> "ru"
            "en" -> "en"
            else -> "tg"
        }

    /** Матни мувофиқи [lang]-ро интихоб мекунад; барои қимати ношинос тоҷикӣ медиҳад. */
    fun pick(lang: String, tg: String, ru: String, en: String): String = when (lang) {
        "ru" -> ru
        "en" -> en
        else -> tg
    }

    /** Матнро мувофиқи забони ҷории барнома интихоб мекунад. */
    fun pick(context: Context, tg: String, ru: String, en: String): String = pick(of(context), tg, ru, en)
}

/** Матнҳои маҳаллигардонидашудаи экранҳои native ва навсозиро таъмин мекунад. */
object UiStrings {
    /** Матнро бо забони ҷории барнома интихоб мекунад. */
    private fun t(c: Context, tg: String, ru: String, en: String) = AppLang.pick(c, tg, ru, en)

    // Сабабҳои басташавӣ барои overlay ва Accessibility.
    /** Сабаби бастани мустақими барномаро медиҳад. */
    fun reasonBlocked(c: Context) = t(c,
        "Ин барнома аз ҷониби волидайн маҳкам шудааст",
        "Это приложение заблокировано родителем",
        "This app is blocked by your parent")
    /** Сабаби маҳдудият аз рӯйи ҷадвалро медиҳад. */
    fun reasonSchedule(c: Context) = t(c,
        "Ҳоло вақти маҳдудшудаи барнома аст",
        "Сейчас это приложение недоступно по расписанию",
        "This app is restricted at this time")
    /** Сабаби ба охир расидани лимити рӯзонаро медиҳад. */
    fun reasonLimit(c: Context) = t(c,
        "Лимити вақти имрӯз ба охир расид",
        "Лимит времени на сегодня исчерпан",
        "Today's time limit is used up")
    /** Шарҳи назорати волидайнро бо номи барнома месозад. */
    fun overlayManaged(c: Context, label: String) = t(c,
        "Барномаи «$label» аз тарафи волидайн назорат мешавад.",
        "Приложение «$label» под родительским контролем.",
        "“$label” is managed by your parent.")
    /** Hint-и майдони PIN-и волидайнро медиҳад. */
    fun parentPinHint(c: Context) = t(c, "PIN-и волидайн", "PIN родителя", "Parent PIN")
    /** Матни тугмаи тасдиқи PIN-ро медиҳад. */
    fun confirmPin(c: Context) = t(c, "Тасдиқи PIN", "Подтвердить PIN", "Confirm PIN")
    /** Хабари кӯтоҳи PIN-и нодурустро медиҳад. */
    fun wrongPinShort(c: Context) = t(c, "PIN нодуруст аст", "Неверный PIN", "Incorrect PIN")
    /** Матни гузариш ба экрани асосиро медиҳад. */
    fun toHome(c: Context) = t(c, "Ба экрани асосӣ", "На главный экран", "Go to home screen")
    /** Вазъи фаъол будани муҳофизати барномаҳоро медиҳад. */
    fun protectionActive(c: Context) = t(c,
        "Муҳофизати барномаҳо фаъол аст", "Защита приложений включена", "App protection is on")
    /** Номи channel-и муҳофизати NIGOH-ро медиҳад. */
    fun protectionChannel(c: Context) = t(c, "Муҳофизати NIGOH", "Защита NIGOH", "NIGOH protection")

    // Матнҳои умумии экрани маҳкам.
    /** Нишони ҳолати басташударо медиҳад. */
    fun blockedBadge(c: Context) = t(c, "МАҲКАМ", "ЗАБЛОКИРОВАНО", "BLOCKED")
    /** Дастрас будани зангҳои таъҷилиро нишон медиҳад. */
    fun emergencyCalls(c: Context) = t(c,
        "☎  Зангҳои таъҷилӣ ҳамеша дастрасанд (SOS)",
        "☎  Экстренные звонки всегда доступны (SOS)",
        "☎  Emergency calls are always available (SOS)")

    // Экрани нави NIGOH барои барномаи маҳкам (BlockedActivity, версияи 3).
    /** Сарлавҳаи экрани маҳкам аз рӯйи сабаб. */
    fun blockTitle(c: Context, kind: String) = when (kind) {
        BlockedActivity.KIND_STUDY -> t(c, "Ҳозир вақти дарс аст", "Сейчас время учёбы", "It's study time")
        BlockedActivity.KIND_BEDTIME -> t(c, "Вақти хоб аст", "Пора спать", "It's bedtime")
        BlockedActivity.KIND_LIMIT -> t(c, "Вақти бозӣ тамом шуд", "Время на игры закончилось", "Play time is over")
        BlockedActivity.KIND_DATA -> t(c, "Интернети имрӯз тамом шуд", "Интернет на сегодня закончился", "Today's internet is used up")
        BlockedActivity.KIND_SCHEDULE -> t(c, "Ин барнома ҳозир маҳкам аст", "Сейчас приложение закрыто", "This app is closed right now")
        BlockedActivity.KIND_PLACE -> t(c, "Дар ин ҷо маҳкам аст", "Здесь приложение закрыто", "Closed in this place")
        else -> t(c, "Волидайн ин барномаро маҳкам кардаанд", "Родители закрыли это приложение", "Your parent closed this app")
    }
    /** Шарҳи сабаби маҳкамшавӣ. */
    fun blockBody(c: Context, kind: String, label: String) = when (kind) {
        BlockedActivity.KIND_STUDY -> t(c,
            "Ҳолати дарсӣ фаъол аст. «$label» то охири дарс маҳкам мемонад — аввал дарсҳоро тайёр кун.",
            "Включён учебный режим. «$label» закрыто до конца занятий — сначала уроки.",
            "Study mode is on. “$label” stays closed until study time ends — homework first.")
        BlockedActivity.KIND_BEDTIME -> t(c,
            "Волидайн вақти хобро фаъол кардаанд. «$label» то субҳ маҳкам аст. Шаби хуш!",
            "Родители включили режим сна. «$label» закрыто до утра. Спокойной ночи!",
            "Your parent turned on bedtime. “$label” is closed until morning. Good night!")
        BlockedActivity.KIND_LIMIT -> t(c,
            "Вақти имрӯзаи «$label», ки волидайн иҷозат дода буданд, тамом шуд. Пагоҳ боз кушода мешавад.",
            "Время на «$label», которое разрешили родители, на сегодня закончилось. Завтра снова откроется.",
            "Today's time for “$label” that your parent allowed is used up. It opens again tomorrow.")
        BlockedActivity.KIND_DATA -> t(c,
            "Мегабайтҳое, ки волидайн барои «$label» дар як рӯз доданд, тамом шуданд. Пагоҳ боз кушода мешавад.",
            "Мегабайты, которые родители выделили для «$label» на день, закончились. Завтра снова откроется.",
            "The megabytes your parent gave “$label” for today are used up. It opens again tomorrow.")
        BlockedActivity.KIND_SCHEDULE -> t(c,
            "Волидайн «$label»-ро барои ин соатҳо маҳкам кардаанд.",
            "Родители закрыли «$label» на эти часы.",
            "Your parent closed “$label” for these hours.")
        BlockedActivity.KIND_PLACE -> t(c,
            "Дар ин ҷой (масалан, мактаб) волидайн «$label»-ро маҳкам кардаанд.",
            "В этом месте (например, в школе) родители закрыли «$label».",
            "Your parent closed “$label” in this place (for example, at school).")
        else -> t(c,
            "«$label» аз тарафи волидайн маҳкам шудааст. Агар лозим бошад, аз онҳо пурс.",
            "«$label» закрыто родителями. Если нужно — попроси у них.",
            "“$label” was closed by your parent. If you need it, ask them.")
    }
    /** Сатри истифодаи имрӯза бар зидди лимит. */
    fun usedOfLimit(c: Context, used: Int, limit: Int) = t(c,
        "Имрӯз: $used дақ аз $limit дақ", "Сегодня: $used мин из $limit мин", "Today: $used of $limit min")
    /** Сатри «чанд МБ аз чанд МБ» барои экотрафик. */
    fun usedOfData(c: Context, used: Int, limit: Int) = t(c,
        "Имрӯз: $used МБ аз $limit МБ", "Сегодня: $used МБ из $limit МБ", "Today: $used of $limit MB")
    /** Сабаби маҳкамшавӣ дар overlay: лимити интернет. */
    fun reasonData(c: Context) = t(c,
        "Лимити интернети имрӯз тамом шуд", "Лимит интернета на сегодня исчерпан", "Today's data limit is used up")
    /** Сатри то кай маҳкам будан. */
    fun closedUntil(c: Context, time: String) = t(c, "Маҳкам то $time", "Закрыто до $time", "Closed until $time")
    /** Тугмаи кушодани NIGOH барои дархости вақт. */
    fun askParent(c: Context) = t(c, "Аз волидайн вақт пурсидан", "Попросить время у родителей", "Ask your parent for time")
    /** Тугмаи бозгашт ба экрани асосӣ. */
    fun goHomeButton(c: Context) = t(c, "Ба экрани асосӣ", "На главный экран", "Go to home screen")
    /** Имзои поёни экран. */
    fun guardedBy(c: Context) = t(c, "Муҳофизат аз ҷониби NIGOH Family", "Под защитой NIGOH Family", "Protected by NIGOH Family")

    // Матнҳои PinVerificationActivity ва device admin.
    /** Сарлавҳаи санҷиши волидайнро медиҳад. */
    fun pinTitle(c: Context) = t(c, "Тасдиқи волидайн", "Подтверждение родителя", "Parent confirmation")
    /** Зарурати PIN барои нест кардани барномаро шарҳ медиҳад. */
    fun pinRequired(c: Context) = t(c,
        "Барои ғайрифаъол ва нест кардани NIGOH Family ворид намудани рамзи PIN-и волидайн ҳатмист.",
        "Чтобы отключить и удалить NIGOH Family, нужно ввести PIN-код родителя.",
        "To disable and remove NIGOH Family, the parent's PIN is required.")
    /** Hint-и PIN-и чоррақамаро медиҳад. */
    fun pinHint4(c: Context) = t(c, "PIN-и 4-рақама", "4-значный PIN", "4-digit PIN")
    /** Матни умумии тугмаи тасдиқро медиҳад. */
    fun confirm(c: Context) = t(c, "Тасдиқ кардан", "Подтвердить", "Confirm")
    /** Хабари басташавии PIN-ро бо сонияҳои боқимонда месозад. */
    fun pinLocked(c: Context, seconds: Long) = t(c,
        "Кӯшишҳо баста шуданд. Баъд аз $seconds сония дубора кӯшиш кунед.",
        "Слишком много попыток. Повторите через $seconds с.",
        "Too many attempts. Try again in $seconds s.")
    /** Набудани PIN-и танзимшударо хабар медиҳад. */
    fun pinNotSet(c: Context) = t(c,
        "Аввал PIN-и волидайнро дар барнома гузоред.",
        "Сначала задайте PIN родителя в приложении.",
        "Set the parent PIN in the app first.")
    /** Хабари PIN-и нодурустро медиҳад. */
    fun pinWrong(c: Context) = t(c, "Рамзи PIN нодуруст аст", "Неверный PIN-код", "Incorrect PIN")

    // Матнҳои AppUpdater.
    /** Насб нашудани навсозиро хабар медиҳад. */
    fun updateNotInstalled(c: Context) = t(c,
        "Навсозӣ насб нашуд", "Не удалось установить обновление", "The update was not installed")
    /** Хатои серверро бо HTTP code месозад. */
    fun updateServerError(c: Context, code: Int) = t(c,
        "Сервер навсозиро надод ($code)",
        "Сервер не отдал обновление ($code)",
        "The server did not provide the update ($code)")
    /** Нопурра боргирӣ шудани APK-ро хабар медиҳад. */
    fun updateIncomplete(c: Context) = t(c,
        "Файли навсозӣ нопурра боргирӣ шуд",
        "Файл обновления загружен не полностью",
        "The update file was not fully downloaded")
    /** Вайрон будани файли навсозиро хабар медиҳад. */
    fun updateBroken(c: Context) = t(c,
        "Файли навсозӣ вайрон аст", "Файл обновления повреждён", "The update file is damaged")
    /** Ба package-и NIGOH тааллуқ надоштани APK-ро хабар медиҳад. */
    fun updateWrongPackage(c: Context) = t(c,
        "Ин файл навсозии NIGOH Family нест",
        "Этот файл не является обновлением NIGOH Family",
        "This file is not a NIGOH Family update")
    /** Навтар набудани версияи пешниҳодшударо хабар медиҳад. */
    fun updateAlreadyLatest(c: Context) = t(c,
        "Шумо аллакай версияи охиринро доред", "У вас уже последняя версия", "You already have the latest version")
    /** Мувофиқ набудани имзои APK-ро хабар медиҳад. */
    fun updateBadSignature(c: Context) = t(c,
        "Имзои файл бо барнома мувофиқ нест — насб манъ шуд",
        "Подпись файла не совпадает с приложением — установка запрещена",
        "The file signature does not match the app — installation blocked")
    /** Аз корбар тасдиқи насбро дар равзанаи Android мепурсад. */
    fun updateConfirmPrompt(c: Context) = t(c,
        "Дар равзанаи Android «Навсозӣ»-ро пахш кунед",
        "Нажмите «Обновить» в окне Android",
        "Tap “Update” in the Android dialog")
    /** Бекор шудани навсозиро хабар медиҳад. */
    fun updateCancelled(c: Context) = t(c,
        "Навсозӣ бекор карда шуд", "Обновление отменено", "The update was cancelled")

    /** Ноком шудани кори огоҳиномаҳоро хабар медиҳад. */
    fun notifyFailed(c: Context) = t(c,
        "Огоҳиномаҳо кор накарданд.", "Уведомления не сработали.", "Notifications failed.")
}
