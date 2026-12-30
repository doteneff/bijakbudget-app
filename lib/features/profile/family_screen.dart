import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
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
  Future<bool> _change(Future<Object?> Function() action) {
    return attempt(context, () async {
      await action();
      await ref.read(sessionProvider.notifier).refreshUser();
      refreshData(ref);
    });
  }

  Future<void> _newCode() async {
    final sure = await confirm(context,
        title: 'Buat kode baru?',
        message:
            'Kode lama tidak berlaku lagi. Anggota yang sudah bergabung tetap ada.',
        action: 'Buat kode',
        danger: false);
    if (!sure) return;
    if (await _change(ref.read(apiProvider).rotateInviteCode) && mounted) {
      showMessage(context, 'Kode baru siap dibagikan');
    }
  }

  /// Opens the share sheet. Where there is none, the text is copied.
  Future<void> _invite(FamilyGroup family) async {
    final text = 'Yuk atur budget bareng di keluarga "${family.name}".\n\n'
        '1. Buat akun di BijakBudget\n'
        '2. Buka Akun, Keluarga\n'
        '3. Isi kode ${family.inviteCode}';
    try {
      final result = await SharePlus.instance.share(ShareParams(text: text));
      if (result.status != ShareResultStatus.unavailable) return;
    } catch (_) {
      // Copied below instead.
    }
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) showMessage(context, 'Undangan disalin');
  }

  Widget _title(String title, String note) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(note,
                style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      );

  /// Joining or creating a family opens its book.
  Future<bool> _enter(Future<Object?> Function() action) => _change(() async {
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
                SizedBox(height: 24),
                Text('Satu buku untuk serumah',
                    style: TextStyle(
                        fontSize: 19,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8)),
                SizedBox(height: 6),
                Text(
                    'Keluarga punya buku anggaran bersama. Transaksi pribadi kamu tetap hanya terlihat oleh kamu.'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _title('Gabung dengan kode undangan',
              'Minta kode ke orang yang sudah membuat keluarga. Kodenya ada di Akun, Keluarga.'),
          TextField(
            controller: _code,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            decoration: const InputDecoration(labelText: 'Kode undangan'),
          ),
          const SizedBox(height: 8),
          BusyButton('Gabung', onPressed: () async {
            if (_code.text.trim().isEmpty) {
              return showMessage(context, 'Isi kode undangan');
            }
            await _enter(() => api.joinFamily(_code.text.trim()));
          }),
          const SizedBox(height: 28),
          _title('Atau buat keluarga baru',
              'Setelah dibuat, kamu dapat kode untuk mengajak anggota lain.'),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nama keluarga'),
          ),
          const SizedBox(height: 8),
          BusyButton('Buat keluarga', outlined: true, onPressed: () async {
            if (_name.text.trim().isEmpty) {
              return showMessage(context, 'Isi nama keluarga');
            }
            await _enter(() => api.createFamily(_name.text.trim()));
          }),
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
                          fontSize: 19,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8)),
                  const SizedBox(height: 18),
                  const Text('Kode undangan'),
                  Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(family.inviteCode,
                              style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 4)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Salin kode',
                        style: IconButton.styleFrom(
                            minimumSize: const Size.square(44),
                            backgroundColor: Colors.white24,
                            foregroundColor: Colors.white),
                        icon: const Icon(PhosphorIconsRegular.copy, size: 18),
                        onPressed: () async {
                          await Clipboard.setData(
                              ClipboardData(text: family.inviteCode));
                          if (mounted) showMessage(context, 'Kode disalin');
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF17121F)),
                      icon: const Icon(PhosphorIconsRegular.paperPlaneTilt,
                          size: 18),
                      label: const Text('Kirim undangan'),
                      onPressed: () => _invite(family),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SectionTitle('Cara mengajak anggota'),
        const Panel(
          padding: EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            children: [
              _Step(1, 'Kirim kode di atas ke anggota keluarga.'),
              _Step(2, 'Dia membuat akun BijakBudget di HP-nya.'),
              _Step(3, 'Dia membuka Akun, Keluarga, lalu mengisi kodenya.'),
            ],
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
        if (isHead) ...[
          Panel(
            child: ListTile(
              leading: const Icon(PhosphorIconsRegular.arrowsClockwise),
              title: const Text('Buat kode baru'),
              subtitle: const Text('Kode lama tidak bisa dipakai lagi'),
              onTap: _newCode,
            ),
          ),
          const SizedBox(height: 10),
        ],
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

class _Step extends StatelessWidget {
  final int number;
  final String text;

  const _Step(this.number, this.text);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: colors.secondaryContainer,
            child: Text('$number',
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.onSecondaryContainer)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
