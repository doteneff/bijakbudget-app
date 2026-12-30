import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/models.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ui.dart';

/// Chooses which cash, bank account or e-wallet a payment touches. Choosing none is fine.
class WalletPicker extends ConsumerWidget {
  final String label;
  final String? selected;

  /// The wallet already on the entry, shown even when it has since been deleted.
  final Asset? kept;
  final ValueChanged<String?> onChanged;

  const WalletPicker(
      {super.key,
      required this.label,
      required this.selected,
      required this.onChanged,
      this.kept});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final assets = ref.watch(assetsProvider).valueOrNull;
    if (assets == null) return const SizedBox.shrink();
    final wallets = [
      ...assets.where((a) => walletTypes.contains(a.type)),
      if (kept != null &&
          !assets.any((a) => a.id == kept!.id && walletTypes.contains(a.type)))
        kept!,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (wallets.isEmpty)
          Text(
              'Tambahkan uang tunai, rekening, atau dompet digital di tab Aset supaya saldonya ikut berubah.',
              style: TextStyle(color: colors.onSurfaceVariant))
        else
          ChoiceGrid([
            for (final w in wallets)
              ChoiceTile(assetLook(w.type).$1, w.name,
                  hue: colors.category(assetLook(w.type).$2),
                  selected: selected == w.id,
                  onTap: () => onChanged(selected == w.id ? null : w.id)),
          ]),
      ],
    );
  }
}
