// Файл: қулфи барномаи NIGOH — ҳангоми кушодан рамзи 4-рақама бо клавиатураи худи барнома
// (на клавиатураи телефон) ва изи ангушт. «Рамзро фаромӯш кардед?»: фарзанд ба волидайн хабар
// мефиристад ва пас аз бекор кардани рамз аз ҷониби волид барнома худаш кушода мешавад.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/session.dart';
import '../../l10n/l10n.dart';
import '../../ui/nigoh_design.dart';

/// Ҳолати қулф дар ин телефон.
class AppLockStatus {
  const AppLockStatus({this.isSet = false, this.setAt, this.biometric = false});
  final bool isSet;
  final DateTime? setAt;

  /// Оё телефон изи ангушт (ё чеҳра)-и сабтшуда дорад.
  final bool biometric;
}

/// Натиҷаи санҷиши рамз.
class AppLockCheck {
  const AppLockCheck({required this.ok, this.left, this.lockedSeconds});
  final bool ok;
  final int? left;
  final int? lockedSeconds;
}

/// Пули байни Dart ва `AppLock.kt` (рамз бо намак ва SHA-256 дар Android нигоҳ дошта мешавад).
class AppLockService {
  AppLockService._();

  static const _channel = MethodChannel('tj.nigoh/app_lock');
  static const _bioKey = 'nigoh.app_lock.bio';

  /// Ҳар тағйири танзимот (гузоштан, бекор кардан) — дарвоза аз нав месанҷад.
  static final changed = ValueNotifier<int>(0);

  static Future<AppLockStatus> status() async {
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>('status');
      if (raw == null) return const AppLockStatus();
      final at = (raw['setAt'] as num?)?.toInt() ?? 0;
      return AppLockStatus(
        isSet: raw['isSet'] == true,
        setAt: at > 0
            ? DateTime.fromMillisecondsSinceEpoch(at, isUtc: true)
            : null,
        biometric: raw['biometric'] == true,
      );
    } catch (_) {
      return const AppLockStatus();
    }
  }

  static Future<bool> setPin(String pin) async {
    try {
      final ok =
          await _channel.invokeMethod<bool>('setPin', {'pin': pin}) == true;
      if (ok) changed.value++;
      return ok;
    } catch (_) {
      return false;
    }
  }

  static Future<AppLockCheck> verify(String pin) async {
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>('verify', {
        'pin': pin,
      });
      if (raw == null) return const AppLockCheck(ok: false);
      if (raw['ok'] == true) return const AppLockCheck(ok: true);
      return AppLockCheck(
        ok: false,
        left: (raw['left'] as num?)?.toInt(),
        lockedSeconds: raw['error'] == 'locked'
            ? (raw['seconds'] as num?)?.toInt() ?? 30
            : null,
      );
    } catch (_) {
      return const AppLockCheck(ok: false);
    }
  }

  static Future<void> clear() async {
    try {
      await _channel.invokeMethod<void>('clear');
    } catch (_) {}
    changed.value++;
  }

  static Future<bool> authenticate() async {
    try {
      return await _channel.invokeMethod<bool>('authenticate', {
            'title': tr('Кушодани NIGOH'),
            'subtitle': tr('Ангушти худро ба сканер гузоред'),
            'cancel': tr('Рамз'),
          }) ==
          true;
    } catch (_) {
      return false;
    }
  }

  /// Оё корбар изи ангуштро барои кушодан иҷозат додааст (пешфарз — ҳа).
  static Future<bool> biometricEnabled() async {
    try {
      return (await SharedPreferences.getInstance()).getBool(_bioKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> setBiometricEnabled(bool value) async {
    try {
      await (await SharedPreferences.getInstance()).setBool(_bioKey, value);
    } catch (_) {}
    changed.value++;
  }
}

/// Тамоми барномаро мепӯшонад: ҳангоми оғоз ва пас аз 30 сония дар замина будан рамз мепурсад.
class AppLockGate extends StatefulWidget {
  const AppLockGate({
    super.key,
    required this.child,
    this.grace = const Duration(seconds: 30),
  });
  final Widget child;

  /// Агар барнома камтар аз ин вақт дар замина бошад (интихоби сурат, иҷозатҳо), рамз пурсида намешавад.
  final Duration grace;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  bool locked = false;
  DateTime? pausedAt;
  AppLockStatus status = const AppLockStatus();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppLockService.changed.addListener(_onSettingsChanged);
    _check(lockNow: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppLockService.changed.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() => _check(lockNow: false);

  Future<void> _check({required bool lockNow}) async {
    final next = await AppLockService.status();
    if (!mounted) return;
    setState(() {
      status = next;
      if (!next.isSet) locked = false;
      if (lockNow && next.isSet) locked = true;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      pausedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final since = pausedAt;
      pausedAt = null;
      if (since != null && DateTime.now().difference(since) >= widget.grace) {
        _check(lockNow: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final show = locked && status.isSet && session.signedIn;
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        // Барнома дар зери қулф кор мекунад (паёмҳо ва ҷойгиршавӣ қатъ намешаванд), вале дида намешавад.
        Offstage(
          offstage: show,
          child: TickerMode(enabled: !show, child: widget.child),
        ),
        if (show)
          Positioned.fill(
            child: AppLockScreen(
              key: const ValueKey('app-lock-screen'),
              status: status,
              session: session,
              onUnlocked: () => setState(() => locked = false),
            ),
          ),
      ],
    );
  }
}

/// Экрани қулф: логотип, 4 нуқта, клавиатураи худӣ, изи ангушт ва «фаромӯш кардед?».
class AppLockScreen extends StatefulWidget {
  const AppLockScreen({
    super.key,
    required this.status,
    required this.session,
    required this.onUnlocked,
  });
  final AppLockStatus status;
  final Session session;
  final VoidCallback onUnlocked;

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  final pad = GlobalKey<PinPadState>();
  bool bioOn = false;
  bool forgot = false;
  String? forgotError;
  bool forgotSent = false;
  Timer? poll;
  int? lockedFor;
  Timer? countdown;

  bool get isChild => widget.session.isChild;

  @override
  void initState() {
    super.initState();
    _initBio();
  }

  @override
  void dispose() {
    poll?.cancel();
    countdown?.cancel();
    super.dispose();
  }

  Future<void> _initBio() async {
    final enabled = await AppLockService.biometricEnabled();
    if (!mounted) return;
    setState(() => bioOn = enabled && widget.status.biometric);
    if (bioOn) {
      // Мисли барномаҳои бонкӣ: изи ангушт худаш пешниҳод мешавад.
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (mounted) _bio();
    }
  }

  Future<void> _bio() async {
    if (await AppLockService.authenticate()) {
      HapticFeedback.mediumImpact();
      widget.onUnlocked();
    }
  }

  Future<String?> _submit(String pin) async {
    final result = await AppLockService.verify(pin);
    if (result.ok) {
      HapticFeedback.lightImpact();
      widget.onUnlocked();
      return null;
    }
    HapticFeedback.heavyImpact();
    if (result.lockedSeconds != null) {
      _startCountdown(result.lockedSeconds!);
      return tr('Хеле бисёр хато. {sec} сония интизор шавед.', {
        'sec': result.lockedSeconds,
      });
    }
    if (result.left != null) {
      return tr('Рамз нодуруст аст. Боз {n} кӯшиш.', {'n': result.left});
    }
    return tr('Рамз нодуруст аст.');
  }

  void _startCountdown(int seconds) {
    countdown?.cancel();
    setState(() => lockedFor = seconds);
    countdown = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      final left = (lockedFor ?? 1) - 1;
      setState(() => lockedFor = left > 0 ? left : null);
      if (left <= 0) t.cancel();
    });
  }

  Future<int?> _childId() async {
    try {
      return (await SharedPreferences.getInstance()).getInt('nigoh.child_id');
    } catch (_) {
      return null;
    }
  }

  Future<void> _sendForgot() async {
    setState(() {
      forgot = true;
      forgotError = null;
    });
    final id = await _childId();
    if (id == null) {
      setState(
        () => forgotError = tr('Телефон ҳоло бо волидайн пайваст нест.'),
      );
      return;
    }
    try {
      if (!forgotSent) await widget.session.api.appLockForgot(id);
      if (!mounted) return;
      setState(() => forgotSent = true);
      poll?.cancel();
      poll = Timer.periodic(const Duration(seconds: 5), (_) => _checkReset(id));
    } catch (error) {
      if (mounted) setState(() => forgotError = error.toString());
    }
  }

  Future<void> _checkReset(int id) async {
    try {
      final resetAt = await widget.session.api.appLockResetAt(id);
      final setAt = widget.status.setAt;
      if (resetAt != null && (setAt == null || resetAt.isAfter(setAt))) {
        poll?.cancel();
        await AppLockService.clear();
        if (mounted) widget.onUnlocked();
      }
    } catch (_) {
      // Интернет нест — дафъаи дигар боз месанҷем.
    }
  }

  Future<void> _parentRelogin() async {
    await AppLockService.clear();
    await widget.session.signOut();
    widget.onUnlocked();
  }

  @override
  Widget build(BuildContext context) {
    final name = (widget.session.user?['full_name'] ?? '')
        .toString()
        .trim()
        .split(' ')
        .first;
    return Theme(
      data: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        colorSchemeSeed: NigohDesign.blue,
      ),
      child: Material(
        color: const Color(0xFF0F1630),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF26338F), Color(0xFF141B45), Color(0xFF0B1028)],
            ),
          ),
          child: SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: forgot ? _forgotPanel() : _padPanel(name),
            ),
          ),
        ),
      ),
    );
  }

  Widget _padPanel(String name) => LayoutBuilder(
    key: const ValueKey('pad'),
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: PinPad(
          key: pad,
          header: Column(
            children: [
              const _LockLogo(),
              const SizedBox(height: 18),
              Text(
                name.isEmpty
                    ? tr('Хуш омадед')
                    : tr('Салом, {name}!', {'name': name}),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                lockedFor != null
                    ? tr('{sec} сония интизор шавед', {'sec': lockedFor})
                    : tr('Рамзи NIGOH-ро ворид кунед'),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .72),
                  fontSize: 14.5,
                ),
              ),
            ],
          ),
          enabled: lockedFor == null,
          onComplete: _submit,
          onBiometric: bioOn ? _bio : null,
          footer: TextButton(
            key: const ValueKey('app-lock-forgot'),
            onPressed: () =>
                isChild ? _sendForgot() : setState(() => forgot = true),
            child: Text(
              tr('Рамзро фаромӯш кардед?'),
              style: TextStyle(
                color: Colors.white.withValues(alpha: .85),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _forgotPanel() {
    final waiting = isChild && forgotSent && forgotError == null;
    return Center(
      key: const ValueKey('forgot'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: .1),
              ),
              child: Icon(
                isChild
                    ? Icons.family_restroom_rounded
                    : Icons.lock_reset_rounded,
                color: Colors.white,
                size: 42,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isChild
                  ? (waiting
                        ? tr('Ба волидайн хабар рафт')
                        : tr('Ба волидайн хабар медиҳем…'))
                  : tr('Рамзро бекор кардан'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              forgotError ??
                  (isChild
                      ? tr(
                          'Вақте ки волидайн дар телефони худ «Рамзи барномаро бекор кардан»-ро пахш кунанд, NIGOH худаш кушода мешавад.',
                        )
                      : tr(
                          'Аз ҳисоб бароед ва бо почта ё Google аз нав ворид шавед. Рамз бекор мешавад, ҳамаи маълумот боқӣ мемонад.',
                        )),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: forgotError != null
                    ? const Color(0xFFFFB4AB)
                    : Colors.white.withValues(alpha: .78),
                fontSize: 14.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 26),
            if (waiting)
              const SizedBox(
                width: 30,
                height: 30,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: Colors.white,
                ),
              ),
            if (isChild && forgotError != null)
              FilledButton(
                onPressed: _sendForgot,
                child: Text(tr('Аз нав кӯшиш кардан')),
              ),
            if (!isChild)
              FilledButton.icon(
                key: const ValueKey('app-lock-relogin'),
                onPressed: _parentRelogin,
                icon: const Icon(Icons.logout_rounded),
                label: Text(tr('Баромадан ва аз нав ворид шудан')),
              ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () {
                poll?.cancel();
                setState(() => forgot = false);
              },
              child: Text(
                tr('Ман рамзро ёд овардам'),
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LockLogo extends StatelessWidget {
  const _LockLogo();

  @override
  Widget build(BuildContext context) => Container(
    width: 76,
    height: 76,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const LinearGradient(
        colors: [Color(0xFF6C7BFF), Color(0xFF38A5FF)],
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF4357E0).withValues(alpha: .55),
          blurRadius: 28,
          spreadRadius: 2,
        ),
      ],
    ),
    child: const Icon(Icons.shield_moon_rounded, color: Colors.white, size: 38),
  );
}

/// Клавиатураи рақамии худӣ бо 4 нуқта — ҳам барои кушодан, ҳам барои гузоштани рамз.
class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.onComplete,
    this.header,
    this.footer,
    this.onBiometric,
    this.enabled = true,
    this.length = 4,
    this.dark = true,
  });

  /// Пас аз 4 рақам: null — қабул шуд, матн — хато (нуқтаҳо меларзанд ва тоза мешаванд).
  final Future<String?> Function(String pin) onComplete;
  final Widget? header;
  final Widget? footer;
  final VoidCallback? onBiometric;
  final bool enabled;
  final int length;
  final bool dark;

  @override
  State<PinPad> createState() => PinPadState();
}

class PinPadState extends State<PinPad> with SingleTickerProviderStateMixin {
  String pin = '';
  String? error;
  bool busy = false;
  late final AnimationController shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void dispose() {
    shake.dispose();
    super.dispose();
  }

  void reset() => setState(() {
    pin = '';
    error = null;
  });

  Future<void> _tap(String digit) async {
    if (busy || !widget.enabled || pin.length >= widget.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      pin += digit;
      error = null;
    });
    if (pin.length == widget.length) {
      busy = true;
      await Future<void>.delayed(const Duration(milliseconds: 120));
      final message = await widget.onComplete(pin);
      busy = false;
      if (!mounted) return;
      if (message == null) {
        setState(() => pin = '');
      } else {
        setState(() => error = message);
        await shake.forward(from: 0);
        if (mounted) setState(() => pin = '');
      }
    }
  }

  void _back() {
    if (busy || pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => pin = pin.substring(0, pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.dark
        ? Colors.white
        : Theme.of(context).colorScheme.onSurface;
    final errColor = widget.dark
        ? const Color(0xFFFFB4AB)
        : Theme.of(context).colorScheme.error;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
      child: Column(
        children: [
          ?widget.header,
          const SizedBox(height: 26),
          AnimatedBuilder(
            animation: shake,
            builder: (_, child) => Transform.translate(
              offset: Offset(
                math.sin(shake.value * math.pi * 6) * 14 * (1 - shake.value),
                0,
              ),
              child: child,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < widget.length; i++)
                  AnimatedContainer(
                    key: ValueKey('pin-dot-$i'),
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOutBack,
                    margin: const EdgeInsets.symmetric(horizontal: 11),
                    width: i < pin.length ? 18 : 14,
                    height: i < pin.length ? 18 : 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: error != null
                          ? errColor
                          : i < pin.length
                          ? fg
                          : Colors.transparent,
                      border: Border.all(
                        color: error != null
                            ? errColor
                            : fg.withValues(alpha: .6),
                        width: 2,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 40,
            child: Center(
              child: AnimatedOpacity(
                opacity: error == null ? 0 : 1,
                duration: const Duration(milliseconds: 180),
                child: Text(
                  error ?? '',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: errColor,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              children: [
                for (final row in const [
                  ['1', '2', '3'],
                  ['4', '5', '6'],
                  ['7', '8', '9'],
                ])
                  _row([
                    for (final d in row)
                      _Key(
                        label: d,
                        fg: fg,
                        dark: widget.dark,
                        onTap: () => _tap(d),
                      ),
                  ]),
                _row([
                  widget.onBiometric == null
                      ? const SizedBox(width: 76, height: 76)
                      : _Key(
                          key: const ValueKey('pin-bio'),
                          icon: Icons.fingerprint_rounded,
                          fg: fg,
                          dark: widget.dark,
                          plain: true,
                          semantic: tr('Изи ангушт'),
                          onTap: widget.onBiometric!,
                        ),
                  _Key(
                    label: '0',
                    fg: fg,
                    dark: widget.dark,
                    onTap: () => _tap('0'),
                  ),
                  _Key(
                    key: const ValueKey('pin-back'),
                    icon: Icons.backspace_outlined,
                    fg: fg,
                    dark: widget.dark,
                    plain: true,
                    semantic: tr('Нест кардан'),
                    onTap: _back,
                  ),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ?widget.footer,
        ],
      ),
    );
  }

  Widget _row(List<Widget> keys) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: keys,
    ),
  );
}

class _Key extends StatefulWidget {
  const _Key({
    super.key,
    this.label,
    this.icon,
    required this.fg,
    required this.dark,
    required this.onTap,
    this.plain = false,
    this.semantic,
  });
  final String? label;
  final IconData? icon;
  final Color fg;
  final bool dark;
  final bool plain;
  final String? semantic;
  final VoidCallback onTap;

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    final base = widget.dark
        ? Colors.white
        : Theme.of(context).colorScheme.primary;
    return Semantics(
      button: true,
      label: widget.semantic ?? widget.label,
      child: GestureDetector(
        key: widget.label != null ? ValueKey('pin-key-${widget.label}') : null,
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => down = true),
        onTapCancel: () => setState(() => down = false),
        onTapUp: (_) => setState(() => down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: down ? .9 : 1,
          duration: const Duration(milliseconds: 90),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.plain
                  ? (down ? base.withValues(alpha: .12) : Colors.transparent)
                  : base.withValues(
                      alpha: down ? .26 : (widget.dark ? .09 : .08),
                    ),
              border: widget.plain
                  ? null
                  : Border.all(
                      color: base.withValues(alpha: widget.dark ? .14 : .12),
                    ),
            ),
            alignment: Alignment.center,
            child: widget.icon != null
                ? Icon(
                    widget.icon,
                    color: widget.fg,
                    size: widget.icon == Icons.fingerprint_rounded ? 38 : 26,
                  )
                : Text(
                    widget.label!,
                    style: TextStyle(
                      color: widget.fg,
                      fontSize: 30,
                      fontWeight: FontWeight.w600,
                      height: 1,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Танзимоти қулф: фаъол/хомӯш, иваз кардани рамз ва изи ангушт.
class AppLockSettingsScreen extends StatefulWidget {
  const AppLockSettingsScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const AppLockSettingsScreen()),
  );

  @override
  State<AppLockSettingsScreen> createState() => _AppLockSettingsScreenState();
}

class _AppLockSettingsScreenState extends State<AppLockSettingsScreen> {
  AppLockStatus? status;
  bool bio = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final s = await AppLockService.status();
    final b = await AppLockService.biometricEnabled();
    if (mounted) {
      setState(() {
        status = s;
        bio = b;
      });
    }
  }

  Future<void> enable() async {
    final ok = await PinSetupScreen.open(context);
    if (ok == true) {
      await load();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('Қулфи барнома фаъол шуд'))));
      }
    }
  }

  Future<void> disable() async {
    final ok = await PinVerifyScreen.open(
      context,
      title: tr('Рамзи ҷориро ворид кунед'),
    );
    if (ok != true) return;
    await AppLockService.clear();
    await load();
  }

  Future<void> change() async {
    final ok = await PinVerifyScreen.open(
      context,
      title: tr('Рамзи ҷориро ворид кунед'),
    );
    if (ok != true || !mounted) return;
    if (await PinSetupScreen.open(context) == true) await load();
  }

  @override
  Widget build(BuildContext context) {
    final s = status;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Қулфи барнома'))),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF26338F), Color(0xFF4357E0)],
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.shield_moon_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          tr(
                            'Ҳангоми кушодани NIGOH рамзи 4-рақама ё изи ангушт пурсида мешавад. Касе бе шумо барномаро кушода наметавонад.',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      SwitchListTile(
                        key: const ValueKey('app-lock-switch'),
                        value: s.isSet,
                        onChanged: (on) => on ? enable() : disable(),
                        secondary: const Icon(Icons.lock_rounded),
                        title: Text(tr('Рамз ҳангоми кушодан')),
                        subtitle: Text(
                          s.isSet ? tr('Фаъол аст') : tr('Хомӯш аст'),
                        ),
                      ),
                      if (s.isSet) ...[
                        const Divider(height: 1),
                        SwitchListTile(
                          value: s.biometric && bio,
                          onChanged: s.biometric
                              ? (on) async {
                                  await AppLockService.setBiometricEnabled(on);
                                  setState(() => bio = on);
                                }
                              : null,
                          secondary: const Icon(Icons.fingerprint_rounded),
                          title: Text(tr('Изи ангушт')),
                          subtitle: Text(
                            s.biometric
                                ? tr('Барои кушодан ангушт гузоред')
                                : tr(
                                    'Аввал дар танзимоти телефон изи ангушт илова кунед',
                                  ),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.password_rounded),
                          title: Text(tr('Рамзро иваз кардан')),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: change,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  tr(
                    'Агар фарзанд рамзро фаромӯш кунад, дар экрани қулф «Рамзро фаромӯш кардед?»-ро пахш мекунад ва ба шумо хабар меояд.',
                  ),
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
    );
  }
}

/// Гузоштани рамзи нав: ду бор ворид кардан.
class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key});

  static Future<bool?> open(BuildContext context) =>
      Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => const PinSetupScreen(),
          fullscreenDialog: true,
        ),
      );

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  String? first;

  Future<String?> onPin(String pin) async {
    if (first == null) {
      if (RegExp(r'^(\d)\1{3}$').hasMatch(pin) || pin == '1234') {
        return tr('Рамзи осон аст. Рамзи дигар интихоб кунед.');
      }
      setState(() => first = pin);
      return null;
    }
    if (pin != first) {
      setState(() => first = null);
      return tr('Рамзҳо мувофиқ нестанд. Аз нав оғоз кунед.');
    }
    final ok = await AppLockService.setPin(pin);
    if (!ok) return tr('Сабт нашуд. Аз нав кӯшиш кунед.');
    if (mounted) Navigator.of(context).pop(true);
    return null;
  }

  @override
  Widget build(BuildContext context) => _DarkPinRoute(
    child: PinPad(
      key: ValueKey(first == null ? 'setup-1' : 'setup-2'),
      header: _PinHeader(
        icon: Icons.lock_outline_rounded,
        title: first == null
            ? tr('Рамзи навро гузоред')
            : tr('Рамзро боз як бор ворид кунед'),
        subtitle: tr('4 рақам, ки танҳо шумо медонед'),
      ),
      onComplete: onPin,
    ),
  );
}

/// Санҷиши рамзи ҷорӣ (пеш аз хомӯш кардан ё иваз кардан).
class PinVerifyScreen extends StatelessWidget {
  const PinVerifyScreen({super.key, required this.title});
  final String title;

  static Future<bool?> open(BuildContext context, {required String title}) =>
      Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => PinVerifyScreen(title: title),
          fullscreenDialog: true,
        ),
      );

  @override
  Widget build(BuildContext context) => _DarkPinRoute(
    child: PinPad(
      header: _PinHeader(
        icon: Icons.lock_rounded,
        title: title,
        subtitle: tr('Рамзи NIGOH'),
      ),
      onComplete: (pin) async {
        final result = await AppLockService.verify(pin);
        if (result.ok) {
          if (context.mounted) Navigator.of(context).pop(true);
          return null;
        }
        if (result.lockedSeconds != null) {
          return tr('Хеле бисёр хато. {sec} сония интизор шавед.', {
            'sec': result.lockedSeconds,
          });
        }
        return tr('Рамз нодуруст аст.');
      },
    ),
  );
}

class _PinHeader extends StatelessWidget {
  const _PinHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Icon(icon, color: Colors.white, size: 46),
      const SizedBox(height: 16),
      Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 21,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        subtitle,
        style: TextStyle(color: Colors.white.withValues(alpha: .7)),
      ),
    ],
  );
}

class _DarkPinRoute extends StatelessWidget {
  const _DarkPinRoute({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Theme(
    data: ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      colorSchemeSeed: NigohDesign.blue,
    ),
    child: Scaffold(
      backgroundColor: const Color(0xFF141B45),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
      ),
      extendBodyBehindAppBar: true,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF26338F), Color(0xFF141B45), Color(0xFF0B1028)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Center(child: child),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
