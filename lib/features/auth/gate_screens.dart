import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/session_provider.dart';
import '../../core/widgets/ui.dart';
import 'auth_scaffold.dart';

/// Shown while the stored session is checked, with a retry when the server is unreachable.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(
        sessionProvider.select((s) => s.status == SessionStatus.offline));
    if (!offline) {
      return const Scaffold(
          body: Padding(
              padding: EdgeInsets.all(40), child: Center(child: Waiting())));
    }
    final session = ref.read(sessionProvider.notifier);
    return AuthScaffold(
      title: 'Server tidak terjangkau',
      subtitle: 'Periksa koneksi internet, lalu coba lagi.',
      children: [
        BusyButton('Coba lagi', onPressed: session.restore),
        TextButton(onPressed: session.signOut, child: const Text('Keluar')),
      ],
    );
  }
}

/// Covers the app until the device check succeeds.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => ref.read(sessionProvider.notifier).unlock());
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.read(sessionProvider.notifier);
    return AuthScaffold(
      title: 'Terkunci',
      subtitle: 'Gunakan sidik jari, wajah, atau PIN perangkat.',
      children: [
        BusyButton('Buka kunci', onPressed: session.unlock),
        TextButton(
            onPressed: session.signOut, child: const Text('Keluar dari akun')),
      ],
    );
  }
}
