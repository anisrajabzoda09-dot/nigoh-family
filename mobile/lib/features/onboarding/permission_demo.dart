// Файл: «видеои кӯтоҳ» барои ҳар қадами иҷозат — аниматсияи такроршавандаи экранҳои Android,
// ки ангушт нишон медиҳад куҷоро пахш кардан лозим аст. Номи тугмаҳо мисли телефон аст:
// барои тоҷикӣ ва русӣ — русӣ (аксари телефонҳо бо забони русӣ), барои англисӣ — англисӣ.

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../ui/nigoh_design.dart';
import '../../ui/widgets.dart';
import 'permission_steps.dart';

enum _Kind { dialog, list, toggle, radio, appInfo, menu }

/// Як «кадр»-и видео: экрани Android ва банде, ки ангушт пахш мекунад.
class _Frame {
  const _Frame(
    this.kind,
    this.title,
    this.items,
    this.tap, {
    this.subtitle,
    this.caption,
  });

  final _Kind kind;
  final String title;
  final List<String> items;
  final int tap;
  final String? subtitle;

  /// Матни зери видео барои ҳамин кадр (агар аз матни пешфарз фарқ кунад).
  final String? caption;
}

const _app = 'NIGOH Family';

/// Матнҳои системаи Android (ru/en) барои ҳар қадам.
List<_Frame> _script(
  WizardStepId id, {
  required bool always,
  required bool en,
}) {
  String t(String ru, String eng) => en ? eng : ru;
  final whileUsing = t('При использовании приложения', 'While using the app');
  final once = t('Только в этот раз', 'Only this time');
  final deny = t('Не разрешать', 'Don’t allow');
  final allow = t('Разрешить', 'Allow');
  _Frame appToggle(String title, String label) =>
      _Frame(_Kind.toggle, title, [label], 0);
  return switch (id) {
    WizardStepId.location when always => [
      _Frame(
        _Kind.radio,
        t('Доступ к геоданным', 'Location permission'),
        [
          t('Разрешить в любом режиме', 'Allow all the time'),
          t('Только во время использования', 'Allow only while using the app'),
          t('Спрашивать каждый раз', 'Ask every time'),
          t('Запретить', 'Don’t allow'),
        ],
        0,
        subtitle: _app,
      ),
    ],
    WizardStepId.location => [
      _Frame(
        _Kind.dialog,
        t(
          'Разрешить приложению «$_app» доступ к местоположению?',
          'Allow $_app to access this device’s location?',
        ),
        [whileUsing, once, deny],
        0,
      ),
    ],
    WizardStepId.notifications => [
      _Frame(
        _Kind.dialog,
        t(
          'Разрешить приложению «$_app» отправлять уведомления?',
          'Allow $_app to send you notifications?',
        ),
        [allow, deny],
        0,
      ),
    ],
    WizardStepId.microphone => [
      _Frame(
        _Kind.dialog,
        t(
          'Разрешить приложению «$_app» записывать аудио?',
          'Allow $_app to record audio?',
        ),
        [whileUsing, once, deny],
        0,
      ),
    ],
    WizardStepId.camera => [
      _Frame(
        _Kind.dialog,
        t(
          'Разрешить приложению «$_app» снимать фото и видео?',
          'Allow $_app to take pictures and record video?',
        ),
        [whileUsing, once, deny],
        0,
      ),
    ],
    WizardStepId.battery => [
      _Frame(
        _Kind.dialog,
        t(
          'Разрешить приложению «$_app» всегда работать в фоновом режиме?',
          'Let $_app always run in background?',
        ),
        [allow, t('Отклонить', 'Deny')],
        0,
      ),
    ],
    WizardStepId.usage => [
      _Frame(_Kind.list, t('Доступ к истории использования', 'Usage access'), [
        'Chrome',
        'Google',
        _app,
        'Telegram',
      ], 2),
      appToggle(
        t('Доступ к истории использования', 'Usage access'),
        t('Разрешить доступ к истории использования', 'Permit usage access'),
      ),
    ],
    WizardStepId.overlay || WizardStepId.callOverlay => [
      _Frame(
        _Kind.list,
        t('Поверх других приложений', 'Display over other apps'),
        ['Facebook', _app, 'Telegram', 'YouTube'],
        1,
      ),
      appToggle(
        t('Поверх других приложений', 'Display over other apps'),
        t(
          'Разрешить показ поверх других приложений',
          'Allow display over other apps',
        ),
      ),
    ],
    WizardStepId.accessibility => [
      // Android 13+: «Ограниченная настройка» — аввал ОК, баъд App info → ⋮ → «Разрешить…».
      _Frame(
        _Kind.dialog,
        t('Ограниченная настройка', 'Restricted setting'),
        [t('ОК', 'OK')],
        0,
        subtitle: t(
          'Для вашей безопасности эта настройка сейчас недоступна.',
          'For your security, this setting is currently unavailable.',
        ),
        caption: tr(
          'Агар «Ограниченная настройка» барояд — «ОК»-ро пахш кунед',
        ),
      ),
      _Frame(
        _Kind.appInfo,
        t('О приложении', 'App info'),
        const [],
        0,
        caption: tr(
          'Дар App info ⋮ (се нуқта)-ро дар кунҷи рости боло пахш кунед',
        ),
      ),
      _Frame(
        _Kind.menu,
        t('О приложении', 'App info'),
        [t('Разрешить ограниченные настройки', 'Allow restricted settings')],
        0,
        caption: tr(
          '«Разрешить ограниченные настройки»-ро пахш кунед ва бо рамз тасдиқ кунед',
        ),
      ),
      _Frame(
        _Kind.list,
        t('О приложении', 'App info'),
        [
          t('Уведомления', 'Notifications'),
          t('Разрешения', 'Permissions'),
          t('Хранилище и кэш', 'Storage & cache'),
          t('Разрешить ограниченные настройки', 'Allow restricted settings'),
        ],
        3,
        caption: tr(
          'Агар ⋮ набошад: саҳифаро поён кашед ва ин сатрро пахш кунед',
        ),
      ),
      _Frame(_Kind.list, t('Специальные возможности', 'Accessibility'), [
        'TalkBack',
        t('Размер и стиль шрифта', 'Font size and style'),
        t('Скачанные приложения', 'Downloaded apps'),
        t('Субтитры', 'Caption preferences'),
      ], 2),
      _Frame(_Kind.list, t('Скачанные приложения', 'Downloaded apps'), [
        _app,
      ], 0),
      appToggle(_app, t('Использовать $_app', 'Use $_app')),
      _Frame(
        _Kind.dialog,
        t(
          'Разрешить приложению «$_app» полный контроль над устройством?',
          'Allow $_app to have full control of your device?',
        ),
        [allow, t('Отклонить', 'Deny')],
        0,
      ),
    ],
    WizardStepId.deviceAdmin => [
      _Frame(
        _Kind.dialog,
        t(
          'Активировать приложение администратора устройства?',
          'Activate this device admin app?',
        ),
        [t('Активировать', 'Activate'), t('Отмена', 'Cancel')],
        0,
        subtitle: _app,
      ),
    ],
    WizardStepId.fullScreen => [
      appToggle(
        t('Полноэкранные уведомления', 'Full screen notifications'),
        t(
          'Разрешить полноэкранные уведомления',
          'Allow full screen notifications',
        ),
      ),
    ],
  };
}

String _caption(_Frame f) =>
    f.caption ??
    switch (f.kind) {
      _Kind.dialog => tr('«{option}»-ро пахш кунед', {
        'option': f.items[f.tap],
      }),
      _Kind.radio => tr('«{option}»-ро интихоб кунед', {
        'option': f.items[f.tap],
      }),
      _Kind.list => tr('«{option}»-ро ёбед ва пахш кунед', {
        'option': f.items[f.tap],
      }),
      _Kind.toggle => tr('Калидро фаъол кунед'),
      _Kind.appInfo => tr('⋮ (се нуқта)-ро пахш кунед'),
      _Kind.menu => tr('«{option}»-ро пахш кунед', {'option': f.items[f.tap]}),
    };

/// Видеои кӯтоҳи такроршаванда: кадом экран мебарояд ва куҷоро пахш кардан лозим аст.
class PermissionDemo extends StatefulWidget {
  const PermissionDemo({super.key, required this.id, this.always = false});

  final WizardStepId id;
  final bool always;

  @override
  State<PermissionDemo> createState() => _PermissionDemoState();
}

class _PermissionDemoState extends State<PermissionDemo>
    with SingleTickerProviderStateMixin {
  static const _frameMs = 2600;
  late List<_Frame> _frames;
  late final AnimationController _clock;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(vsync: this)
      ..addStatusListener((status) {
        // Ду бор нишон дода шуд — меистад; бо пахш боз сар мешавад.
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _paused = true);
        }
      });
  }

  void _play() {
    _clock.repeat(count: 2);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _frames = _script(
      widget.id,
      always: widget.always,
      en: appLanguage.value == 'en',
    );
    _clock.duration = Duration(milliseconds: _frameMs * _frames.length);
    if (reducedMotion(context)) {
      _clock.value = 1;
      _clock.stop();
    } else if (!_clock.isAnimating && !_paused) {
      _play();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _toggle() {
    if (reducedMotion(context)) return;
    setState(() => _paused = !_paused);
    if (_paused) {
      _clock.stop();
    } else if (_clock.isCompleted) {
      _clock.value = 0;
      _play();
    } else {
      _clock.repeat(count: 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: tr('Видеои кӯтоҳ: чӣ тавр иҷозат додан'),
      button: true,
      child: GestureDetector(
        key: const ValueKey('permission-demo'),
        onTap: _toggle,
        child: AnimatedBuilder(
          animation: _clock,
          builder: (context, _) {
            final total = _clock.value * _frames.length;
            final index = total.floor().clamp(0, _frames.length - 1);
            final t = reducedMotion(context)
                ? 1.0
                : (total - index).clamp(0.0, 1.0);
            final frame = _frames[index];
            return Container(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: .5),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: scheme.outlineVariant),
              ),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.play_circle_rounded,
                        size: 18,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          tr('Видеои кӯтоҳ'),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: scheme.primary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (_frames.length > 1)
                        Text(
                          '${index + 1}/${_frames.length}',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      const SizedBox(width: 6),
                      Icon(
                        _paused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: AspectRatio(
                        aspectRatio: 260 / 230,
                        child: FittedBox(
                          child: SizedBox(
                            width: 260,
                            height: 230,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: _AndroidScreen(frame: frame, t: t),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _caption(frame),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Экрани соддакардашудаи Android (ҳамеша равшан, мисли танзимоти телефон).
class _AndroidScreen extends StatelessWidget {
  const _AndroidScreen({required this.frame, required this.t});

  final _Frame frame;
  final double t;

  static const _bg = Color(0xFFF3F4F7);
  static const _ink = Color(0xFF1B1D24);
  static const _muted = Color(0xFF6B7080);
  static const _accent = Color(0xFF1A73E8);

  @override
  Widget build(BuildContext context) {
    // 0–.38 экран; .38–.62 ангушт меравад; .62 пахш; баъд натиҷа.
    final pressed = t >= .62;
    final fingerIn = ((t - .3) / .32).clamp(0.0, 1.0);
    final target = _targetCenter();
    final start = const Offset(200, 215);
    final finger = Offset.lerp(
      start,
      target,
      Curves.easeInOutCubic.transform(fingerIn),
    )!;
    final ripple = ((t - .62) / .25).clamp(0.0, 1.0);
    return DefaultTextStyle(
      style: const TextStyle(
        color: _ink,
        fontFamily: 'Roboto',
        decoration: TextDecoration.none,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(color: _bg, child: _body(pressed)),
          ),
          if (fingerIn > 0 && t < .97) ...[
            if (ripple > 0 && ripple < 1)
              Positioned(
                left: target.dx - 26 * (.4 + ripple),
                top: target.dy - 26 * (.4 + ripple),
                child: Opacity(
                  opacity: 1 - ripple,
                  child: Container(
                    width: 52 * (.4 + ripple),
                    height: 52 * (.4 + ripple),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: NigohDesign.blue, width: 3),
                    ),
                  ),
                ),
              ),
            Positioned(
              left: finger.dx - 13,
              top: finger.dy - 13,
              child: AnimatedScale(
                scale: (t > .6 && t < .7) ? .8 : 1,
                duration: const Duration(milliseconds: 120),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: .7),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: .35),
                      width: 2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Ҷойи банди пахшшаванда дар экрани 260×230.
  Offset _targetCenter() {
    switch (frame.kind) {
      case _Kind.dialog:
        final n = frame.items.length;
        final top = 230 - 16 - n * 30.0;
        return Offset(130, top + frame.tap * 30 + 15);
      case _Kind.list:
        return Offset(110, 50 + frame.tap * 40 + 20);
      case _Kind.radio:
        return Offset(30, 66 + frame.tap * 36 + 18);
      case _Kind.toggle:
        return const Offset(224, 110);
      case _Kind.appInfo:
        return const Offset(240, 22);
      case _Kind.menu:
        return Offset(178, 58 + frame.tap * 34);
    }
  }

  Widget _appBar(String title) => Container(
    height: 44,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    alignment: Alignment.centerLeft,
    child: Row(
      children: [
        const Icon(Icons.arrow_back_rounded, size: 18, color: _ink),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  Widget _appIcon(String name, {double size = 24}) {
    final nigoh = name == _app;
    final colors = {
      'Chrome': const Color(0xFF34A853),
      'Google': const Color(0xFF4285F4),
      'Telegram': const Color(0xFF2AA8E0),
      'Facebook': const Color(0xFF1877F2),
      'YouTube': const Color(0xFFFF0000),
      'TalkBack': const Color(0xFF5F6368),
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: nigoh
            ? const Color(0xFF4357E0)
            : (colors[name] ?? const Color(0xFF9AA0A6)),
        borderRadius: BorderRadius.circular(size * .3),
      ),
      alignment: Alignment.center,
      child: nigoh
          ? Icon(Icons.shield_rounded, size: size * .62, color: Colors.white)
          : Text(
              name.characters.first,
              style: TextStyle(
                color: Colors.white,
                fontSize: size * .5,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }

  /// Саҳифаи «О приложении» бо ⋮ дар кунҷи рости боло.
  Widget _appInfoPage({required bool dotsPressed}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        height: 44,
        child: Row(
          children: [
            const SizedBox(width: 12),
            const Icon(Icons.arrow_back_rounded, size: 18, color: _ink),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                frame.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              width: 34,
              height: 34,
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotsPressed
                    ? const Color(0x221A73E8)
                    : Colors.transparent,
              ),
              child: const Icon(Icons.more_vert_rounded, size: 20, color: _ink),
            ),
          ],
        ),
      ),
      const SizedBox(height: 6),
      Center(child: _appIcon(_app, size: 40)),
      const SizedBox(height: 6),
      const Center(
        child: Text(
          _app,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      const SizedBox(height: 10),
      for (final width in const [96.0, 120.0, 80.0])
        Container(
          height: 26,
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Container(
                width: width,
                height: 8,
                color: const Color(0xFFE3E5EA),
              ),
            ),
          ),
        ),
    ],
  );

  Widget _body(bool pressed) {
    switch (frame.kind) {
      case _Kind.appInfo:
        return _appInfoPage(dotsPressed: pressed);
      case _Kind.menu:
        return Stack(
          children: [
            Positioned.fill(child: _appInfoPage(dotsPressed: false)),
            Positioned(
              top: 36,
              right: 8,
              child: Container(
                width: 238,
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < frame.items.length; i++)
                      Container(
                        height: 34,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        color: pressed && i == frame.tap
                            ? const Color(0x221A73E8)
                            : Colors.transparent,
                        child: Text(
                          frame.items[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      case _Kind.list:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _appBar(frame.title),
            const SizedBox(height: 6),
            for (var i = 0; i < frame.items.length; i++)
              Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                color: pressed && i == frame.tap
                    ? const Color(0x1F1A73E8)
                    : Colors.transparent,
                child: Row(
                  children: [
                    _appIcon(frame.items[i]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        frame.items[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: frame.items[i] == _app
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      case _Kind.radio:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _appBar(frame.title),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
              child: Row(
                children: [
                  _appIcon(_app, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    frame.subtitle ?? _app,
                    style: const TextStyle(
                      fontSize: 12,
                      color: _muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < frame.items.length; i++)
              SizedBox(
                height: 36,
                child: Row(
                  children: [
                    const SizedBox(width: 18),
                    Icon(
                      (pressed ? i == frame.tap : i == 1)
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 22,
                      color: (pressed ? i == frame.tap : i == 1)
                          ? _accent
                          : _muted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        frame.items[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      case _Kind.toggle:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _appBar(frame.title),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
              child: Row(
                children: [
                  _appIcon(_app, size: 30),
                  const SizedBox(width: 10),
                  const Text(
                    _app,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 10),
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      frame.items.first,
                      style: const TextStyle(fontSize: 13, height: 1.25),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 42,
                    height: 24,
                    padding: const EdgeInsets.all(3),
                    alignment: pressed
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: pressed ? _accent : const Color(0xFFBDC1C6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      case _Kind.dialog:
        final n = frame.items.length;
        return Stack(
          children: [
            Positioned.fill(
              child: Column(children: [_appBar(_app), const Spacer()]),
            ),
            Positioned.fill(
              child: ColoredBox(color: Colors.black.withValues(alpha: .35)),
            ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _appIcon(_app, size: 22),
                    const SizedBox(height: 6),
                    Text(
                      frame.title,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    if (frame.subtitle != null)
                      Text(
                        frame.subtitle!,
                        style: const TextStyle(fontSize: 11, color: _muted),
                      ),
                    const SizedBox(height: 6),
                    for (var i = 0; i < n; i++)
                      Container(
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: pressed && i == frame.tap
                              ? const Color(0x221A73E8)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Text(
                          frame.items[i],
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: _accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
    }
  }
}
