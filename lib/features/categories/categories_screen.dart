import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/models/models.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/session_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void edit([Category? category]) =>
        openSheet<void>(context, _CategorySheet(category));

    Widget tile(Category c) => TintCard(
          icon: categoryIcon(c.icon),
          hue: Theme.of(context).colorScheme.category(c.icon),
          title: c.name,
          subtitle: c.isIncome
              ? null
              : c.monthlyLimit > 0
                  ? 'Batas ${rupiah(c.monthlyLimit)}'
                  : 'Tanpa batas',
          onTap: () => edit(c),
        );

    return Scaffold(
      appBar: AppBar(
          title: const Text('Kategori'),
          actions: const [BookSwitch(), SizedBox(width: 16)]),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add-category',
        tooltip: 'Tambah kategori',
        onPressed: edit,
        child: const Icon(PhosphorIconsRegular.plus),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          AsyncView(
            ref.watch(categoriesProvider),
            onRetry: () => refreshData(ref),
            builder: (list) {
              if (list.isEmpty) return const EmptyState('Belum ada kategori.');
              return Column(
                children: [
                  const SectionTitle('Pengeluaran'),
                  TwoColumns([...list.where((c) => !c.isIncome).map(tile)]),
                  const SectionTitle('Pemasukan'),
                  TwoColumns([...list.where((c) => c.isIncome).map(tile)]),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CategorySheet extends ConsumerStatefulWidget {
  final Category? category;

  const _CategorySheet(this.category);

  @override
  ConsumerState<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends ConsumerState<_CategorySheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.category?.name ?? '');
  late final _limit = TextEditingController(
      text: formatAmountInput(widget.category?.monthlyLimit ?? 0));
  late String _icon = widget.category?.icon ?? 'other';
  late bool _isIncome = widget.category?.isIncome ?? false;

  @override
  void dispose() {
    _name.dispose();
    _limit.dispose();
    super.dispose();
  }

  Future<void> _finish(Future<void> Function(String scope) action) async {
    final ok =
        await attempt(context, () => action(ref.read(bookProvider).name));
    if (ok && mounted) {
      refreshData(ref);
      Navigator.pop(context);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await _finish((scope) => ref.read(apiProvider).save(
        'categories',
        scope,
        {
          'name': _name.text.trim(),
          'icon': _icon,
          'isIncome': _isIncome,
          'monthlyLimit': _isIncome ? 0 : parseAmount(_limit.text),
        },
        id: widget.category?.id));
  }

  Future<void> _delete() async {
    final sure = await confirm(context,
        title: 'Hapus kategori?',
        message: 'Transaksi lama tetap tersimpan dengan nama kategori ini.',
        action: 'Hapus');
    if (!sure || !mounted) return;
    await _finish((scope) =>
        ref.read(apiProvider).delete('categories', scope, widget.category!.id));
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.category == null;
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isNew) ...[
            PillSwitch<bool>(
              options: const [(false, 'Pengeluaran'), (true, 'Pemasukan')],
              selected: _isIncome,
              onChanged: (v) => setState(() => _isIncome = v),
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _name,
            autofocus: isNew,
            maxLength: 40,
            decoration: const InputDecoration(
                labelText: 'Nama kategori', counterText: ''),
            validator: (v) =>
                (v?.trim().isEmpty ?? true) ? 'Isi namanya' : null,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final icon in categoryIcons.entries)
                _IconChoice(icon.key, icon.value,
                    selected: _icon == icon.key,
                    onTap: () => setState(() => _icon = icon.key)),
            ],
          ),
          if (!_isIncome) ...[
            const SizedBox(height: 8),
            AmountField(_limit,
                label: 'Batas bulanan (opsional)', required: false),
          ],
          const SizedBox(height: 16),
          BusyButton('Simpan', onPressed: _save),
          if (!isNew)
            Center(
              child: TextButton(
                onPressed: _delete,
                style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error),
                child: const Text('Hapus kategori'),
              ),
            ),
        ],
      ),
    );
  }
}

class _IconChoice extends StatelessWidget {
  final String name;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _IconChoice(this.name, this.icon,
      {required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hue = colors.category(name);
    return Semantics(
      selected: selected,
      child: Tooltip(
        message: 'Ikon $name',
        child: InkResponse(
          radius: 26,
          onTap: onTap,
          child: AnimatedContainer(
            duration: motion(context, 260),
            curve: glide,
            width: 48,
            height: 48,
            decoration: BoxDecoration(
                color: selected ? hue : hue.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(selected ? 16 : 24)),
            child: PhosphorIcon(icon,
                size: 22, color: selected ? colors.surfaceContainerLow : hue),
          ),
        ),
      ),
    );
  }
}
