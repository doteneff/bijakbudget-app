import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/session_provider.dart';
import '../../core/widgets/ui.dart';

/// Enter or change the starting budget of a month.
class BudgetSheet extends ConsumerStatefulWidget {
  final DateTime month;
  final double? current;

  const BudgetSheet({super.key, required this.month, this.current});

  @override
  ConsumerState<BudgetSheet> createState() => _BudgetSheetState();
}

class _BudgetSheetState extends ConsumerState<BudgetSheet> {
  final _form = GlobalKey<FormState>();
  late final _amount =
      TextEditingController(text: formatAmountInput(widget.current ?? 0));

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final ok = await attempt(
        context,
        () => ref.read(apiProvider).setBudget(ref.read(bookProvider).name,
            apiMonth(widget.month), parseAmount(_amount.text)));
    if (ok && mounted) {
      refreshData(ref);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final family = ref.watch(bookProvider) == Book.family;
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              'Anggaran ${family ? 'keluarga ' : ''}${monthName(widget.month)}',
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          AmountField(_amount, label: 'Anggaran awal', autofocus: true),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
                'Dipakai juga untuk bulan berikutnya sampai kamu mengubahnya.'),
          ),
          const SizedBox(height: 14),
          BusyButton('Simpan', onPressed: _save),
        ],
      ),
    );
  }
}
