import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/models/models.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/session_provider.dart';
import '../../core/services/api_client.dart';
import '../../core/widgets/ui.dart';
import '../assets/wallet_picker.dart';

/// Records a bill as paid. The amount can differ each time, as electricity does.
class PaySheet extends ConsumerStatefulWidget {
  final Bill bill;

  const PaySheet(this.bill, {super.key});

  @override
  ConsumerState<PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends ConsumerState<PaySheet> {
  final _form = GlobalKey<FormState>();
  late final _amount =
      TextEditingController(text: formatAmountInput(widget.bill.amount));
  late String? _assetId = widget.bill.assetId;
  DateTime _date = dateOnly(DateTime.now());

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    if (!_form.currentState!.validate()) return;
    final ok = await attempt(context, () async {
      try {
        // The bill's own wallet may have been deleted since.
        final assets = await ref.read(assetsProvider.future);
        await ref.read(apiProvider).payBill(
            ref.read(bookProvider).name, widget.bill,
            amount: parseAmount(_amount.text),
            date: _date,
            assetId: assets.any((a) => a.id == _assetId) ? _assetId : null);
      } on ApiException catch (e) {
        // Someone else in the family was first: show what they did.
        if (e.status == 409 && mounted) {
          refreshData(ref);
          Navigator.pop(context);
        }
        rethrow;
      }
    });
    if (ok && mounted) {
      refreshData(ref);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bill = widget.bill;
    final next = bill.followingDue;
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bayar ${bill.name}',
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5)),
          const SizedBox(height: 4),
          Text(next == null
              ? 'Ini cicilan terakhir.'
              : 'Berikutnya jatuh tempo ${longDate(next)}.'),
          const SizedBox(height: 14),
          AmountField(_amount),
          const SizedBox(height: 14),
          WalletPicker(
              label: 'Dibayar dari',
              selected: _assetId,
              onChanged: (id) => setState(() => _assetId = id)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(PhosphorIconsRegular.calendarBlank, size: 18),
              label: Text(longDate(_date)),
              onPressed: () async {
                final picked = await pickDate(context, 'Tanggal bayar', _date);
                if (picked != null) setState(() => _date = picked);
              },
            ),
          ),
          const SizedBox(height: 14),
          BusyButton('Catat pembayaran', onPressed: _pay),
        ],
      ),
    );
  }
}
