import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/session_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';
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
            subtitle: const Text('Perangkat lain akan dikeluarkan.'),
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
const _title = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);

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
      child: PhosphorIcon(icon, size: 22, color: color),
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

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await attempt(context, () async {
      final res =
          await ref.read(apiProvider).setPassword(_current.text, _next.text);
      await ref.read(sessionProvider.notifier).replaceSession(res);
    });
    if (ok && mounted) {
      showMessage(context, 'Kata sandi disimpan');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.hasPassword) ...[
              TextFormField(
                controller: _current,
                obscureText: true,
                decoration:
                    const InputDecoration(labelText: 'Kata sandi saat ini'),
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _next,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Kata sandi baru'),
              validator: (v) =>
                  (v?.length ?? 0) < 8 ? 'Minimal 8 karakter' : null,
            ),
            const SizedBox(height: 16),
            BusyButton('Simpan', onPressed: _save),
          ],
        ),
      );
}
