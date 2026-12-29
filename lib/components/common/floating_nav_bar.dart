import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class NavTab {
  final IconData icon;
  final String label;
  const NavTab({required this.icon, required this.label});
}

class FloatingNavBar extends StatelessWidget {
  final List<NavTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback? onAddPressed;
  final bool showAdd;

  const FloatingNavBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
    this.onAddPressed,
    this.showAdd = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tabCount = tabs.length;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    const double addSize = 60;
    const double addGap = 12;
    const double sideMargin = 24;
    const double bottomGap = 16;
    const double barHeight = 60;

    return SizedBox(
      height: barHeight + bottomGap + bottomInset,
      child: Stack(
        children: [
          // ── + button ────────────────────────────────────────────────────
          Positioned(
            right: sideMargin,
            bottom: bottomGap + bottomInset,
            child: IgnorePointer(
              ignoring: !showAdd,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: showAdd ? 1 : 0,
                child: SizedBox(
                  width: addSize,
                  height: addSize,
                  child: Container(
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.black.withValues(alpha: 0.06),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onAddPressed,
                        customBorder: const CircleBorder(),
                        child: Icon(
                          Icons.add_rounded,
                          size: 28,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Tab pill ────────────────────────────────────────────────────
          AnimatedPositioned(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            left: sideMargin,
            right: showAdd ? sideMargin + addSize + addGap : sideMargin,
            bottom: bottomGap + bottomInset,
            height: barHeight,
            child: _buildPill(context, scheme, tabCount),
          ),
        ],
      ),
    );
  }

  Widget _buildPill(BuildContext context, ColorScheme scheme, int tabCount) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              AnimatedAlign(
                alignment: Alignment(
                  tabCount == 1 ? 0 : -1 + (2 * selectedIndex) / (tabCount - 1),
                  0,
                ),
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                child: FractionallySizedBox(
                  widthFactor: 1 / tabCount,
                  heightFactor: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                ),
              ),
              Row(
                children: List.generate(tabCount, (i) {
                  final t = tabs[i];
                  final selected = i == selectedIndex;
                  return Expanded(
                    child: _NavBarItem(
                      icon: t.icon,
                      label: t.label,
                      selected: selected,
                      onTap: () => onTabSelected(i),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
