import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/session_provider.dart';
import '../../core/services/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';
import '../auth/auth_scaffold.dart';
import 'totp_setup_screen.dart';

class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  bool? _biometricAvailable;

  @override
  void initState() {
    super.initState();
    ref.read(deviceAuthProvider).isAvailable().then((available) {
      if (mounted) setState(() => _biometricAvailable = available);
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final user = session.user;
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('Keamanan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 32),
        children: [
          Panel(
              child: SwitchListTile(
            secondary:
                const _Icon(PhosphorIconsDuotone.fingerprint, 'transport'),
            contentPadding: _inset,
            title: const Text('Kunci biometrik', style: _title),
            subtitle: Text(_biometricAvailable == false
                ? 'Daftarkan sidik jari atau wajah di perangkat terlebih dahulu.'
                : 'Minta sidik jari atau wajah saat membuka aplikasi.'),
            value: session.biometric,
            // Always possible to turn off, even if the enrolment was removed.
            onChanged: _biometricAvailable == true || session.biometric
                ? (v) => ref.read(sessionProvider.notifier).setBiometric(v)
                : null,
          )),
          const SizedBox(height: 10),
          Panel(
              child: ListTile(
            leading: const _Icon(PhosphorIconsDuotone.deviceMobile, 'shopping'),
            contentPadding: _inset,
            title: const Text('Aplikasi authenticator', style: _title),
            subtitle: Text(user.totpEnabled
                ? 'Aktif. Kode diminta setiap kali masuk.'
                : 'Google Authenticator, Microsoft Authenticator, dan sejenisnya.'),
            trailing: const Icon(PhosphorIconsRegular.caretRight),
            onTap: () => openScreen(
                context,
                user.totpEnabled
                    ? const TotpDisableScreen()
                    : const TotpSetupScreen()),
          )),
          const SizedBox(height: 10),
          Panel(
              child: ListTile(
            leading: const _Icon(PhosphorIconsDuotone.password, 'fun'),
            contentPadding: _inset,
            title: Text(
                user.hasPassword ? 'Ganti kata sandi' : 'Buat kata sandi',
                style: _title),
            subtitle: Text(user.hasPassword
                ? 'Perangkat lain akan dikeluarkan.'
                : 'Agar bisa masuk tanpa Google atau Yahoo.'),
            trailing: const Icon(PhosphorIconsRegular.caretRight),
            onTap: () => openSheet<void>(
                context, _PasswordSheet(hasPassword: user.hasPassword)),
          )),
        ],
      ),
    );
  }
}

const _inset = EdgeInsets.symmetric(horizontal: 16, vertical: 10);
const _title = TextStyle(fontSize: 14, fontWeight: FontWeight.w700);

class _Icon extends StatelessWidget {
  final IconData icon;
  final String hue;

  const _Icon(this.icon, this.hue);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = colors.category(hue);
    return CircleAvatar(
      radius: 23,
      backgroundColor: Color.alphaBlend(
          color.withValues(alpha: 0.16), colors.surfaceContainerLow),
      child: PhosphorIcon(icon, size: 19, color: color),
    );
  }
}

class _PasswordSheet extends ConsumerStatefulWidget {
  final bool hasPassword;

  const _PasswordSheet({required this.hasPassword});

  @override
  ConsumerState<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends ConsumerState<_PasswordSheet> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();

  /// Refusals from the server. A snack bar would be hidden behind the sheet.
  String? _currentError, _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _currentError = _error = null);
    if (!_form.currentState!.validate()) return;
    try {
      final res =
          await ref.read(apiProvider).setPassword(_current.text, _next.text);
      await ref.read(sessionProvider.notifier).replaceSession(res);
    } catch (e) {
      if (mounted) _explain(e);
      return;
    }
    if (mounted) {
      showMessage(context, 'Kata sandi disimpan');
      Navigator.pop(context);
    }
  }

  void _explain(Object e) {
    final message = e is ApiException ? e.message : 'Gagal. Silakan coba lagi.';
    final aboutCurrent = widget.hasPassword &&
        e is ApiException &&
        (e.status == 429 || message == 'Kata sandi saat ini salah');
    setState(() => aboutCurrent ? _currentError = message : _error = message);
    if (aboutCurrent) _form.currentState!.validate();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.hasPassword ? 'Ganti kata sandi' : 'Buat kata sandi',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
                widget.hasPassword
                    ? 'Perangkat lain akan dikeluarkan.'
                    : 'Lain kali kamu bisa masuk dengan email dan kata sandi ini. Perangkat lain akan dikeluarkan.',
                style: TextStyle(color: colors.onSurfaceVariant)),
            const SizedBox(height: 16),
            if (widget.hasPassword) ...[
              PasswordField(_current,
                  label: 'Kata sandi saat ini',
                  validator: (v) => (v?.isEmpty ?? true)
                      ? 'Masukkan kata sandi saat ini'
                      : _currentError),
              const SizedBox(height: 12),
            ],
            NewPasswordFields(_next, _repeat,
                label: 'Kata sandi baru', onSubmitted: _save),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(_error!, style: TextStyle(color: colors.error)),
              ),
            ],
            const SizedBox(height: 16),
            BusyButton('Simpan', onPressed: _save),
          ],
        ),
      ),
    );
  }
}
