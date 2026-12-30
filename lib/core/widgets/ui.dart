import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../format.dart';
import '../models/models.dart';
import '../providers/data_providers.dart';
import '../providers/session_provider.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import 'motion.dart';

export 'package:phosphor_flutter/phosphor_flutter.dart'
    show
        PhosphorIcon,
        PhosphorIconsDuotone,
        PhosphorIconsFill,
        PhosphorIconsRegular;
export 'motion.dart';

const tabular = [FontFeature.tabularFigures()];

const categoryIcons = <String, IconData>{
  'food': PhosphorIconsDuotone.forkKnife,
  'transport': PhosphorIconsDuotone.bus,
  'bills': PhosphorIconsDuotone.receipt,
  'shopping': PhosphorIconsDuotone.shoppingBag,
  'health': PhosphorIconsDuotone.heartbeat,
  'fun': PhosphorIconsDuotone.ticket,
  'education': PhosphorIconsDuotone.graduationCap,
  'home': PhosphorIconsDuotone.house,
  'salary': PhosphorIconsDuotone.money,
  'other': PhosphorIconsDuotone.shapes,
};

/// Icon and hue of each kind of asset.
const _assetLooks = <String, (IconData, String)>{
  'bank': (PhosphorIconsDuotone.bank, 'transport'),
  'cash': (PhosphorIconsDuotone.money, 'fun'),
  'ewallet': (PhosphorIconsDuotone.deviceMobile, 'health'),
  'investment': (PhosphorIconsDuotone.trendUp, 'shopping'),
  'property': (PhosphorIconsDuotone.buildings, 'home'),
  'vehicle': (PhosphorIconsDuotone.car, 'food'),
};

(IconData, String) assetLook(String type) =>
    _assetLooks[type] ?? (PhosphorIconsDuotone.shapes, 'other');

IconData categoryIcon(String? key) =>
    categoryIcons[key] ?? categoryIcons['other']!;

/// Room to scroll the last row clear of the floating dock.
const dockSpace = 120.0;

/// Rounded surface that groups related rows.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding, margin;

  const Panel(
      {super.key,
      required this.child,
      this.padding = EdgeInsets.zero,
      this.margin = const EdgeInsets.symmetric(horizontal: 16)});

  @override
  Widget build(BuildContext context) => Padding(
        padding: margin,
        child: Material(
          color: Theme.of(context).colorScheme.pane,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: Padding(padding: padding, child: child),
        ),
      );
}

class CategoryBadge extends StatelessWidget {
  final String? icon;

  const CategoryBadge(this.icon, {super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hue = colors.category(icon);
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
          color: Color.alphaBlend(
              hue.withValues(alpha: 0.15), colors.surfaceContainerLow),
          shape: BoxShape.circle),
      child: PhosphorIcon(categoryIcon(icon), color: hue, size: 19),
    );
  }
}

/// Frosted pane. Only for things that float above other content.
/// [solid] holds text and fields, so it lets less through than the dock.
class Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final bool solid;

  const Glass(
      {super.key, required this.child, this.radius = 24, this.solid = false});

  /// Blur that also lifts the colours behind, as thick glass does.
  static ImageFilter frost(double sigma) {
    const s = 1.7,
        r = 0.213 * (1 - s),
        g = 0.715 * (1 - s),
        b = 0.072 * (1 - s);
    return ImageFilter.compose(
      outer: const ColorFilter.matrix([
        r + s, g, b, 0, 0, //
        r, g + s, b, 0, 0, //
        r, g, b + s, 0, 0, //
        0, 0, 0, 1, 0,
      ]),
      inner: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
    );
  }

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      // An outer shadow, or it would show through the pane and dirty it.
      decoration: BoxDecoration(borderRadius: shape, boxShadow: [
        BoxShadow(
            color: Color(light ? 0x2917121F : 0x80000000),
            blurRadius: 28,
            blurStyle: BlurStyle.outer),
      ]),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: frost(solid ? 28 : 16),
          child: CustomPaint(
            foregroundPainter: _GlassEdge(radius, light),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: switch ((light, solid)) {
                    (true, true) => const [
                        Color(0xD6FBFAFD),
                        Color(0xB8F3F1F8)
                      ],
                    (true, false) => const [
                        Color(0x99FFFFFF),
                        Color(0x66FFFFFF)
                      ],
                    (false, true) => const [
                        Color(0xC72A2832),
                        Color(0xB3191820)
                      ],
                    (false, false) => const [
                        Color(0x993A3745),
                        Color(0x8024222B)
                      ],
                  },
                ),
              ),
              child: Material(type: MaterialType.transparency, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Light caught on the rim: bright at two corners, with a soft glow inside.
class _GlassEdge extends CustomPainter {
  final double radius;
  final bool light;

  const _GlassEdge(this.radius, this.light);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    Shader rim(double strength) => LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            for (final a in const [1.0, 0.25, 0.15, 0.7])
              Colors.white.withValues(alpha: a * strength)
          ],
          stops: const [0, 0.35, 0.65, 1],
        ).createShader(rect);
    final edge =
        RRect.fromRectAndRadius(rect.deflate(0.6), Radius.circular(radius));
    canvas.drawRRect(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3)
          ..shader = rim(light ? 0.7 : 0.14));
    canvas.drawRRect(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = rim(light ? 1 : 0.38));
  }

  @override
  bool shouldRepaint(_GlassEdge old) =>
      old.radius != radius || old.light != light;
}

/// Theme for what sits on glass: fields and buttons are panes of their own,
/// and secondary text is stronger because the background varies.
class OnGlass extends StatelessWidget {
  final Widget child;

  const OnGlass({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final light = theme.brightness == Brightness.light;
    final pane = Color(light ? 0x99FFFFFF : 0x1FFFFFFF);
    final line = Color(light ? 0x2417121F : 0x29FFFFFF);
    final input = theme.inputDecorationTheme;
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme
            .copyWith(onSurfaceVariant: Color(light ? 0xFF4B4954 : 0xFFC3C0CC)),
        inputDecorationTheme: input.copyWith(
            fillColor: pane,
            enabledBorder: (input.enabledBorder! as OutlineInputBorder)
                .copyWith(borderSide: BorderSide(color: line))),
        outlinedButtonTheme: OutlinedButtonThemeData(
            style: theme.outlinedButtonTheme.style!.copyWith(
                backgroundColor: WidgetStatePropertyAll(pane),
                side: WidgetStatePropertyAll(BorderSide(color: line)))),
      ),
      child: child,
    );
  }
}

/// Keeps the phone layout on a wide window instead of stretching it.
class PhoneFrame extends StatelessWidget {
  static const _width = 480.0;
  final Widget child;

  const PhoneFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= _width + 120) return child;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: SizedBox(
          width: _width,
          child: ClipRect(
            child: MediaQuery(
                data: media.copyWith(size: Size(_width, media.size.height)),
                child: child),
          ),
        ),
      ),
    );
  }
}

/// Soft colour behind the pages, so glass has something to bend.
class Ambient extends StatelessWidget {
  final Widget child;

  const Ambient({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    Widget glow(Alignment at, Color color) => DecoratedBox(
        decoration: BoxDecoration(
            gradient: RadialGradient(center: at, radius: 0.95, colors: [
          color.withValues(alpha: light ? 0.42 : 0.17),
          color.withValues(alpha: 0)
        ])),
        child: const SizedBox.expand());
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Stack(
        fit: StackFit.expand,
        children: [
          glow(const Alignment(-1.1, -0.9), const Color(0xFFC3B5FA)),
          glow(const Alignment(1.3, -0.1), const Color(0xFFF7C4E0)),
          glow(const Alignment(-0.7, 1.15), const Color(0xFFBFD8FF)),
          glow(const Alignment(1.1, 1.1), const Color(0xFFFFD6AE)),
          child,
        ],
      ),
    );
  }
}

/// How much of the month's budget is gone. Each level has its own gradient.
enum BudgetLevel {
  unused(
      'Belum terpakai',
      PhosphorIconsFill.sparkle,
      [Color(0xFFA5EBD0), Color(0xFFA9DCFB), Color(0xFFD5F3B8)],
      Color(0xCCE6FFD9)),
  safe(
      'Aman',
      PhosphorIconsFill.shieldCheck,
      [Color(0xFFC3B5FA), Color(0xFFF3B6DB), Color(0xFFFFD1A3)],
      Color(0xCCBFD8FF)),
  half(
      'Lewat separuh',
      PhosphorIconsFill.hourglassMedium,
      [Color(0xFFFFE27A), Color(0xFFFFD37E), Color(0xFFF9C3D3)],
      Color(0xCCFFF6C2)),
  tight(
      'Hampir habis',
      PhosphorIconsFill.warning,
      [Color(0xFFFFB35C), Color(0xFFFF9F78), Color(0xFFFFD27A)],
      Color(0xB3FFE2A8)),
  over(
      'Melebihi batas',
      PhosphorIconsFill.warningOctagon,
      [Color(0xFFFF8E84), Color(0xFFFF7F9F), Color(0xFFFFAE8A)],
      Color(0x99FFC2C9));

  final String label;
  final IconData icon;
  final List<Color> colors;
  final Color glow;

  const BudgetLevel(this.label, this.icon, this.colors, this.glow);

  static BudgetLevel of(double spent, double budget) {
    if (spent > budget) return over;
    if (spent <= 0) return unused;
    final used = spent / budget;
    return used < 0.5
        ? safe
        : used < 0.8
            ? half
            : tight;
  }
}

/// The iridescent surface. Used only for the budget, recording, and signing in.
class Aura extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final BudgetLevel level;

  const Aura(
      {super.key,
      required this.child,
      this.padding = EdgeInsets.zero,
      this.radius = 32,
      this.level = BudgetLevel.safe});

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.auraInk;
    Widget layer(Gradient gradient) => Positioned.fill(
          child: AnimatedContainer(
            duration: motion(context, 700),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(gradient: gradient),
          ),
        );
    RadialGradient glow(Alignment center, Color color, double size) =>
        RadialGradient(
            center: center,
            radius: size,
            colors: [color, color.withValues(alpha: 0)]);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        children: [
          layer(LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: level.colors)),
          layer(glow(const Alignment(1, -1), level.glow, 0.9)),
          layer(glow(const Alignment(-0.9, 1.2), const Color(0x99FFF1F6), 0.8)),
          Material(
            type: MaterialType.transparency,
            textStyle: DefaultTextStyle.of(context).style.copyWith(color: ink),
            child: Padding(padding: padding, child: child),
          ),
        ],
      ),
    );
  }
}

/// A large amount with a quieter currency sign. Shrinks rather than wraps.
class Money extends StatelessWidget {
  final double value, size;
  final Color? color;

  const Money(this.value, {super.key, required this.size, this.color});

  @override
  Widget build(BuildContext context) {
    final ink = color ?? Theme.of(context).colorScheme.onSurface;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Rolling(value, builder: (text) {
        final split = text.indexOf('Rp ') + 3;
        return Text.rich(
          TextSpan(children: [
            TextSpan(
                text: text.substring(0, split),
                style: TextStyle(
                    fontSize: size * 0.5,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w600,
                    color: ink.withValues(alpha: 0.62))),
            TextSpan(text: text.substring(split)),
          ]),
          style: TextStyle(
              fontSize: size,
              height: 1.2,
              fontWeight: FontWeight.w700,
              letterSpacing: -size * 0.035,
              fontFeatures: tabular,
              color: ink),
        );
      }),
    );
  }
}

/// The dark counterpart of [Aura]: ink with the same light glowing at its edge.
class InkCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  const InkCard(
      {super.key,
      required this.child,
      this.onTap,
      this.padding = const EdgeInsets.all(18)});

  @override
  Widget build(BuildContext context) {
    Widget glow(Alignment center, Color color, double size) => Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                  center: center,
                  radius: size,
                  colors: [color, color.withValues(alpha: 0)]),
            ),
          ),
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: ColoredBox(
        color: Theme.of(context).colorScheme.dock,
        child: Stack(
          children: [
            glow(const Alignment(1.15, -1.3), const Color(0xB3A48FF5), 0.85),
            glow(const Alignment(1.3, 0.5), const Color(0x99EE8FC6), 0.7),
            glow(const Alignment(0.75, 1.7), const Color(0x8CFFB877), 0.7),
            Material(
              type: MaterialType.transparency,
              textStyle: DefaultTextStyle.of(context)
                  .style
                  .copyWith(color: Colors.white),
              child: SizedBox(
                  width: double.infinity,
                  child: InkWell(
                      onTap: onTap,
                      child: Padding(padding: padding, child: child))),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tappable tile tinted with its own hue.
class TintCard extends StatelessWidget {
  final IconData icon;
  final Color hue;
  final String title;
  final String? subtitle;

  /// Shown large at the bottom when the tile is about an amount.
  final double? amount;
  final VoidCallback onTap;

  const TintCard(
      {super.key,
      required this.icon,
      required this.hue,
      required this.title,
      this.subtitle,
      this.amount,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Pressable(
      child: Material(
        color: Color.alphaBlend(
            hue.withValues(alpha: 0.16), colors.surfaceContainerLow),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: hue,
                  child: PhosphorIcon(icon,
                      size: 18,
                      color: colors.brightness == Brightness.light
                          ? Colors.white
                          : colors.surface),
                ),
                const SizedBox(height: 16),
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2)),
                if (subtitle != null)
                  Text(subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12.5, color: colors.onSurfaceVariant)),
                if (amount != null) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                      height: MediaQuery.textScalerOf(context).scale(25),
                      child: Money(amount!, size: 19)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pairs of equally tall tiles.
class TwoColumns extends StatelessWidget {
  final List<Widget> children;

  const TwoColumns(this.children, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i += 2)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                child: Reveal(
                  order: i ~/ 2,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: children[i]),
                        const SizedBox(width: 10),
                        Expanded(
                            child: i + 1 < children.length
                                ? children[i + 1]
                                : const SizedBox.shrink()),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

/// One total split into coloured shares. Whatever it summarises must also be listed by name.
class SplitBar extends StatelessWidget {
  final List<(double, Color)> parts;

  const SplitBar(this.parts, {super.key});

  @override
  Widget build(BuildContext context) {
    final total = parts.fold(0.0, (sum, p) => sum + p.$1);
    if (total <= 0) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: motion(context, 700),
        curve: glide,
        builder: (_, t, child) => ClipRect(
            child: Align(
                alignment: Alignment.centerLeft, widthFactor: t, child: child)),
        child: SizedBox(
          height: 34,
          child: Row(
            children: [
              for (final (value, color) in parts)
                Expanded(
                  // Very small shares keep a visible sliver.
                  flex: (value / total * 1000).round().clamp(20, 1000).toInt(),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    decoration: BoxDecoration(
                        color: color, borderRadius: BorderRadius.circular(10)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  final String label;
  final double value;
  final IconData icon;
  final Color color;
  final Color? ink;

  const StatTile(this.label, this.value,
      {super.key, required this.icon, required this.color, this.ink});

  @override
  Widget build(BuildContext context) {
    final foreground = ink ?? Theme.of(context).colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PhosphorIcon(icon, size: 18, color: foreground),
          const SizedBox(height: 14),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 12, color: foreground.withValues(alpha: 0.78))),
          const SizedBox(height: 2),
          // A fixed height keeps tiles level when a long amount shrinks.
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(23),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Rolling(value,
                  builder: (text) => Text(text,
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          fontFeatures: tabular,
                          color: foreground))),
            ),
          ),
        ],
      ),
    );
  }
}

/// Category icon inside a ring that fills towards its monthly limit.
class CategoryRing extends StatelessWidget {
  final String? icon;
  final double? value;
  final bool over;

  const CategoryRing(this.icon, {super.key, this.value, this.over = false});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hue = over ? colors.error : colors.category(icon);
    return SizedBox.square(
      dimension: 42,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (value != null)
            Positioned.fill(
              child: ExcludeSemantics(
                child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: value!.clamp(0, 1).toDouble()),
                    duration: motion(context, 800),
                    curve: glide,
                    builder: (_, v, __) => CircularProgressIndicator(
                        value: v,
                        strokeWidth: 4,
                        strokeCap: StrokeCap.round,
                        backgroundColor: colors.surfaceContainerHighest,
                        color: hue)),
              ),
            ),
          PhosphorIcon(categoryIcon(icon), color: hue, size: 18),
        ],
      ),
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Runs a request and reports failure in a snack bar. Returns whether it succeeded.
Future<bool> attempt(
    BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } catch (e) {
    if (context.mounted) {
      showMessage(
          context, e is ApiException ? e.message : 'Gagal. Silakan coba lagi.');
    }
    return false;
  }
}

Future<bool> confirm(BuildContext context,
    {required String title,
    required String message,
    required String action,
    bool danger = true}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierColor: glassBarrier,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Glass(
          solid: true,
          child: OnGlass(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3)),
                  const SizedBox(height: 6),
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Batal')),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          style: danger
                              ? FilledButton.styleFrom(
                                  backgroundColor:
                                      Theme.of(context).colorScheme.error,
                                  foregroundColor:
                                      Theme.of(context).colorScheme.onError)
                              : null,
                          child: Text(action, textAlign: TextAlign.center),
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
    ),
  );
  return result ?? false;
}

Future<void> openScreen(BuildContext context, Widget screen) =>
    Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute<void>(builder: (_) => screen));

/// A photo on black that can be pinched to zoom.
Future<void> openPhoto(
        BuildContext context, String title, ImageProvider image) =>
    openScreen(
        context,
        Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              title: Text(title, style: const TextStyle(color: Colors.white))),
          body: InteractiveViewer(
            maxScale: 6,
            child: SizedBox.expand(
                child: Image(
                    image: image,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Center(
                        child: Text('Foto tidak bisa dimuat.',
                            style: TextStyle(color: Colors.white))))),
          ),
        ));

const glassBarrier = Color(0x3317121F);

/// A pane of glass that floats above the bottom edge.
Future<T?> openSheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      showDragHandle: false,
      elevation: 0,
      backgroundColor: Colors.transparent,
      barrierColor: glassBarrier,
      builder: (context) => SafeArea(
        minimum: const EdgeInsets.all(10),
        child: Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Glass(
            radius: 28,
            solid: true,
            child: OnGlass(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 32,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: ShapeDecoration(
                          shape: const StadiumBorder(),
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.22)),
                    ),
                    Flexible(child: SingleChildScrollView(child: child)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

/// The calendar on glass. Tapping a day chooses it.
Future<DateTime?> pickDate(
        BuildContext context, String title, DateTime initial) =>
    openSheet<DateTime>(
      context,
      Builder(
        builder: (context) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            CalendarDatePicker(
              initialDate: initial,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
              onDateChanged: (d) => Navigator.pop(context, d),
            ),
          ],
        ),
      ),
    );

/// A button that shows progress and ignores taps while its action runs.
class BusyButton extends StatefulWidget {
  final String label;
  final Future<void> Function()? onPressed;
  final bool outlined;
  final Widget? icon;

  const BusyButton(this.label,
      {super.key, required this.onPressed, this.outlined = false, this.icon});

  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = _busy || widget.onPressed == null ? null : _run;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_busy)
          const SizedBox.square(
              dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
        else if (widget.icon != null)
          widget.icon!,
        if (_busy || widget.icon != null) const SizedBox(width: 10),
        Flexible(child: Text(widget.label, overflow: TextOverflow.ellipsis)),
      ],
    );
    return SizedBox(
      width: double.infinity,
      child: widget.outlined
          ? OutlinedButton(onPressed: onPressed, child: child)
          : FilledButton(onPressed: onPressed, child: child),
    );
  }
}

class AmountField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool autofocus;
  final bool required;

  /// Oversized and without a box, for a surface that already frames it.
  final bool bare;

  const AmountField(this.controller,
      {super.key,
      this.bare = false,
      this.label = 'Jumlah',
      this.autofocus = false,
      this.required = true});

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        autofocus: autofocus,
        keyboardType: TextInputType.number,
        inputFormatters: [ThousandsFormatter()],
        style: TextStyle(
            fontSize: bare ? 32 : 20,
            fontWeight: FontWeight.w700,
            letterSpacing: bare ? -1.1 : -0.4,
            fontFeatures: tabular),
        decoration: InputDecoration(
          labelText: label,
          prefixText: 'Rp ',
          floatingLabelBehavior: bare ? FloatingLabelBehavior.always : null,
          filled: !bare,
          contentPadding: bare ? const EdgeInsets.only(top: 6) : null,
          border: bare ? InputBorder.none : null,
          enabledBorder: bare ? InputBorder.none : null,
          focusedBorder: bare ? InputBorder.none : null,
          errorBorder: bare ? InputBorder.none : null,
          focusedErrorBorder: bare ? InputBorder.none : null,
        ),
        validator: (v) =>
            required && parseAmount(v ?? '') <= 0 ? 'Isi jumlahnya' : null,
      );
}

/// Six boxes for a code from email. One real field lies over them, so pasting
/// and filling in the code from a message keep working.
class CodeField extends StatefulWidget {
  final TextEditingController controller;
  final FormFieldValidator<String>? validator;

  const CodeField(this.controller, {super.key, this.validator});

  @override
  State<CodeField> createState() => _CodeFieldState();
}

class _CodeFieldState extends State<CodeField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      children: [
        ExcludeSemantics(
          child: ListenableBuilder(
            listenable: Listenable.merge([widget.controller, _focus]),
            builder: (context, _) {
              final code = widget.controller.text;
              return Row(
                children: [
                  for (var i = 0; i < 6; i++) ...[
                    if (i > 0) SizedBox(width: i == 3 ? 16 : 7),
                    Expanded(
                      child: AnimatedContainer(
                        duration: motion(context, 160),
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              width: 1.4,
                              color: _focus.hasFocus &&
                                      i == code.length.clamp(0, 5)
                                  ? colors.primary
                                  : colors.outlineVariant),
                        ),
                        child: Text(i < code.length ? code[i] : '',
                            textScaler: TextScaler.noScaling,
                            style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                fontFeatures: tabular)),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        Semantics(
            label: 'Kode',
            child: TextFormField(
              controller: widget.controller,
              focusNode: _focus,
              autofocus: true,
              showCursor: false,
              enableInteractiveSelection: false,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              style: const TextStyle(color: Colors.transparent, fontSize: 15),
              decoration: const InputDecoration(
                // A label would reserve room above the boxes.
                hintText: 'Kode',
                hintStyle: TextStyle(color: Colors.transparent),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                constraints: BoxConstraints(minHeight: 50),
              ),
              validator: widget.validator,
            )),
      ],
    );
  }
}

/// Loading, failure with retry, and data states for a fetch.
/// While newer data loads the previous stays in place, so changes glide instead of flashing.
/// A spinner that explains itself when free hosting is still waking up.
class Waiting extends StatefulWidget {
  const Waiting({super.key});

  @override
  State<Waiting> createState() => _WaitingState();
}

class _WaitingState extends State<Waiting> {
  bool _slow = false;
  late final Timer _timer =
      Timer(const Duration(seconds: 5), () => setState(() => _slow = true));

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (_slow) ...[
            const SizedBox(height: 16),
            const Text(
                'Menyiapkan server. Kalau lama tidak dipakai, ini bisa sampai satu menit.',
                textAlign: TextAlign.center),
          ],
        ],
      );
}

class AsyncView<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  const AsyncView(this.value,
      {super.key, required this.onRetry, required this.builder});

  @override
  Widget build(BuildContext context) {
    if (value.hasError) {
      final e = value.error;
      return EmptyState(
        e is ApiException ? e.message : 'Data tidak bisa dimuat.',
        action: 'Coba lagi',
        onAction: onRetry,
      );
    }
    if (!value.hasValue) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: Waiting()),
      );
    }
    // Old rows must not be tapped: they may belong to the other book.
    return IgnorePointer(
      ignoring: value.isLoading,
      child: AnimatedOpacity(
        opacity: value.isLoading ? 0.6 : 1,
        duration: motion(context, 260),
        child: builder(value.value as T),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String message;
  final String? action;
  final VoidCallback? onAction;

  const EmptyState(this.message, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
              if (action != null) ...[
                const SizedBox(height: 12),
                OutlinedButton(onPressed: onAction, child: Text(action!)),
              ],
            ],
          ),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;

  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 12, 4),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(text,
                      style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2)),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      );
}

/// Previous and next arrows around a tappable label.
class ArrowPicker extends StatelessWidget {
  final String label, previousTooltip, nextTooltip;
  final VoidCallback onPrevious, onNext;
  final VoidCallback? onTap;

  /// Names the way back to the present. Shown only while [onReset] is set.
  final String resetLabel;
  final VoidCallback? onReset;

  const ArrowPicker(
      {super.key,
      required this.label,
      required this.previousTooltip,
      required this.nextTooltip,
      required this.onPrevious,
      required this.onNext,
      this.onTap,
      this.resetLabel = 'Hari ini',
      this.onReset});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Material(
          type: MaterialType.transparency,
          child: Row(
            children: [
              IconButton(
                  onPressed: onPrevious,
                  tooltip: previousTooltip,
                  icon: const Icon(PhosphorIconsRegular.caretLeft)),
              Expanded(
                child: TextButton.icon(
                  onPressed: onTap,
                  icon: onTap == null || onReset != null
                      ? null
                      : const Icon(PhosphorIconsRegular.calendarBlank,
                          size: 16),
                  label: AnimatedSwitcher(
                      duration: motion(context, 240),
                      child: FittedBox(
                          key: ValueKey(label),
                          fit: BoxFit.scaleDown,
                          child: Text(label))),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    disabledForegroundColor:
                        Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              AnimatedSize(
                duration: motion(context, 320),
                curve: glide,
                alignment: Alignment.centerRight,
                child: onReset == null
                    ? const SizedBox(height: 48)
                    : _ResetChip(resetLabel, onReset!),
              ),
              IconButton(
                  onPressed: onNext,
                  tooltip: nextTooltip,
                  icon: const Icon(PhosphorIconsRegular.caretRight)),
            ],
          ),
        ),
      );
}

class _ResetChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _ResetChip(this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Pressable(
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: ShapeDecoration(
                    shape: const StadiumBorder(),
                    color: colors.secondaryContainer),
                child: Text(label,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: colors.onSecondaryContainer)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Personal/family switch. Shown only to users who belong to a family.
class BookSwitch extends ConsumerWidget {
  const BookSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inFamily =
        ref.watch(sessionProvider.select((s) => s.user?.familyId != null));
    if (!inFamily) return const SizedBox.shrink();
    // App bars force their height on actions; centring lets the pill keep its own.
    return Center(
        widthFactor: 1,
        child: PillSwitch<Book>(
          compact: true,
          options: const [
            (Book.personal, 'Pribadi'),
            (Book.family, 'Keluarga')
          ],
          selected: ref.watch(bookProvider),
          onChanged: (b) => chooseBook(ref, b),
        ));
  }
}

ImageProvider avatarImage(String url) =>
    NetworkImage('${ApiClient.baseUrl}$url');

class Avatar extends StatelessWidget {
  final String name;
  final String? url;
  final double radius;

  const Avatar({super.key, required this.name, this.url, this.radius = 20});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p.characters.first.toUpperCase())
        .join();
    return CircleAvatar(
      radius: radius,
      backgroundColor: colors.secondaryContainer,
      foregroundImage: url == null ? null : avatarImage(url!),
      // The initials stay visible when the photo cannot be loaded.
      onForegroundImageError: url == null ? null : (_, __) {},
      child: Text(initials,
          style: TextStyle(
              color: colors.onSecondaryContainer,
              fontSize: radius * 0.7,
              fontWeight: FontWeight.w600)),
    );
  }
}

class TransactionTile extends StatelessWidget {
  final Txn txn;
  final bool showAuthor;
  final VoidCallback onTap;

  const TransactionTile(this.txn,
      {super.key, required this.onTap, this.showAuthor = false});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final category = txn.category?.name ?? 'Tanpa kategori';
    final details = [
      if (txn.title != category) category,
      if (showAuthor && txn.memberName != null) txn.memberName!,
      if (txn.note?.isNotEmpty ?? false) txn.note!,
    ].join(', ');
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CategoryBadge(txn.category?.icon),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(txn.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600)),
                  if (details.isNotEmpty || txn.receipt != null)
                    Row(
                      children: [
                        if (txn.receipt != null) ...[
                          Icon(PhosphorIconsRegular.paperclip,
                              size: 14,
                              semanticLabel: 'Ada foto',
                              color: colors.onSurfaceVariant),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(details.isEmpty ? 'Foto' : details,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 13,
                                  color: colors.onSurfaceVariant)),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  '${txn.isIncome ? '+' : ''}${rupiah(txn.amount)}',
                  style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      fontFeatures: tabular,
                      color: txn.isIncome ? colors.income : colors.onSurface),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Four tiles in a row, for picking one of a few kinds.
class ChoiceGrid extends StatelessWidget {
  final List<Widget> children;

  const ChoiceGrid(this.children, {super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SizedBox(
          width: box.maxWidth,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final child in children)
                SizedBox(width: (box.maxWidth - 24) / 4 - 0.01, child: child),
            ],
          ),
        ),
      );
}

class ChoiceTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color hue;
  final bool selected;
  final VoidCallback onTap;

  const ChoiceTile(this.icon, this.label,
      {super.key,
      required this.hue,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            children: [
              AnimatedContainer(
                duration: motion(context, 320),
                curve: glide,
                height: 50,
                decoration: BoxDecoration(
                    color: selected
                        ? hue
                        : Color.alphaBlend(hue.withValues(alpha: 0.14),
                            colors.surfaceContainerLow),
                    borderRadius: BorderRadius.circular(selected ? 25 : 16)),
                alignment: Alignment.center,
                child: PhosphorIcon(icon,
                    size: 20,
                    color: selected ? colors.surfaceContainerLow : hue),
              ),
              const SizedBox(height: 6),
              Text(label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.25,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}
