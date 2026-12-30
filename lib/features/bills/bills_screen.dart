import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/models.dart';
import '../../core/providers/data_providers.dart';
import '../../core/widgets/ui.dart';
import 'bill_form_screen.dart';
import 'bills_section.dart';

class BillsScreen extends ConsumerWidget {
  const BillsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    void add() => openScreen(context, const BillFormScreen());

    return Scaffold(
      appBar: AppBar(
          title: const Text('Tagihan'),
          actions: const [BookSwitch(), SizedBox(width: 16)]),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add-bill',
        tooltip: 'Tambah tagihan',
        onPressed: add,
        child: const Icon(PhosphorIconsRegular.plus),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          AsyncView(
            ref.watch(billsProvider),
            onRetry: () => refreshData(ref),
            builder: (bills) {
              if (bills.isEmpty) {
                return EmptyState(
                    'Belum ada tagihan. Catat listrik, internet, atau cicilan supaya tidak terlewat.',
                    action: 'Tambah tagihan',
                    onAction: add);
              }
              final now = DateTime.now();
              final end = DateTime(now.year, now.month, now.day + 30);
              final total = bills.fold(0.0, (sum, b) => sum + b.dueBy(end));
              final groups = <String, List<Bill>>{};
              for (final b in bills) {
                final days = b.daysUntilDue(now);
                final group = days < 0
                    ? 'Terlambat'
                    : days <= 7
                        ? '7 hari ke depan'
                        : 'Nanti';
                groups.putIfAbsent(group, () => []).add(b);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Harus dibayar dalam 30 hari',
                            style: TextStyle(color: colors.onSurfaceVariant)),
                        Money(total, size: 34),
                      ],
                    ),
                  ),
                  for (final (i, group) in groups.entries.indexed) ...[
                    SectionTitle(group.key),
                    Reveal(
                      order: i,
                      child: Panel(
                        child: Column(children: [
                          for (final b in group.value) BillTile(b)
                        ]),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
