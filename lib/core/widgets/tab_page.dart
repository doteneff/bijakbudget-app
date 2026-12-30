import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/data_providers.dart';
import '../providers/session_provider.dart';
import '../providers/theme_provider.dart';
import 'ui.dart';

/// A scrolling tab under a frosted header. The avatar always leads to the account.
class TabPage extends ConsumerWidget {
  final String title;
  final List<Widget> children;

  /// Stays in the header while the page scrolls.
  final Widget? pinned;

  /// Avatar and book line. The account page itself needs neither.
  final bool controls;

  const TabPage(
      {super.key,
      required this.title,
      required this.children,
      this.pinned,
      this.controls = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider.select((s) => s.user));
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        titleSpacing: 12,
        flexibleSpace: const _HeaderGlass(),
        title: Row(
          children: [
            if (controls)
              Tooltip(
                message: 'Buka akun',
                child: InkResponse(
                  radius: 26,
                  onTap: () => context.go('/account'),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Avatar(
                        name: user?.name ?? '',
                        url: user?.avatarUrl,
                        radius: 20),
                  ),
                ),
              ),
            SizedBox(width: controls ? 6 : 4),
            Expanded(
              child: controls ? _TitleAndBook(title) : _title(title),
            ),
          ],
        ),
        actions: [
          const _ThemeSwitch(),
          const SizedBox(width: 8),
        ],
        bottom: pinned == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(58),
                child: Padding(
                    padding: const EdgeInsets.only(bottom: 10), child: pinned)),
      ),
      body: Builder(builder: (context) {
        final top = MediaQuery.paddingOf(context).top;
        return RefreshIndicator(
          edgeOffset: top,
          onRefresh: () async => refreshData(ref),
          child: ListView(
            padding: EdgeInsets.only(top: top + 4, bottom: dockSpace),
            children: children,
          ),
        );
      }),
    );
  }
}

Widget _title(String text) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(text, style: const TextStyle(fontSize: 18)),
    );

/// Nothing at rest; glass once content passes under the header.
class _HeaderGlass extends StatefulWidget {
  const _HeaderGlass();

  @override
  State<_HeaderGlass> createState() => _HeaderGlassState();
}

class _HeaderGlassState extends State<_HeaderGlass> {
  ScrollNotificationObserverState? _observer;
  bool _under = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _observer?.removeListener(_onScroll);
    _observer = ScrollNotificationObserver.maybeOf(context)
      ?..addListener(_onScroll);
  }

  @override
  void dispose() {
    _observer?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return;
    final under = n.metrics.extentBefore > 2;
    if (under != _under) setState(() => _under = under);
  }

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        opacity: _under ? 1 : 0,
        duration: motion(context, 180),
        child: ClipRect(
          child: BackdropFilter(
            filter: Glass.frost(20),
            child: ColoredBox(
                color: Theme.of(context)
                    .colorScheme
                    .surface
                    .withValues(alpha: 0.6),
                child: const SizedBox.expand()),
          ),
        ),
      );
}

/// The title with the open book under it. Tapping changes to the other book.
/// People without a family have one book, so they see only the title.
class _TitleAndBook extends ConsumerWidget {
  final String title;

  const _TitleAndBook(this.title);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inFamily =
        ref.watch(sessionProvider.select((s) => s.user?.familyId != null));
    if (!inFamily) return _title(title);
    final family = ref.watch(bookProvider) == Book.family;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Align(
      alignment: Alignment.centerLeft,
      child: Tooltip(
        message: family ? 'Ganti ke buku pribadi' : 'Ganti ke buku keluarga',
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => chooseBook(ref, family ? Book.personal : Book.family),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _title(title),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedSwitcher(
                    duration: motion(context, 260),
                    child: Row(
                      key: ValueKey(family),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(family ? 'Buku keluarga' : 'Buku pribadi',
                            style: TextStyle(
                                fontSize: 13,
                                height: 1.3,
                                letterSpacing: 0,
                                fontWeight: FontWeight.w600,
                                color: muted)),
                        const SizedBox(width: 4),
                        Icon(PhosphorIconsRegular.caretUpDown,
                            size: 14, color: muted),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Day or night in one tap. Following the phone's setting is still possible in the account.
class _ThemeSwitch extends ConsumerWidget {
  const _ThemeSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: dark ? 'Mode terang' : 'Mode gelap',
      onPressed: () => ref
          .read(themeModeProvider.notifier)
          .set(dark ? ThemeMode.light : ThemeMode.dark),
      icon: AnimatedSwitcher(
        duration: motion(context, 360),
        switchInCurve: glide,
        transitionBuilder: (child, t) => RotationTransition(
            turns: Tween(begin: 0.75, end: 1.0).animate(t),
            child: FadeTransition(opacity: t, child: child)),
        child: Icon(
            dark ? PhosphorIconsRegular.sun : PhosphorIconsRegular.moonStars,
            key: ValueKey(dark),
            size: 19),
      ),
    );
  }
}
