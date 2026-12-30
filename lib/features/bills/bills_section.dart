import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/models/models.dart';
import '../../core/providers/data_providers.dart';
import '../../core/widgets/ui.dart';
import 'bill_form_screen.dart';
import 'bills_screen.dart';
import 'pay_sheet.dart';

/// "Terlambat 2 hari", "besok", or the date once it is more than a week away.
String dueText(Bill bill) {
  final now = DateTime.now();
  final days = bill.daysUntilDue(now);
  if (days < 0) return 'terlambat ${-days} hari';
  if (days == 0) return 'hari ini';
  if (days == 1) return 'besok';
  if (days <= 7) return '$days hari lagi';
  return bill.nextDue.year == now.year
      ? shortDate(bill.nextDue)
      : '${shortDate(bill.nextDue)} ${bill.nextDue.year}';
}

/// Bills on the home screen: only what is overdue or due within a week.
class BillsSection extends ConsumerWidget {
  const BillsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bills = ref.watch(billsProvider).valueOrNull;
    if (bills == null) return const SizedBox.shrink();
    final colors = Theme.of(context).colorScheme;
    if (bills.isEmpty) {
      return Column(
        children: [
          const SectionTitle('Tagihan rutin'),
          Panel(
            child: ListTile(
              leading: const PhosphorIcon(PhosphorIconsDuotone.calendarCheck),
              title: const Text('Tambah tagihan'),
              subtitle: const Text('Listrik, internet, atau cicilan'),
              trailing: const Icon(PhosphorIconsRegular.plus, size: 18),
              onTap: () => openScreen(context, const BillFormScreen()),
            ),
          ),
        ],
      );
    }
    final now = DateTime.now();
    final soon = bills.where((b) => b.daysUntilDue(now) <= 7).toList();
    final next = bills.first;
    return Column(
      children: [
        SectionTitle('Tagihan rutin',
            trailing: TextButton(
                onPressed: () => openScreen(context, const BillsScreen()),
                child: const Text('Lihat semua'))),
        Panel(
          child: soon.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      PhosphorIcon(PhosphorIconsDuotone.checkCircle,
                          color: colors.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                            'Aman untuk minggu ini. Berikutnya ${next.name}, ${dueText(next)}.'),
                      ),
                    ],
                  ),
                )
              : Column(children: [for (final b in soon) BillTile(b)]),
        ),
      ],
    );
  }
}

/// Tapping the row edits the bill; the button pays it.
class BillTile extends StatelessWidget {
  final Bill bill;

  const BillTile(this.bill, {super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final overdue = bill.daysUntilDue(DateTime.now()) < 0;
    final left = bill.paymentsLeft;
    return InkWell(
      onTap: () => openScreen(context, BillFormScreen(existing: bill)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
        child: Row(
          children: [
            CategoryBadge(bill.category?.icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(bill.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600)),
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '${rupiah(bill.amount)}, '),
                      TextSpan(
                          text: dueText(bill),
                          style: overdue
                              ? TextStyle(
                                  color: colors.error,
                                  fontWeight: FontWeight.w700)
                              : null),
                      if (left != null) TextSpan(text: ', sisa ${left}x'),
                    ]),
                    style:
                        TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: () => openSheet<void>(context, PaySheet(bill)),
              style: FilledButton.styleFrom(
                  minimumSize: const Size(56, 34),
                  textStyle: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 13,
                      fontWeight: FontWeight.w600),
                  padding: const EdgeInsets.symmetric(horizontal: 14)),
              child: const Text('Bayar'),
            ),
          ],
        ),
      ),
    );
  }
}
