// Файл: панели поёни NIGOH — сафеди ҳамвор бо тугмаи мудаввари барҷаста дар мобайн.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'widgets.dart';

class NigohBottomBarItem {
  const NigohBottomBarItem({
    this.key,
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final Key? key;
  final Widget icon;
  final Widget selectedIcon;
  final String label;
}

/// Панели поён: ҳар бахш нишона ва ном дорад; агар шумораи бахшҳо тоқ бошад,
/// бахши мобайнӣ ҳамчун тугмаи мудаввари рангаи барҷаста кашида мешавад.
class NigohBottomBar extends StatelessWidget {
  const NigohBottomBar({
    super.key,
    required this.selectedIndex,
    required this.items,
    required this.onSelected,
  });

  final int selectedIndex;
  final List<NigohBottomBarItem> items;
  final ValueChanged<int> onSelected;

  /// Ҳангоми иваз кардани бахш телефон каме меларзад (ҳисси тугмаи воқеӣ).
  void _select(int i) {
    if (i != selectedIndex) HapticFeedback.selectionClick();
    onSelected(i);
  }

  static const double height = 68;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final duration = reducedMotion(context)
        ? Duration.zero
        : const Duration(milliseconds: 240);
    final count = items.length;
    final center = count.isOdd && count >= 3 ? count ~/ 2 : -1;
    return Container(
      decoration: BoxDecoration(
        color: dark ? scheme.surfaceContainerHigh : scheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: dark
            ? Border(top: BorderSide(color: scheme.outlineVariant))
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .35 : .07),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              for (var i = 0; i < count; i++)
                Expanded(
                  child: i == center
                      ? _CenterButton(
                          item: items[i],
                          selected: selectedIndex == i,
                          duration: duration,
                          onTap: () => _select(i),
                        )
                      : _BottomBarButton(
                          item: items[i],
                          selected: selectedIndex == i,
                          duration: duration,
                          onTap: () => _select(i),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomBarButton extends StatelessWidget {
  const _BottomBarButton({
    required this.item,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final NigohBottomBarItem item;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      key: item.key,
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        highlightColor: Colors.transparent,
        splashColor: scheme.primary.withValues(alpha: .06),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: duration,
              child: IconTheme(
                key: ValueKey(selected),
                data: IconThemeData(color: foreground, size: 24),
                child: selected ? item.selectedIcon : item.icon,
              ),
            ),
            const SizedBox(height: 4),
            _Label(item.label, foreground, selected, duration),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: duration,
              width: selected ? 16 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Тугмаи мобайнии мудаввар — мисли «+»-и барномаҳои бонкӣ.
class _CenterButton extends StatelessWidget {
  const _CenterButton({
    required this.item,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final NigohBottomBarItem item;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      key: item.key,
      button: true,
      selected: selected,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              duration: duration,
              scale: selected ? 1.06 : 1,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      scheme.primary,
                      Color.lerp(scheme.primary, scheme.secondary, .45)!,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: .35),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: IconTheme(
                  data: IconThemeData(color: scheme.onPrimary, size: 23),
                  child: selected ? item.selectedIcon : item.icon,
                ),
              ),
            ),
            const SizedBox(height: 3),
            _Label(
              item.label,
              selected ? scheme.primary : scheme.onSurfaceVariant,
              selected,
              duration,
            ),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, this.color, this.selected, this.duration);
  final String text;
  final Color color;
  final bool selected;
  final Duration duration;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: AnimatedDefaultTextStyle(
      duration: duration,
      style: TextStyle(
        color: color,
        fontSize: 10.5,
        height: 1,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.fade,
        softWrap: false,
        textAlign: TextAlign.center,
      ),
    ),
  );
}
