import 'dart:math' show min;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';
import '../transactions/transaction_form_screen.dart';

const _tabs = [
  ('Beranda', PhosphorIconsRegular.house, PhosphorIconsFill.house),
  ('Transaksi', PhosphorIconsRegular.receipt, PhosphorIconsFill.receipt),
  ('Laporan', PhosphorIconsRegular.chartBar, PhosphorIconsFill.chartBar),
  ('Aset', PhosphorIconsRegular.wallet, PhosphorIconsFill.wallet),
  ('Akun', PhosphorIconsRegular.user, PhosphorIconsFill.user),
];

/// Glass dock with the tabs, beside the button that records a transaction from any tab.
/// The dock only folds into one button, or unfolds again, when it is tapped.
class HomeShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell shell;

  const HomeShell(this.shell, {super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  bool _open = true;

  void _setOpen(bool open) {
    if (_open != open) setState(() => _open = open);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shell = widget.shell;
    return Scaffold(
      extendBody: true,
      body: Ambient(child: shell),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: _Dock(
                index: shell.currentIndex,
                open: _open,
                onOpen: _setOpen,
                onSelect: shell.goBranch,
              ),
            ),
            const SizedBox(width: 10),
            Pressable(
              child: Tooltip(
                message: 'Catat transaksi',
                child: Aura(
                  radius: 28,
                  child: Builder(
                    builder: (button) => SizedBox.square(
                      dimension: 56,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        // From Home the new entry falls on the day being viewed.
                        onTap: () => openFrom(
                            button,
                            TransactionFormScreen(
                                initialDate: shell.currentIndex == 0
                                    ? ref.read(selectedDateProvider)
                                    : null)),
                        child: Icon(PhosphorIconsRegular.plus,
                            size: 24, color: colors.auraInk),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dock extends StatelessWidget {
  static const _size = 56.0, _inset = 5.0, _fold = 32.0;
  final int index;
  final bool open;
  final ValueChanged<bool> onOpen;
  final ValueChanged<int> onSelect;

  const _Dock(
      {required this.index,
      required this.open,
      required this.onOpen,
      required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, box) {
      final full = box.maxWidth;
      final cell = (full - 2 * _inset - _fold) / _tabs.length;
      final tabs = Padding(
        padding: const EdgeInsets.fromLTRB(_inset, 0, _inset + _fold, 0),
        child: Stack(
          children: [
            Positioned.fill(
              child: SlidingThumb(
                index: index,
                count: _tabs.length,
                child: Center(
                  // A lens in the glass, not a solid button.
                  child: Container(
                    width: min(52, cell),
                    height: 40,
                    decoration: ShapeDecoration(
                        shape: StadiumBorder(
                            side: BorderSide(
                                color: Colors.white.withValues(
                                    alpha: colors.brightness == Brightness.light
                                        ? 0.8
                                        : 0.16))),
                        color: colors.onSurface.withValues(alpha: 0.12)),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final (i, tab) in _tabs.indexed)
                  Expanded(
                      child: _Tab(tab,
                          selected: i == index, onTap: () => onSelect(i))),
              ],
            ),
          ],
        ),
      );
      return TweenAnimationBuilder<double>(
        tween: Tween(end: open ? 1 : 0),
        duration: motion(context, 420),
        curve: Curves.easeInOutCubicEmphasized,
        child: tabs,
        builder: (context, t, child) {
          // Folding slides the current tab into the middle of what remains.
          final shift = (_inset + cell * (index + 0.5) - _size / 2) * (1 - t);
          return Align(
            alignment: Alignment.centerLeft,
            heightFactor: 1,
            child: Glass(
              radius: _size / 2,
              child: SizedBox(
                width: _size + (full - _size) * t,
                height: _size,
                child: Stack(
                  children: [
                    Positioned(
                      left: -shift,
                      top: 0,
                      width: full,
                      height: _size,
                      child: ExcludeSemantics(excluding: !open, child: child),
                    ),
                    if (!open)
                      Positioned.fill(
                        child: Tooltip(
                          message: 'Tampilkan menu',
                          child: InkWell(
                              customBorder: const StadiumBorder(),
                              onTap: () => onOpen(true)),
                        ),
                      )
                    else
                      Positioned(
                        right: 2,
                        top: 0,
                        width: _fold + 2,
                        height: _size,
                        child: Tooltip(
                          message: 'Sembunyikan menu',
                          child: InkResponse(
                            radius: 26,
                            onTap: () => onOpen(false),
                            child: Icon(PhosphorIconsRegular.caretLeft,
                                size: 17, color: colors.onSurfaceVariant),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    });
  }
}

class _Tab extends StatelessWidget {
  final (String, IconData, IconData) tab;
  final bool selected;
  final VoidCallback onTap;

  const _Tab(this.tab, {required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (label, icon, selectedIcon) = tab;
    return Semantics(
      button: true,
      selected: selected,
      child: Tooltip(
        message: label,
        child: InkResponse(
          radius: 30,
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: AnimatedSwitcher(
              duration: motion(context, 240),
              child: Icon(selected ? selectedIcon : icon,
                  key: ValueKey(selected),
                  size: 21,
                  color: selected ? colors.onSurface : colors.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}
