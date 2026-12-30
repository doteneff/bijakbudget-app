import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/models/models.dart';
import '../../core/providers/session_provider.dart';
import '../../core/widgets/ui.dart';

/// Links an authenticator app: show the secret, confirm a code, then show recovery codes.
class TotpSetupScreen extends ConsumerStatefulWidget {
  const TotpSetupScreen({super.key});

  @override
  ConsumerState<TotpSetupScreen> createState() => _TotpSetupScreenState();
}

class _TotpSetupScreenState extends ConsumerState<TotpSetupScreen> {
  final _code = TextEditingController();
  late Future<Json> _setup = ref.read(apiProvider).setupTotp();
  List<String>? _recoveryCodes;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _enable() => attempt(context, () async {
        final res = await ref.read(apiProvider).enableTotp(_code.text);
        // Saved first: the previous token stopped working the moment 2FA turned on.
        await ref.read(sessionProvider.notifier).replaceSession(res);
        if (mounted) {
          setState(() =>
              _recoveryCodes = (res['recoveryCodes'] as List).cast<String>());
        }
      });

  Future<void> _copy(String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) showMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final codes = _recoveryCodes;
    return PopScope(
      // Recovery codes are shown only once, so leaving needs the explicit button.
      canPop: codes == null,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Authenticator'),
          automaticallyImplyLeading: codes == null,
        ),
        body: codes != null ? _recovery(codes) : _link(),
      ),
    );
  }

  Widget _link() => FutureBuilder<Json>(
        future: _setup,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EmptyState('${snapshot.error}',
                action: 'Coba lagi',
                onAction: () =>
                    setState(() => _setup = ref.read(apiProvider).setupTotp()));
          }
          final data = snapshot.data;
          if (data == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final secret = data['secret'] as String;
          final url = data['otpauthUrl'] as String;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                  '1. Pindai kode QR ini dengan Google Authenticator, Microsoft Authenticator, atau aplikasi sejenis.'),
              const SizedBox(height: 14),
              Center(
                child: QrImageView(
                    data: url,
                    size: 200,
                    backgroundColor: Colors.white,
                    semanticsLabel: 'Kode QR authenticator'),
              ),
              const SizedBox(height: 12),
              BusyButton('Buka di aplikasi authenticator', outlined: true,
                  onPressed: () async {
                var opened = false;
                try {
                  opened = await launchUrl(Uri.parse(url),
                      mode: LaunchMode.externalApplication);
                } catch (_) {}
                if (!opened && context.mounted) {
                  showMessage(
                      context, 'Tidak ada aplikasi authenticator terpasang');
                }
              }),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Atau masukkan kunci ini manual'),
                subtitle: SelectableText(secret),
                trailing: IconButton(
                    tooltip: 'Salin kunci',
                    icon: const Icon(PhosphorIconsRegular.copy),
                    onPressed: () => _copy(secret, 'Kunci disalin')),
              ),
              const SizedBox(height: 14),
              const Text('2. Masukkan 6 angka yang muncul.'),
              const SizedBox(height: 8),
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: const InputDecoration(labelText: 'Kode'),
              ),
              const SizedBox(height: 14),
              BusyButton('Aktifkan', onPressed: _enable),
            ],
          );
        },
      );

  Widget _recovery(List<String> codes) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Verifikasi dua langkah aktif.',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text(
              'Simpan kode pemulihan ini. Masing-masing bisa dipakai sekali jika ponsel kamu hilang, dan tidak akan ditampilkan lagi.'),
          const SizedBox(height: 14),
          SelectableText(codes.join('\n'),
              style: const TextStyle(
                  fontFamily: 'monospace', fontSize: 16, height: 1.8)),
          const SizedBox(height: 14),
          BusyButton('Salin semua',
              outlined: true,
              onPressed: () => _copy(codes.join('\n'), 'Kode disalin')),
          const SizedBox(height: 8),
          FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Sudah saya simpan')),
        ],
      );
}

class TotpDisableScreen extends ConsumerStatefulWidget {
  const TotpDisableScreen({super.key});

  @override
  ConsumerState<TotpDisableScreen> createState() => _TotpDisableScreenState();
}

class _TotpDisableScreenState extends ConsumerState<TotpDisableScreen> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _disable() async {
    final ok = await attempt(context, () async {
      final res = await ref.read(apiProvider).disableTotp(_code.text);
      await ref.read(sessionProvider.notifier).replaceSession(res);
    });
    if (ok && mounted) {
      showMessage(context, 'Verifikasi dua langkah dimatikan');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Authenticator')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
                'Untuk mematikan, masukkan kode dari authenticator atau kode pemulihan.'),
            const SizedBox(height: 14),
            TextField(
              controller: _code,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Kode'),
            ),
            const SizedBox(height: 14),
            BusyButton('Matikan verifikasi dua langkah', onPressed: _disable),
          ],
        ),
      );
}
