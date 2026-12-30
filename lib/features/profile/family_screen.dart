import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/models.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/session_provider.dart';
import '../../core/widgets/ui.dart';

class FamilyScreen extends ConsumerStatefulWidget {
  const FamilyScreen({super.key});

  @override
  ConsumerState<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends ConsumerState<FamilyScreen> {
  final _name = TextEditingController();
  final _code = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    super.dispose();
  }

  /// Membership changes alter both the user record and the visible books.
  Future<void> _change(Future<Object?> Function() action) async {
    await attempt(context, () async {
      await action();
      await ref.read(sessionProvider.notifier).refreshUser();
      refreshData(ref);
    });
  }

  /// Joining or creating a family opens its book.
  Future<void> _enter(Future<Object?> Function() action) => _change(() async {
        await action();
        chooseBook(ref, Book.family);
        return null;
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Keluarga')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          AsyncView(
            ref.watch(familyProvider),
            onRetry: () => refreshData(ref),
            builder: (family) => family == null ? _join() : _details(family),
          ),
        ],
      ),
    );
  }

  Widget _join() {
    final api = ref.read(apiProvider);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const InkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PhosphorIcon(PhosphorIconsDuotone.usersThree,
                    size: 30, color: Colors.white),
                SizedBox(height: 36),
                Text('Satu buku untuk serumah',
                    style: TextStyle(
                        fontSize: 24,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8)),
                SizedBox(height: 6),
                Text(
                    'Keluarga punya buku anggaran bersama. Transaksi pribadi kamu tetap hanya terlihat oleh kamu.'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text('Gabung dengan kode undangan',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Kode undangan'),
          ),
          const SizedBox(height: 8),
          BusyButton('Gabung',
              onPressed: () => _enter(() => api.joinFamily(_code.text))),
          const SizedBox(height: 32),
          const Text('Atau buat keluarga baru',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nama keluarga'),
          ),
          const SizedBox(height: 8),
          BusyButton('Buat keluarga',
              outlined: true,
              onPressed: () => _enter(() => api.createFamily(_name.text))),
        ],
      ),
    );
  }

  Widget _details(FamilyGroup family) {
    final api = ref.read(apiProvider);
    final me = ref.watch(sessionProvider.select((s) => s.user));
    final isHead = me?.role == 'head';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Reveal(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: InkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(family.name,
                      style: const TextStyle(
                          fontSize: 24,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8)),
                  const SizedBox(height: 30),
                  const Text('Kode undangan'),
                  Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(family.inviteCode,
                              style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 4)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Salin kode',
                        style: IconButton.styleFrom(
                            minimumSize: const Size.square(48),
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF17121F)),
                        icon: const Icon(PhosphorIconsRegular.copy, size: 20),
                        onPressed: () async {
                          await Clipboard.setData(
                              ClipboardData(text: family.inviteCode));
                          if (mounted) showMessage(context, 'Kode disalin');
                        },
                      ),
                    ],
                  ),
                  const Text('Bagikan hanya ke anggota keluarga.'),
                ],
              ),
            ),
          ),
        ),
        if (isHead)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                  onPressed: () => _change(api.rotateInviteCode),
                  child: const Text('Buat kode baru')),
            ),
          ),
        const SectionTitle('Anggota'),
        Panel(
            child: Column(children: [
          for (final m in family.members)
            ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              leading: Avatar(name: m.name, url: m.avatarUrl),
              title: Text(m.id == me?.id ? '${m.name} (kamu)' : m.name),
              subtitle: Text(m.role == 'head' ? 'Kepala keluarga' : 'Anggota'),
              trailing: isHead && m.id != me?.id
                  ? IconButton(
                      tooltip: 'Keluarkan ${m.name}',
                      icon: const Icon(PhosphorIconsRegular.userMinus),
                      onPressed: () async {
                        final sure = await confirm(context,
                            title: 'Keluarkan anggota?',
                            message:
                                '${m.name} tidak bisa lagi melihat buku keluarga.',
                            action: 'Keluarkan');
                        if (sure) await _change(() => api.removeMember(m.id));
                      },
                    )
                  : null,
            ),
        ])),
        const SizedBox(height: 10),
        Panel(
            child: ListTile(
          leading: Icon(PhosphorIconsRegular.signOut,
              color: Theme.of(context).colorScheme.error),
          title: const Text('Keluar dari keluarga'),
          onTap: () async {
            final sure = await confirm(context,
                title: 'Keluar dari keluarga?',
                message:
                    'Transaksi di buku keluarga tetap tersimpan, tetapi kamu tidak bisa melihatnya lagi.',
                action: 'Keluar');
            if (sure) await _change(api.leaveFamily);
          },
        )),
      ],
    );
  }
}
