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
import 'transaction_detail.dart';

class TransactionFormScreen extends ConsumerStatefulWidget {
  final Txn? existing;
  final DateTime? initialDate;

  const TransactionFormScreen({super.key, this.existing, this.initialDate});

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
  late final _amount =
      TextEditingController(text: formatAmountInput(_old?.amount ?? 0));
  late final _title = TextEditingController(
      text:
          _old == null || _old.title == _old.category?.name ? '' : _old.title);
  late final _note = TextEditingController(text: _old?.note ?? '');
  late bool _isIncome = _old?.isIncome ?? false;
  late String? _categoryId = _old?.categoryId;
  late DateTime _date =
      _old?.date ?? widget.initialDate ?? dateOnly(DateTime.now());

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
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (family)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text(
                      'Disimpan di buku keluarga dan terlihat oleh semua anggota.'),
                ),
              PillSwitch<bool>(
                options: const [(false, 'Pengeluaran'), (true, 'Pemasukan')],
                selected: _isIncome,
                onChanged: (v) {
                  if (v == _isIncome) return;
                  setState(() {
                    _isIncome = v;
                    _categoryId = null;
                  });
                },
              ),
              const SizedBox(height: 12),
              AnimatedContainer(
                duration: motion(context, 360),
                curve: glide,
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
                decoration: BoxDecoration(
                    color: _isIncome ? colors.incomeTile : colors.expenseTile,
                    borderRadius: BorderRadius.circular(32)),
                child:
                    AmountField(_amount, autofocus: _old == null, bare: true),
              ),
              const SizedBox(height: 16),
              AsyncView(
                ref.watch(categoriesProvider),
                onRetry: () => refreshData(ref),
                builder: (all) {
                  final options =
                      all.where((c) => c.isIncome == _isIncome).toList();
                  // Keep a since-deleted category selectable on its old entry.
                  final kept = _old?.category;
                  if (kept != null &&
                      kept.isIncome == _isIncome &&
                      !options.any((c) => c.id == kept.id)) {
                    options.add(kept);
                  }
                  if (options.isEmpty) {
                    return const Text(
                        'Belum ada kategori. Tambahkan di Akun › Kategori.');
                  }
                  return Morph(
                    id: _isIncome,
                    child: LayoutBuilder(
                      builder: (context, box) => SizedBox(
                          width: box.maxWidth,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final c in options)
                                SizedBox(
                                  width: (box.maxWidth - 24) / 4 - 0.01,
                                  child: _CategoryChoice(c,
                                      selected: _categoryId == c.id,
                                      onTap: () =>
                                          setState(() => _categoryId = c.id)),
                                ),
                            ],
                          )),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                icon: const Icon(PhosphorIconsRegular.calendarBlank, size: 18),
                label: Text(longDate(_date)),
                onPressed: () async {
                  final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100));
                  if (picked != null) setState(() => _date = picked);
                },
              ),
              const SizedBox(height: 16),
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
              const SizedBox(height: 16),
              _photoField(),
              const SizedBox(height: 24),
              BusyButton('Simpan', onPressed: _save),
            ],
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
          borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PhosphorIcon(PhosphorIconsDuotone.receipt,
                  size: 22, color: colors.primary),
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
                    icon: const Icon(PhosphorIconsRegular.camera, size: 20),
                    label: const Text('Kamera')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                    onPressed: () => onPick(ImageSource.gallery),
                    icon: const Icon(PhosphorIconsRegular.image, size: 20),
                    label: const Text('Galeri')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryChoice extends StatelessWidget {
  final Category category;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChoice(this.category,
      {required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hue = colors.category(category.icon);
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            children: [
              AnimatedContainer(
                duration: motion(context, 320),
                curve: glide,
                height: 64,
                decoration: BoxDecoration(
                    color: selected
                        ? hue
                        : Color.alphaBlend(hue.withValues(alpha: 0.14),
                            colors.surfaceContainerLow),
                    borderRadius: BorderRadius.circular(selected ? 32 : 22)),
                alignment: Alignment.center,
                child: PhosphorIcon(categoryIcon(category.icon),
                    color: selected ? colors.surfaceContainerLow : hue),
              ),
              const SizedBox(height: 6),
              Text(category.name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12,
                      height: 1.25,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}
