// Файл: акс, паёми овозӣ ва стикер дар чати оила — сабти овоз (native), кэши файлҳо ва
// «пуфакча»-ҳои чат барои ҳар навъ.

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/api.dart';
import '../../l10n/l10n.dart';

/// Стикерҳои дохилии NIGOH (бе интернет, бе зеркашӣ). Дар чат ҳамчун `message_type = sticker` меравад.
const chatStickers = <String>[
  '🥰',
  '😘',
  '🤗',
  '😂',
  '😎',
  '🥳',
  '👍',
  '👏',
  '🙏',
  '💪',
  '❤️',
  '🌟',
  '🏠',
  '🚌',
  '🍽️',
  '📚',
  '⚽',
  '🎮',
  '😴',
  '😢',
  '😡',
  '🤔',
  '🎁',
  '❄️',
];

/// Навъи паёме, ки ҳоло фиристода мешавад.
enum OutgoingKind { text, sticker, image, voice }

/// Сабт ва навохтани овоз тавассути `VoiceNotes.kt`.
class VoiceService {
  VoiceService._();
  static const _channel = MethodChannel('tj.nigoh/voice');
  static bool _wired = false;

  /// Номи файле, ки ҳоло менавозад (ё null).
  static final playing = ValueNotifier<String?>(null);

  static void _wire() {
    if (_wired) return;
    _wired = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onPlayDone') playing.value = null;
    });
  }

  static Future<bool> ensurePermission() async {
    try {
      final status = await Permission.microphone.request();
      return status.isGranted;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> start() async {
    _wire();
    await stopPlay();
    try {
      return await _channel.invokeMethod<bool>('start') == true;
    } catch (_) {
      return false;
    }
  }

  /// {path, durationMs} ё null (хеле кӯтоҳ ё хато).
  static Future<({String path, int durationMs})?> stop() async {
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>('stop');
      if (raw == null) return null;
      return (
        path: raw['path'].toString(),
        durationMs: (raw['durationMs'] as num).toInt(),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancel');
    } catch (_) {}
  }

  static Future<int> amplitude() async {
    try {
      return await _channel.invokeMethod<int>('amplitude') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<bool> play(String key, String path) async {
    _wire();
    try {
      final ms = await _channel.invokeMethod<int>('play', {'path': path}) ?? -1;
      playing.value = ms >= 0 ? key : null;
      return ms >= 0;
    } catch (_) {
      playing.value = null;
      return false;
    }
  }

  static Future<void> stopPlay() async {
    playing.value = null;
    try {
      await _channel.invokeMethod<void>('stopPlay');
    } catch (_) {}
  }
}

/// Кэши файлҳои чат: дар хотира ва дар папкаи муваққатии барнома (то бе интернет ҳам кушода шаванд).
class ChatMediaCache {
  ChatMediaCache._();
  static final _memory = <String, Uint8List>{};
  static final _inflight = <String, Future<Uint8List>>{};

  static Directory get _dir =>
      Directory('${Directory.systemTemp.path}/nigoh_chat_media');

  static File fileFor(String name) => File('${_dir.path}/$name');

  static Future<Uint8List> bytes(NigohApi api, int childId, String name) {
    final hit = _memory[name];
    if (hit != null) return Future.value(hit);
    return _inflight[name] ??= _load(
      api,
      childId,
      name,
    ).whenComplete(() => _inflight.remove(name));
  }

  static Future<Uint8List> _load(NigohApi api, int childId, String name) async {
    final file = fileFor(name);
    try {
      if (await file.exists()) return _memory[name] = await file.readAsBytes();
    } catch (_) {}
    final data = Uint8List.fromList(await api.chatMediaBytes(childId, name));
    _memory[name] = data;
    try {
      await _dir.create(recursive: true);
      await file.writeAsBytes(data, flush: true);
    } catch (_) {}
    return data;
  }

  /// Файли овозиро барои MediaPlayer дар диск омода мекунад.
  static Future<String> path(NigohApi api, int childId, String name) async {
    final file = fileFor(name);
    if (!await file.exists()) {
      final data = await bytes(api, childId, name);
      await _dir.create(recursive: true);
      await file.writeAsBytes(data, flush: true);
    }
    return file.path;
  }
}

/// Сурат интихоб карда, онро то ≤ 1.4 МБ (JPEG) хурд мекунад.
Future<Uint8List?> pickChatPhoto(ImageSource source) async {
  final picker = ImagePicker();
  for (final (width, quality) in const [
    (1600.0, 78),
    (1100.0, 60),
    (800.0, 45),
  ]) {
    final file = await picker.pickImage(
      source: source,
      maxWidth: width,
      maxHeight: width,
      imageQuality: quality,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    final data = await file.readAsBytes();
    if (data.length <= 1400000) return data;
    if (source == ImageSource.camera) break; // камераро ду бор накушоем
  }
  return null;
}

String formatVoice(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// Пуфакчаи акс: аввал хира, баъд сурат; пахш — ба экрани пурра.
class ChatImageBubble extends StatelessWidget {
  const ChatImageBubble({
    super.key,
    required this.mine,
    this.api,
    this.childId,
    this.name,
    this.localBytes,
  });
  final bool mine;
  final NigohApi? api;
  final int? childId;
  final String? name;
  final Uint8List? localBytes;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final width = math.min(MediaQuery.sizeOf(context).width * .62, 260.0);
    Widget frame(Widget child) => ClipRRect(
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(18),
        topRight: const Radius.circular(18),
        bottomLeft: Radius.circular(mine ? 18 : 6),
        bottomRight: Radius.circular(mine ? 6 : 18),
      ),
      child: Container(
        width: width,
        constraints: BoxConstraints(
          minHeight: width * .6,
          maxHeight: width * 1.35,
        ),
        color: scheme.surfaceContainerHighest,
        child: child,
      ),
    );
    if (localBytes != null) {
      return frame(
        Image.memory(localBytes!, fit: BoxFit.cover, gaplessPlayback: true),
      );
    }
    return FutureBuilder<Uint8List>(
      future: ChatMediaCache.bytes(api!, childId!, name!),
      builder: (context, snap) {
        if (snap.hasData) {
          return GestureDetector(
            onTap: () => Navigator.of(context).push(
              PageRouteBuilder<void>(
                opaque: false,
                barrierColor: Colors.black,
                pageBuilder: (_, _, _) =>
                    _PhotoViewer(bytes: snap.data!, tag: name!),
              ),
            ),
            child: frame(
              Hero(
                tag: name!,
                child: Image.memory(
                  snap.data!,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              ),
            ),
          );
        }
        return frame(
          Center(
            child: snap.hasError
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.image_not_supported_outlined,
                        color: scheme.outline,
                        size: 34,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr('Сурат бор нашуд'),
                        style: TextStyle(color: scheme.outline, fontSize: 12.5),
                      ),
                    ],
                  )
                : const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
          ),
        );
      },
    );
  }
}

class _PhotoViewer extends StatelessWidget {
  const _PhotoViewer({required this.bytes, required this.tag});
  final Uint8List bytes;
  final String tag;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
    ),
    body: GestureDetector(
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0).abs() > 600) Navigator.of(context).pop();
      },
      child: Center(
        child: InteractiveViewer(
          maxScale: 5,
          child: Hero(
            tag: tag,
            child: Image.memory(bytes, fit: BoxFit.contain),
          ),
        ),
      ),
    ),
  );
}

/// Пуфакчаи паёми овозӣ: тугмаи навохтан, «мавҷ» ва дарозӣ.
class ChatVoiceBubble extends StatefulWidget {
  const ChatVoiceBubble({
    super.key,
    required this.mine,
    required this.seconds,
    this.api,
    this.childId,
    this.name,
    this.localPath,
  });
  final bool mine;
  final int seconds;
  final NigohApi? api;
  final int? childId;
  final String? name;
  final String? localPath;

  @override
  State<ChatVoiceBubble> createState() => _ChatVoiceBubbleState();
}

class _ChatVoiceBubbleState extends State<ChatVoiceBubble>
    with SingleTickerProviderStateMixin {
  bool loading = false;
  bool failed = false;
  late final AnimationController progress = AnimationController(
    vsync: this,
    duration: Duration(seconds: math.max(1, widget.seconds)),
  );

  String get key => widget.name ?? widget.localPath ?? '';

  @override
  void initState() {
    super.initState();
    VoiceService.playing.addListener(_onPlaying);
  }

  @override
  void dispose() {
    VoiceService.playing.removeListener(_onPlaying);
    if (VoiceService.playing.value == key) VoiceService.stopPlay();
    progress.dispose();
    super.dispose();
  }

  void _onPlaying() {
    if (!mounted) return;
    if (VoiceService.playing.value == key) {
      progress.forward(from: 0);
    } else {
      progress.reset();
    }
    setState(() {});
  }

  Future<void> _toggle() async {
    if (VoiceService.playing.value == key) {
      await VoiceService.stopPlay();
      return;
    }
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final path =
          widget.localPath ??
          await ChatMediaCache.path(widget.api!, widget.childId!, widget.name!);
      final ok = await VoiceService.play(key, path);
      if (!ok) failed = true;
    } catch (_) {
      failed = true;
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = widget.mine ? scheme.onPrimary : scheme.onSurface;
    final isPlaying = VoiceService.playing.value == key;
    final seed = key.hashCode;
    return Container(
      width: 230,
      padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
      decoration: BoxDecoration(
        color: widget.mine ? scheme.primary : scheme.surfaceContainerHighest,
        border: widget.mine ? null : Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(22),
          topRight: const Radius.circular(22),
          bottomLeft: Radius.circular(widget.mine ? 22 : 6),
          bottomRight: Radius.circular(widget.mine ? 6 : 22),
        ),
      ),
      child: Row(
        children: [
          Material(
            color: fg.withValues(alpha: .16),
            shape: const CircleBorder(),
            child: InkWell(
              key: ValueKey('voice-play-$key'),
              customBorder: const CircleBorder(),
              onTap: loading ? null : _toggle,
              child: SizedBox(
                width: 42,
                height: 42,
                child: loading
                    ? Padding(
                        padding: const EdgeInsets.all(11),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: fg,
                        ),
                      )
                    : Icon(
                        failed
                            ? Icons.error_outline_rounded
                            : isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: fg,
                        size: 26,
                      ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AnimatedBuilder(
              animation: progress,
              builder: (_, _) => CustomPaint(
                size: const Size(double.infinity, 30),
                painter: _WavePainter(
                  seed: seed,
                  color: fg,
                  progress: isPlaying ? progress.value : 0,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formatVoice(widget.seconds),
            style: TextStyle(
              color: fg,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.seed,
    required this.color,
    required this.progress,
  });
  final int seed;
  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    const bars = 26;
    final gap = size.width / bars;
    for (var i = 0; i < bars; i++) {
      final h = size.height * (.25 + rnd.nextDouble() * .75);
      final x = i * gap + gap / 2;
      final played = i / bars < progress;
      final paint = Paint()
        ..color = color.withValues(alpha: played ? 1 : .42)
        ..strokeWidth = math.max(2, gap * .5)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(x, (size.height - h) / 2),
        Offset(x, (size.height + h) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.progress != progress || old.color != color;
}

/// Стикер: эмодзии калон бо ҷаҳиши нарм.
class ChatStickerBubble extends StatefulWidget {
  const ChatStickerBubble({super.key, required this.sticker});
  final String sticker;

  @override
  State<ChatStickerBubble> createState() => _ChatStickerBubbleState();
}

class _ChatStickerBubbleState extends State<ChatStickerBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  )..forward();

  @override
  void dispose() {
    pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: CurvedAnimation(parent: pop, curve: Curves.elasticOut),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
      child: Text(
        widget.sticker,
        style: const TextStyle(fontSize: 76, height: 1.1),
      ),
    ),
  );
}

/// Панели интихоби стикер.
Future<String?> showStickerSheet(BuildContext context) =>
    showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                child: Text(
                  tr('Стикерҳо'),
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
              ),
              Flexible(
                child: GridView.count(
                  crossAxisCount: 6,
                  shrinkWrap: true,
                  children: [
                    for (final s in chatStickers)
                      InkWell(
                        key: ValueKey('sticker-$s'),
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => Navigator.pop(sheetContext, s),
                        child: Center(
                          child: Text(s, style: const TextStyle(fontSize: 34)),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

/// Панели «+»: акс аз камера, акс аз галерея ё стикер.
Future<String?> showAttachSheet(BuildContext context) =>
    showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        Widget option(String value, IconData icon, Color color, String label) =>
            Expanded(
              child: InkWell(
                key: ValueKey('attach-$value'),
                borderRadius: BorderRadius.circular(18),
                onTap: () => Navigator.pop(sheetContext, value),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: color.withValues(alpha: .14),
                        child: Icon(icon, color: color, size: 28),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
            child: Row(
              children: [
                option(
                  'camera',
                  Icons.photo_camera_rounded,
                  const Color(0xFF4357E0),
                  tr('Камера'),
                ),
                option(
                  'gallery',
                  Icons.photo_library_rounded,
                  const Color(0xFF19B88A),
                  tr('Галерея'),
                ),
                option(
                  'sticker',
                  Icons.emoji_emotions_rounded,
                  const Color(0xFFFFB020),
                  tr('Стикер'),
                ),
              ],
            ),
          ),
        );
      },
    );

/// Сатри сабти овоз: нуқтаи сурх, вақт, «бекор» ва «фиристодан».
class VoiceRecorderBar extends StatefulWidget {
  const VoiceRecorderBar({
    super.key,
    required this.onDone,
    required this.onCancel,
  });
  final void Function(String path, int seconds) onDone;
  final VoidCallback onCancel;

  @override
  State<VoiceRecorderBar> createState() => _VoiceRecorderBarState();
}

class _VoiceRecorderBarState extends State<VoiceRecorderBar>
    with SingleTickerProviderStateMixin {
  final started = DateTime.now();
  Timer? tick;
  double level = 0;
  late final AnimationController blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    tick = Timer.periodic(const Duration(milliseconds: 150), (_) async {
      final amp = await VoiceService.amplitude();
      if (!mounted) return;
      setState(() => level = (amp / 18000).clamp(0, 1).toDouble());
      if (DateTime.now().difference(started).inSeconds >= 120) _finish();
    });
  }

  @override
  void dispose() {
    tick?.cancel();
    blink.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    tick?.cancel();
    final result = await VoiceService.stop();
    if (!mounted) return;
    if (result == null) {
      widget.onCancel();
      return;
    }
    widget.onDone(
      result.path,
      (result.durationMs / 1000).round().clamp(1, 120),
    );
  }

  Future<void> _cancel() async {
    tick?.cancel();
    await VoiceService.cancel();
    widget.onCancel();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final secs = DateTime.now().difference(started).inSeconds;
    return Row(
      children: [
        IconButton(
          key: const ValueKey('voice-cancel'),
          tooltip: tr('Бекор'),
          onPressed: _cancel,
          icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
        ),
        FadeTransition(
          opacity: blink,
          child: const Icon(Icons.circle, color: Colors.red, size: 12),
        ),
        const SizedBox(width: 8),
        Text(
          formatVoice(secs),
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: .08 + level * .92,
              minHeight: 8,
              backgroundColor: scheme.surfaceContainerHighest,
              color: Colors.red.shade400,
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          key: const ValueKey('voice-send'),
          tooltip: tr('Фиристодан'),
          onPressed: _finish,
          icon: const Icon(Icons.send_rounded),
        ),
      ],
    );
  }
}
