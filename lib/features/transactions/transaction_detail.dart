import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/models/models.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/session_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';
import 'transaction_form_screen.dart';

/// Reads one transaction, with its whole note and photo. Changing it takes a further tap.
class TransactionDetail extends ConsumerWidget {
  final Txn txn;

  const TransactionDetail(this.txn, {super.key});

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final sure = await confirm(context,
        title: 'Hapus transaksi?',
        message: '${txn.title}, ${rupiah(txn.amount)}',
        action: 'Hapus');
    if (!sure || !context.mounted) return;
    final ok = await attempt(
        context,
        () => ref
            .read(apiProvider)
            .delete('transactions', ref.read(bookProvider).name, txn.id));
    if (ok && context.mounted) {
      refreshData(ref);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final note = txn.note?.trim() ?? '';
    Widget fact(IconData icon, String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              PhosphorIcon(icon, size: 20, color: colors.onSurfaceVariant),
              const SizedBox(width: 12),
              Text(label, style: TextStyle(color: colors.onSurfaceVariant)),
              const SizedBox(width: 16),
              Expanded(
                child: Text(value,
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CategoryBadge(txn.category?.icon),
            const SizedBox(width: 12),
            Expanded(
              child: Text(txn.title,
                  style: const TextStyle(
                      fontSize: 20,
                      height: 1.25,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5)),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(txn.isIncome ? 'Pemasukan' : 'Pengeluaran',
            style: TextStyle(color: colors.onSurfaceVariant)),
        Money(txn.amount,
            size: 44, color: txn.isIncome ? colors.income : colors.onSurface),
        const SizedBox(height: 10),
        fact(PhosphorIconsRegular.tag, 'Kategori',
            txn.category?.name ?? 'Tanpa kategori'),
        fact(PhosphorIconsRegular.calendarBlank, 'Tanggal', longDate(txn.date)),
        if (txn.memberName != null)
          fact(PhosphorIconsRegular.user, 'Dicatat oleh', txn.memberName!),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
          decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(24)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Catatan',
                  style:
                      TextStyle(fontSize: 13, color: colors.onSurfaceVariant)),
              const SizedBox(height: 4),
              SelectableText(note.isEmpty ? 'Tidak ada catatan' : note,
                  style: TextStyle(
                      fontSize: 16,
                      height: 1.45,
                      color: note.isEmpty ? colors.onSurfaceVariant : null)),
            ],
          ),
        ),
        if (txn.receipt != null) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            width: double.infinity,
            child: ref
                .watch(receiptProvider((id: txn.id, key: txn.receipt!)))
                .when(
                  data: (bytes) => ReceiptPhoto(bytes),
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => const Center(
                      child: Text('Foto tidak bisa dimuat. Coba lagi nanti.')),
                ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: colors.error),
                onPressed: () => _delete(context, ref),
                icon: const Icon(PhosphorIconsRegular.trash, size: 20),
                label: const Text('Hapus'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: () {
                  final root = Navigator.of(context, rootNavigator: true);
                  root.pop();
                  root.push(MaterialPageRoute<void>(
                      builder: (_) => TransactionFormScreen(existing: txn)));
                },
                icon: const Icon(PhosphorIconsRegular.pencilSimple, size: 20),
                label: const Text('Ubah'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A cropped photo that opens in full, where it can be zoomed to read small print.
class ReceiptPhoto extends StatelessWidget {
  final Uint8List bytes;

  const ReceiptPhoto(this.bytes, {super.key});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Lihat foto',
      child: Material(
        clipBehavior: Clip.antiAlias,
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        child: Ink.image(
          image: MemoryImage(bytes),
          fit: BoxFit.cover,
          onImageError: (_, __) {},
          child: InkWell(
              onTap: () => openScreen(
                  context,
                  Scaffold(
                    backgroundColor: Colors.black,
                    appBar: AppBar(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        title: const Text('Foto struk')),
                    body: InteractiveViewer(
                      maxScale: 6,
                      child: SizedBox.expand(
                          child: Image.memory(bytes, fit: BoxFit.contain)),
                    ),
                  ))),
        ),
      ),
    );
  }
}
