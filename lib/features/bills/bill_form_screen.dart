import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/models/models.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/session_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';
import '../assets/wallet_picker.dart';
import '../categories/category_picker.dart';
import '../transactions/entry_switch.dart';

class BillFormScreen extends ConsumerStatefulWidget {
  final Bill? existing;

  /// Opened from the + button, next to expense and income.
  final bool fromAdd;
  final String amount;
  final DateTime? date;

  const BillFormScreen(
      {super.key,
      this.existing,
      this.fromAdd = false,
      this.amount = '',
      this.date});

  @override
  ConsumerState<BillFormScreen> createState() => _BillFormScreenState();
}

class _BillFormScreenState extends ConsumerState<BillFormScreen> {
  final _form = GlobalKey<FormState>();
  late final Bill? _old = widget.existing;
  late final _name = TextEditingController(text: _old?.name ?? '');
  late final _amount = TextEditingController(
      text: _old == null ? widget.amount : formatAmountInput(_old.amount));
  late final _left =
      TextEditingController(text: _old?.paymentsLeft?.toString() ?? '');
  late String? _categoryId = _old?.categoryId;
  late String? _assetId = _old?.assetId;
  late String _frequency = _old?.frequency ?? 'monthly';
  late DateTime _due = _old?.nextDue ?? dateOnly(DateTime.now());
  late bool _installments = _old?.paymentsLeft != null;

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    _left.dispose();
    super.dispose();
  }

  Future<void> _finish(Future<void> Function(String scope) action) async {
    final ok =
        await attempt(context, () => action(ref.read(bookProvider).name));
    if (ok && mounted) {
      refreshData(ref);
      if (widget.fromAdd) {
        showMessage(context, 'Tersimpan di Akun, Tagihan rutin');
      }
      Navigator.pop(context);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_categoryId == null) {
      showMessage(context, 'Pilih kategori');
      return;
    }
    await _finish((scope) async {
      // A wallet deleted since is dropped instead of blocking the change.
      final assets = await ref.read(assetsProvider.future);
      await ref.read(apiProvider).save(
          'bills',
          scope,
          {
            'name': _name.text.trim(),
            'amount': parseAmount(_amount.text),
            'categoryId': _categoryId,
            'assetId': assets.any((a) => a.id == _assetId) ? _assetId : null,
            'frequency': _frequency,
            'nextDue': apiDate(_due),
            'paymentsLeft': _installments ? int.parse(_left.text) : null,
          },
          id: _old?.id);
    });
  }

  Future<void> _delete() async {
    final sure = await confirm(context,
        title: 'Hapus tagihan?',
        message: '${_old!.name}. Pembayaran yang sudah dicatat tetap ada.',
        action: 'Hapus');
    if (!sure || !mounted) return;
    await _finish(
        (scope) => ref.read(apiProvider).delete('bills', scope, _old.id));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.fromAdd
              ? 'Catat transaksi'
              : _old == null
                  ? 'Tambah tagihan'
                  : 'Ubah tagihan')),
      body: SafeArea(
        child: Form(
          key: _form,
          // Not a lazy list: fields scrolled away would skip validation.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (ref.watch(bookProvider) == Book.family)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                        'Disimpan di buku keluarga dan terlihat oleh semua anggota.'),
                  ),
                if (widget.fromAdd) ...[
                  EntrySwitch(Entry.bill, amount: _amount, date: widget.date),
                  const SizedBox(height: 12),
                ],
                Container(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
                  decoration: BoxDecoration(
                      color: colors.expenseTile,
                      borderRadius: BorderRadius.circular(24)),
                  child: AmountField(_amount, bare: true),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  maxLength: 60,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                      labelText: 'Nama tagihan', counterText: ''),
                  validator: (v) =>
                      (v?.trim().isEmpty ?? true) ? 'Isi namanya' : null,
                ),
                const SizedBox(height: 16),
                PillSwitch<String>(
                  options: [
                    for (final f in billFrequencies.entries) (f.key, f.value)
                  ],
                  selected: _frequency,
                  onChanged: (v) => setState(() => _frequency = v),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon:
                      const Icon(PhosphorIconsRegular.calendarBlank, size: 18),
                  label: Text('Jatuh tempo ${mediumDate(_due)}'),
                  onPressed: () async {
                    final picked =
                        await pickDate(context, 'Jatuh tempo berikutnya', _due);
                    if (picked != null) setState(() => _due = picked);
                  },
                ),
                const SizedBox(height: 16),
                CategoryPicker(
                    selected: _categoryId,
                    kept: _old?.category,
                    onChanged: (id) => setState(() => _categoryId = id)),
                const SizedBox(height: 16),
                WalletPicker(
                    label: 'Biasanya dibayar dari',
                    selected: _assetId,
                    onChanged: (id) => setState(() => _assetId = id)),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Cicilan'),
                  subtitle: const Text('Berhenti sendiri setelah lunas'),
                  value: _installments,
                  onChanged: (v) => setState(() => _installments = v),
                ),
                if (_installments)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: TextFormField(
                      controller: _left,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      decoration: const InputDecoration(
                          labelText: 'Sisa berapa kali bayar'),
                      validator: (v) => (int.tryParse(v ?? '') ?? 0) > 0
                          ? null
                          : 'Isi sisa cicilannya',
                    ),
                  ),
                const SizedBox(height: 18),
                BusyButton('Simpan', onPressed: _save),
                if (_old != null)
                  TextButton(
                    onPressed: _delete,
                    style: TextButton.styleFrom(foregroundColor: colors.error),
                    child: const Text('Hapus tagihan'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
