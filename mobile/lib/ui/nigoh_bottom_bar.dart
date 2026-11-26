// Файл: панели поёни NIGOH 3 — «dock»-и шинокар бо нишондиҳандаи лағжанда.

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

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

/// Панели поёни шинокар: ҳар бахш нишона ва ном дорад, бахши интихобшуда
/// бо «капсула»-и рангаи лағжанда ҷудо мешавад.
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

  static const double height = 70;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final duration = reducedMotion(context)
        ? Duration.zero
        : const Duration(milliseconds: 320);
    final count = items.length;
    final index = selectedIndex.clamp(0, count - 1);
    final dockColor = dark
        ? scheme.surfaceContainerHigh.withValues(alpha: .86)
        : scheme.surface.withValues(alpha: .92);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: (dark ? Colors.black : scheme.primary).withValues(
                alpha: dark ? .45 : .14,
              ),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: dockColor,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(
                    alpha: dark ? .9 : .7,
                  ),
                ),
              ),
              child: Stack(
                children: [
                  // Капсулаи лағжанда зери бахши интихобшуда.
                  AnimatedAlign(
                    duration: duration,
                    curve: Curves.easeOutBack,
                    alignment: Alignment(
                      count <= 1 ? 0 : -1 + 2 * index / (count - 1),
                      0,
                    ),
                    child: FractionallySizedBox(
                      widthFactor: 1 / count,
                      heightFactor: 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 7,
                        ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(19),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                scheme.primary.withValues(alpha: .22),
                                scheme.secondary.withValues(alpha: .14),
                              ],
                            ),
                            border: Border.all(
                              color: scheme.primary.withValues(alpha: .28),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < count; i++)
                        Expanded(
                          child: _BottomBarButton(
                            item: items[i],
                            selected: index == i,
                            duration: duration,
                            onTap: () => onSelected(i),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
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
        splashColor: scheme.primary.withValues(alpha: .08),
        highlightColor: Colors.transparent,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(19),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              duration: duration,
              curve: Curves.easeOutBack,
              scale: selected ? 1.12 : 1,
              child: AnimatedSwitcher(
                duration: duration,
                child: IconTheme(
                  key: ValueKey(selected),
                  data: IconThemeData(color: foreground, size: 23),
                  child: selected ? item.selectedIcon : item.icon,
                ),
              ),
            ),
            const SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: AnimatedDefaultTextStyle(
                duration: duration,
                style: TextStyle(
                  color: foreground,
                  fontSize: 10.5,
                  height: 1,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  letterSpacing: selected ? -.1 : 0,
                ),
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
