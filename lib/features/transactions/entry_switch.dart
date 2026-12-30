import 'package:flutter/material.dart';

import '../../core/widgets/motion.dart';
import '../bills/bill_form_screen.dart';
import 'transaction_form_screen.dart';

enum Entry { expense, income, bill }

/// What the + button records. Bills have their own form, so choosing one swaps
/// the page in place and keeps the amount typed so far.
class EntrySwitch extends StatelessWidget {
  final Entry selected;
  final TextEditingController amount;
  final DateTime? date;

  /// Handles a change that stays on the same form.
  final ValueChanged<Entry>? onChanged;

  const EntrySwitch(this.selected,
      {super.key, required this.amount, this.date, this.onChanged});

  @override
  Widget build(BuildContext context) => PillSwitch<Entry>(
        options: const [
          (Entry.expense, 'Pengeluaran'),
          (Entry.income, 'Pemasukan'),
          (Entry.bill, 'Tagihan'),
        ],
        selected: selected,
        onChanged: (entry) {
          if (entry == selected) return;
          if (entry != Entry.bill && selected != Entry.bill) {
            onChanged!(entry);
            return;
          }
          final typed = amount.text;
          Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
            transitionDuration: Duration.zero,
            pageBuilder: (_, __, ___) => entry == Entry.bill
                ? BillFormScreen(fromAdd: true, amount: typed, date: date)
                : TransactionFormScreen(
                    isIncome: entry == Entry.income,
                    amount: typed,
                    initialDate: date),
          ));
        },
      );
}
