import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/format.dart';
import '../../core/models/models.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/session_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/api_client.dart';
import '../../core/widgets/ui.dart';
import '../assets/wallet_picker.dart';
import '../categories/category_picker.dart';
import 'entry_switch.dart';
import 'transaction_detail.dart';

class TransactionFormScreen extends ConsumerStatefulWidget {
  final Txn? existing;
  final DateTime? initialDate;

  /// Starting values for a new entry.
  final bool isIncome;
  final String amount;

  const TransactionFormScreen(
      {super.key,
      this.existing,
      this.initialDate,
      this.isIncome = false,
      this.amount = ''});

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _form = GlobalKey<FormState>();
  late final Txn? _old = widget.existing;
  late String? _savedId = _old?.id;

  /// Chosen here and not uploaded yet.
  Uint8List? _photo;
  String _photoName = '';
  bool _photoRemoved = false;
  late final _amount = TextEditingController(
      text: _old == null ? widget.amount : formatAmountInput(_old.amount));
  late final _title = TextEditingController(
      text:
          _old == null || _old.title == _old.category?.name ? '' : _old.title);
  late final _note = TextEditingController(text: _old?.note ?? '');
  late bool _isIncome = _old?.isIncome ?? widget.isIncome;
  late String? _categoryId = _old?.categoryId;
  late String? _assetId = _old?.asset?.id;
  bool _walletChosen = false;
  late DateTime _date =
      _old?.date ?? widget.initialDate ?? dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    if (_old == null) _suggestWallet();
  }

  /// Starts a new entry on the wallet used last, as long as it still exists.
  Future<void> _suggestWallet() async {
    try {
      final last = await ref.read(storeProvider).read(lastWalletKey(ref));
      if (last == null || !mounted) return;
      final assets = await ref.read(assetsProvider.future);
      if (mounted &&
          !_walletChosen &&
          assets.any((a) => a.id == last && walletTypes.contains(a.type))) {
        setState(() => _assetId = last);
      }
    } on ApiException {
      // Only a convenience: the entry can be saved without a wallet.
    }
  }

  void _setIncome(bool value) {
    if (value == _isIncome) return;
    setState(() {
      _isIncome = value;
      _categoryId = null;
    });
  }

  void _chooseWallet(String? id) => setState(() {
        _walletChosen = true;
        _assetId = id;
      });

  @override
  void dispose() {
    _amount.dispose();
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_categoryId == null) {
      showMessage(context, 'Pilih kategori');
      return;
    }
    final api = ref.read(apiProvider);
    final book = ref.read(bookProvider).name;
    final ok = await attempt(context, () async {
      // Remembered, so that retrying a failed photo does not record it twice.
      _savedId = await api.save(
        'transactions',
        book,
        {
          'amount': parseAmount(_amount.text),
          'type': _isIncome ? 'income' : 'expense',
          'categoryId': _categoryId,
          'assetId': _assetId,
          'date': apiDate(_date),
          'title': _title.text.trim(),
          'note': _note.text.trim().isEmpty ? null : _note.text.trim(),
        },
        id: _savedId,
      );
      try {
        if (_photo != null) {
          await api.uploadReceipt(book, _savedId!, _photo!, _photoName);
        } else if (_photoRemoved) {
          await api.deleteReceipt(book, _savedId!);
        }
      } on ApiException catch (e) {
        if (mounted) refreshData(ref);
        throw ApiException(
            'Transaksi tersimpan, tetapi fotonya belum. ${e.message}');
      }
    });
    if (ok && mounted) {
      if (_old == null) {
        ref.read(storeProvider).write(lastWalletKey(ref), _assetId).ignore();
      }
      refreshData(ref);
      Navigator.pop(context);
    }
  }

  Future<void> _pick(ImageSource source) => attempt(context, () async {
        // Large enough to read a long receipt, well under the server's 5 MB limit.
        final file = await ImagePicker().pickImage(
            source: source, maxWidth: 1600, maxHeight: 2400, imageQuality: 82);
        if (file == null) return;
        final bytes = await file.readAsBytes();
        if (mounted) {
          setState(() {
            _photo = bytes;
            _photoName = file.name;
          });
        }
      });

  Widget _photoField() {
    final stored = _photoRemoved ? null : _old?.receipt;
    Widget? photo;
    if (_photo != null) {
      photo = ReceiptPhoto(_photo!);
    } else if (stored != null) {
      photo = ref.watch(receiptProvider((id: _old!.id, key: stored))).when(
          data: ReceiptPhoto.new,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) =>
              const Center(child: Text('Foto tidak bisa dimuat.')));
    }
    return _PhotoField(
      isIncome: _isIncome,
      photo: photo,
      onPick: _pick,
      onRemove: () => setState(() {
        _photo = null;
        _photoRemoved = _old?.receipt != null;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final family = ref.watch(bookProvider) == Book.family;
    return Scaffold(
      appBar: AppBar(
        title: Text(_old == null ? 'Catat transaksi' : 'Ubah transaksi'),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          // Not a lazy list: fields scrolled away would skip validation.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (family)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(
                        'Disimpan di buku keluarga dan terlihat oleh semua anggota.'),
                  ),
                if (_old == null)
                  EntrySwitch(
                    _isIncome ? Entry.income : Entry.expense,
                    amount: _amount,
                    date: widget.initialDate,
                    onChanged: (e) => _setIncome(e == Entry.income),
                  )
                else
                  PillSwitch<bool>(
                    options: const [
                      (false, 'Pengeluaran'),
                      (true, 'Pemasukan')
                    ],
                    selected: _isIncome,
                    onChanged: _setIncome,
                  ),
                const SizedBox(height: 12),
                AnimatedContainer(
                  duration: motion(context, 360),
                  curve: glide,
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
                  decoration: BoxDecoration(
                      color: _isIncome ? colors.incomeTile : colors.expenseTile,
                      borderRadius: BorderRadius.circular(24)),
                  child:
                      AmountField(_amount, autofocus: _old == null, bare: true),
                ),
                const SizedBox(height: 14),
                CategoryPicker(
                    isIncome: _isIncome,
                    selected: _categoryId,
                    kept: _old?.category,
                    onChanged: (id) => setState(() => _categoryId = id)),
                const SizedBox(height: 16),
                WalletPicker(
                    label: _isIncome ? 'Masuk ke' : 'Dibayar dari',
                    selected: _assetId,
                    kept: _old?.asset,
                    onChanged: _chooseWallet),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  icon:
                      const Icon(PhosphorIconsRegular.calendarBlank, size: 18),
                  label: Text(longDate(_date)),
                  onPressed: () async {
                    final picked =
                        await pickDate(context, 'Tanggal transaksi', _date);
                    if (picked != null) setState(() => _date = picked);
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _title,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                      labelText: 'Judul (opsional)', counterText: ''),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _note,
                  maxLength: 500,
                  maxLines: 3,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)', counterText: ''),
                ),
                const SizedBox(height: 14),
                _photoField(),
                const SizedBox(height: 18),
                BusyButton('Simpan', onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoField extends StatelessWidget {
  final bool isIncome;

  /// The photo, or null when there is none.
  final Widget? photo;
  final ValueChanged<ImageSource> onPick;
  final VoidCallback onRemove;

  const _PhotoField(
      {required this.isIncome,
      required this.photo,
      required this.onPick,
      required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PhosphorIcon(PhosphorIconsDuotone.receipt,
                  size: 19, color: colors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(isIncome ? 'Foto bukti' : 'Foto struk',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              if (photo != null)
                TextButton(
                    onPressed: onRemove, child: const Text('Hapus foto')),
            ],
          ),
          if (photo != null) ...[
            const SizedBox(height: 8),
            SizedBox(height: 200, width: double.infinity, child: photo),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                    onPressed: () => onPick(ImageSource.camera),
                    icon: const Icon(PhosphorIconsRegular.camera, size: 18),
                    label: const Text('Kamera')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                    onPressed: () => onPick(ImageSource.gallery),
                    icon: const Icon(PhosphorIconsRegular.image, size: 18),
                    label: const Text('Galeri')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
