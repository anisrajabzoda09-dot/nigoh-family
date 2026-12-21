// Файл: «Дар бораи барнома» — версия ва маълумоти кӯтоҳ дар бораи муаллифи NIGOH Family.
// Матн аз сервер гирифта ва дар телефон нигоҳ дошта мешавад; бе интернет матни дохилӣ нишон дода мешавад.

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/offline_cache.dart';
import '../../core/session.dart';
import '../../l10n/l10n.dart';
import '../../ui/nigoh_design.dart';
import '../auth/brand_logo.dart';

/// Маълумоти муаллиф.
class DeveloperInfo {
  const DeveloperInfo({
    required this.name,
    required this.city,
    required this.since,
  });
  final String name;
  final String city;

  /// Моҳи оғоз, масалан «2026-09».
  final String since;

  static const fallback = DeveloperInfo(
    name: 'Мунис Раҷабзода',
    city: 'Душанбе, Тоҷикистон',
    since: '2026-09',
  );

  static DeveloperInfo? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name']?.toString().trim() ?? '';
    if (name.isEmpty) return null;
    return DeveloperInfo(
      name: name,
      city: raw['city']?.toString().trim() ?? '',
      since: raw['since']?.toString().trim() ?? '',
    );
  }

  /// «аз сентябри 2026».
  String get sinceLabel {
    final parts = since.split('-');
    final year = int.tryParse(parts.first);
    final month = parts.length > 1 ? int.tryParse(parts[1]) : null;
    if (year == null) return since;
    if (month == null || month < 1 || month > 12)
      return tr('аз соли {year}', {'year': year});
    return tr('аз {month} {year}', {'month': monthName(month), 'year': year});
  }

  static String monthName(int m) => [
    tr('январи'),
    tr('феврали'),
    tr('марти'),
    tr('апрели'),
    tr('майи'),
    tr('июни'),
    tr('июли'),
    tr('августи'),
    tr('сентябри'),
    tr('октябри'),
    tr('ноябри'),
    tr('декабри'),
  ][m - 1];
}

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const AboutScreen()));

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  DeveloperInfo dev = DeveloperInfo.fallback;
  String version = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted)
        setState(() => version = '${info.version} (${info.buildNumber})');
    } catch (_) {}
    final cached = DeveloperInfo.fromJson(
      (await OfflineCache.load('about'))?.data,
    );
    if (cached != null && mounted) setState(() => dev = cached);
    if (!mounted) return;
    try {
      final data = await SessionScope.read(context).api.about();
      final fresh = DeveloperInfo.fromJson(data['developer']);
      if (fresh != null) {
        await OfflineCache.save('about', data['developer']);
        if (mounted) setState(() => dev = fresh);
      }
    } catch (_) {
      // Бе интернет — матни кэш ё дохилӣ.
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Дар бораи барнома'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const SizedBox(height: 12),
          const Center(child: BrandLogo(size: 88)),
          const SizedBox(height: 14),
          Center(
            child: Text(
              'NIGOH Family',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              version.isEmpty
                  ? tr('Назорати оилавӣ бо ғамхорӣ')
                  : tr('Версия {v}', {'v': version}),
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 22),
          Container(
            key: const ValueKey('about-developer'),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF26338F),
                  Color(0xFF4357E0),
                  Color(0xFF38A5FF),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: NigohDesign.blue.withValues(alpha: .25),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Муаллиф'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .75),
                    fontWeight: FontWeight.w600,
                    letterSpacing: .5,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white.withValues(alpha: .18),
                      child: Text(
                        dev.name.characters.first,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        dev.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (dev.city.isNotEmpty)
                  _fact(Icons.location_on_rounded, dev.city),
                if (dev.since.isNotEmpty)
                  _fact(
                    Icons.code_rounded,
                    tr('NIGOH-ро {since} месозад', {'since': dev.sinceLabel}),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                tr(
                  'NIGOH Family дар Тоҷикистон барои оилаҳо сохта шудааст: то волидайн ором бошанд ва фарзандон бехатар. Ташаккур, ки истифода мебаред — ҳар фикри шумо барномаро беҳтар мекунад.',
                ),
                style: const TextStyle(height: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              '© ${DateTime.now().year} NIGOH Family',
              style: TextStyle(color: scheme.outline, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fact(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 15.5),
          ),
        ),
      ],
    ),
  );
}
