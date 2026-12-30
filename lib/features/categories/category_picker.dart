import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/models.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';

class CategoryPicker extends ConsumerWidget {
  final bool isIncome;
  final String? selected;

  /// The category already on the entry, selectable even when it has since been deleted.
  final Category? kept;
  final ValueChanged<String> onChanged;

  const CategoryPicker(
      {super.key,
      this.isIncome = false,
      required this.selected,
      required this.onChanged,
      this.kept});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    return AsyncView(
      ref.watch(categoriesProvider),
      onRetry: () => refreshData(ref),
      builder: (all) {
        final options = all.where((c) => c.isIncome == isIncome).toList();
        final kept = this.kept;
        if (kept != null &&
            kept.isIncome == isIncome &&
            !options.any((c) => c.id == kept.id)) {
          options.add(kept);
        }
        if (options.isEmpty) {
          return const Text(
              'Belum ada kategori. Tambahkan di Akun › Kategori.');
        }
        return Morph(
          id: isIncome,
          child: ChoiceGrid([
            for (final c in options)
              ChoiceTile(categoryIcon(c.icon), c.name,
                  hue: colors.category(c.icon),
                  selected: selected == c.id,
                  onTap: () => onChanged(c.id)),
          ]),
        );
      },
    );
  }
}
