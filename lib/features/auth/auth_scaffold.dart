import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/session_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';

/// The sign-in screens: a gradient that fills the top edge, then the form.
class AuthScaffold extends StatelessWidget {
  final String title, subtitle;
  final List<Widget> children;

  /// Shows the app's name inside a divided budget. For the first screen people see.
  final bool showcase;
  final bool back;

  const AuthScaffold(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.children,
      this.showcase = false,
      this.back = false});

  static const _width = 440.0;

  @override
  Widget build(BuildContext context) {
    // On a wide window the gradient becomes a card instead of a banner.
    final wide = MediaQuery.sizeOf(context).width > _width + 80;
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints:
                  BoxConstraints(maxWidth: wide ? _width : double.infinity),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: wide ? 32 : 0),
                  ClipRRect(
                    borderRadius: wide
                        ? BorderRadius.circular(32)
                        : const BorderRadius.vertical(
                            bottom: Radius.circular(32)),
                    child: Aura(
                      radius: 0,
                      padding: EdgeInsets.fromLTRB(
                          24, (wide ? 0 : top) + 12, 24, 24),
                      child: _Hero(title, subtitle,
                          showcase: showcase, back: back),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    minimum: const EdgeInsets.only(bottom: 20),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                      child: Reveal(
                        order: 2,
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: children),
                      ),
                    ),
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

class _Hero extends StatelessWidget {
  final String title, subtitle;
  final bool showcase, back;

  const _Hero(this.title, this.subtitle,
      {required this.showcase, required this.back});

  @override
  Widget build(BuildContext context) {
    final align = showcase ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment:
          showcase ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        if (showcase) ...[
          const SizedBox(height: 14),
          const _BudgetArch(),
          const SizedBox(height: 16),
        ] else ...[
          SizedBox(
            height: 48,
            child: Row(
              children: [
                if (back)
                  Transform.translate(
                      offset: const Offset(-12, 0),
                      child: BackButton(
                          color: Theme.of(context).colorScheme.auraInk)),
                const Spacer(),
                Image.asset('assets/brand/mark.png',
                    height: 26, excludeFromSemantics: true),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
        Text(title,
            textAlign: align,
            style: const TextStyle(
                fontSize: 26,
                height: 1.12,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.2)),
        const SizedBox(height: 8),
        Text(subtitle,
            textAlign: align,
            style: const TextStyle(fontSize: 14, height: 1.4)),
      ],
    );
  }
}

extension on Animation<double> {
  /// Completes when a running animation stops, at either end.
  Future<void> toEnd() {
    final done = Completer<void>();
    void check(AnimationStatus status) {
      if (status.isAnimating || done.isCompleted) return;
      removeStatusListener(check);
      done.complete();
    }

    addStatusListener(check);
    return done.future;
  }
}

/// A budget split into spending categories around the app's name. The parts
/// open from the middle to both sides once, after the page itself is on screen.
class _BudgetArch extends StatefulWidget {
  const _BudgetArch();

  @override
  State<_BudgetArch> createState() => _BudgetArchState();
}

class _BudgetArchState extends State<_BudgetArch> {
  static const _mark = AssetImage('assets/brand/mark.png');

  static const _size = Size(300, 164);
  static const _radius = 122.0, _thickness = 44.0;
  static const _centre = Offset(150, 146);

  /// Category and its share of the half circle, in degrees. The shares mirror.
  static const _parts = [
    ('transport', 30.0),
    ('shopping', 35.0),
    ('food', 50.0),
    ('fun', 35.0),
    ('bills', 30.0),
  ];

  bool _started = false, _open = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _openWhenVisible();
  }

  /// The first frames at launch are slow, and the page fades in over the
  /// splash. Opening during either would hide most of the movement.
  Future<void> _openWhenVisible() async {
    final page = ModalRoute.of(context)?.animation;
    await precacheImage(_mark, context);
    await WidgetsBinding.instance.endOfFrame;
    if (page != null && page.isAnimating) {
      await page.toEnd();
    }
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) setState(() => _open = true);
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: SizedBox(
        width: double.infinity,
        height: _size.height * 0.84,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox.fromSize(
            size: _size,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: _open ? 1 : 0),
              duration: motion(context, 1100),
              curve: Curves.easeInOutCubic,
              builder: (context, t, name) => Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: _ArchPainter(t))),
                  for (final (icon, angle, _) in _arcs(t))
                    Positioned(
                      left: _centre.dx + _radius * math.cos(angle) - 11,
                      top: _centre.dy + _radius * math.sin(angle) - 11,
                      child: Opacity(
                        opacity: t,
                        child: PhosphorIcon(categoryIcon(icon),
                            size: 19, color: Colors.white),
                      ),
                    ),
                  name!,
                ],
              ),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Image(
                        image: _mark, height: 58, excludeFromSemantics: true),
                    const SizedBox(height: 8),
                    const Text('BijakBudget',
                        maxLines: 1,
                        style: TextStyle(
                            fontSize: 18,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.6)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Category, middle angle and sweep of each part, in radians.
  static Iterable<(String, double, double)> _arcs(double t) sync* {
    var start = -180.0;
    for (final (category, share) in _parts) {
      final middle = -90 + (start + share / 2 + 90) * t;
      yield (category, middle * math.pi / 180, share * t * math.pi / 180);
      start += share;
    }
  }
}

class _ArchPainter extends CustomPainter {
  final double t;

  const _ArchPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    const radius = _BudgetArchState._radius,
        thickness = _BudgetArchState._thickness;
    const corner = 12.0, gap = 5.0;
    // A thinner stroke with round joins gives each part soft corners.
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = corner * 2
      ..strokeJoin = StrokeJoin.round;
    for (final (category, middle, sweep) in _BudgetArchState._arcs(t)) {
      const outer = radius + thickness / 2 - corner;
      const inner = radius - thickness / 2 + corner;
      const inset = corner + gap / 2;
      final half = sweep / 2;
      if (half <= inset / inner) continue;
      final path = Path()
        ..arcTo(
            Rect.fromCircle(center: _BudgetArchState._centre, radius: outer),
            middle - half + inset / outer,
            2 * (half - inset / outer),
            true)
        ..arcTo(
            Rect.fromCircle(center: _BudgetArchState._centre, radius: inner),
            middle + half - inset / inner,
            -2 * (half - inset / inner),
            false)
        ..close();
      final color = assetHue(category);
      canvas
        ..drawPath(path, paint..color = color)
        ..drawPath(path, edge..color = color);
    }
  }

  @override
  bool shouldRepaint(_ArchPainter old) => old.t != t;
}

/// Google and Yahoo. The same buttons sign in and create an account.
class SocialButtons extends ConsumerWidget {
  const SocialButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.read(sessionProvider.notifier);
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget logo(String name, [Color? color]) =>
        Image.asset('assets/brand/$name.png',
            width: 20,
            height: 20,
            color: color,
            filterQuality: FilterQuality.medium,
            excludeFromSemantics: true);
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Row(children: [
            Expanded(child: Divider()),
            Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('atau')),
            Expanded(child: Divider()),
          ]),
        ),
        BusyButton('Lanjutkan dengan Google',
            outlined: true,
            icon: logo('google'),
            onPressed: () => attempt(context, session.loginWithGoogle)),
        const SizedBox(height: 10),
        BusyButton('Lanjutkan dengan Yahoo',
            outlined: true,
            // Yahoo's purple is too dark to read on black.
            icon: logo('yahoo', dark ? Colors.white : null),
            onPressed: () => attempt(context, session.loginWithYahoo)),
      ],
    );
  }
}

/// "Belum punya akun? Daftar" and its counterpart.
class AuthSwitch extends StatelessWidget {
  final String question, action;
  final VoidCallback onPressed;

  const AuthSwitch(this.question, this.action,
      {super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextButton(
      onPressed: onPressed,
      child: Text.rich(
        TextSpan(
            text: '$question ',
            style: TextStyle(
                color: colors.onSurfaceVariant, fontWeight: FontWeight.w500),
            children: [
              TextSpan(
                  text: action,
                  style: TextStyle(
                      color: colors.onSurface, fontWeight: FontWeight.w700)),
            ]),
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// A password box with a button that shows what was typed.
class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final bool isNew;
  final FormFieldValidator<String>? validator;
  final VoidCallback? onSubmitted;

  const PasswordField(this.controller,
      {super.key,
      this.label = 'Kata sandi',
      this.isNew = false,
      this.validator,
      this.onSubmitted});

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        obscureText: _hidden,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: [
          widget.isNew ? AutofillHints.newPassword : AutofillHints.password
        ],
        textInputAction: widget.onSubmitted == null
            ? TextInputAction.next
            : TextInputAction.done,
        decoration: InputDecoration(
          labelText: widget.label,
          errorMaxLines: 2,
          suffixIcon: IconButton(
            tooltip:
                _hidden ? 'Tampilkan kata sandi' : 'Sembunyikan kata sandi',
            icon: Icon(_hidden
                ? PhosphorIconsRegular.eye
                : PhosphorIconsRegular.eyeSlash),
            onPressed: () => setState(() => _hidden = !_hidden),
          ),
        ),
        validator: widget.validator,
        onFieldSubmitted: (_) => widget.onSubmitted?.call(),
      );
}

/// A new password typed twice, with its rules ticked off below. Needs a [Form] above it.
class NewPasswordFields extends StatelessWidget {
  final TextEditingController password, repeat;
  final String label;
  final VoidCallback onSubmitted;

  const NewPasswordFields(this.password, this.repeat,
      {super.key, this.label = 'Kata sandi', required this.onSubmitted});

  bool get _longEnough => password.text.length >= 8;
  bool get _same => repeat.text.isNotEmpty && repeat.text == password.text;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PasswordField(password,
              label: label,
              isNew: true,
              validator: (_) =>
                  _longEnough ? null : 'Pakai minimal 8 karakter'),
          const SizedBox(height: 12),
          PasswordField(repeat,
              label: 'Ulangi kata sandi',
              isNew: true,
              validator: (_) => _same ? null : 'Kata sandinya belum sama',
              onSubmitted: onSubmitted),
          const SizedBox(height: 14),
          ListenableBuilder(
            listenable: Listenable.merge([password, repeat]),
            builder: (context, _) => Wrap(
              spacing: 18,
              runSpacing: 6,
              children: [
                _Check('Minimal 8 karakter', _longEnough),
                _Check('Keduanya sama', _same),
              ],
            ),
          ),
        ],
      );
}

/// A password rule that ticks itself while typing.
class _Check extends StatelessWidget {
  final String label;
  final bool met;

  const _Check(this.label, this.met);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = met ? colors.income : colors.onSurfaceVariant;
    return Semantics(
      checked: met,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSwitcher(
            duration: motion(context, 240),
            child: Icon(
                met
                    ? PhosphorIconsFill.checkCircle
                    : PhosphorIconsRegular.circle,
                key: ValueKey(met),
                size: 18,
                color: color),
          ),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

String? validateEmail(String? v) =>
    RegExp(r'^\S+@\S+\.\S+$').hasMatch(v?.trim() ?? '')
        ? null
        : 'Masukkan email yang benar';
