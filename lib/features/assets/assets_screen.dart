import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/format.dart';
import '../../core/models/models.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/session_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/tab_page.dart';
import '../../core/widgets/ui.dart';

void _edit(BuildContext context, [Asset? asset]) =>
    openSheet<void>(context, _AssetSheet(asset));

/// Everything owned, as cards in a wallet.
class AssetsScreen extends ConsumerWidget {
  const AssetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    return TabPage(
      title: 'Aset',
      children: [
        AsyncView(
          ref.watch(assetsProvider),
          onRetry: () => refreshData(ref),
          builder: (assets) {
            if (assets.isEmpty) {
              return EmptyState(
                'Belum ada aset. Catat tabungan, uang tunai, atau investasi.',
                action: 'Tambah aset',
                onAction: () => _edit(context),
              );
            }
            final total = assets.fold(0.0, (sum, a) => sum + a.value);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Reveal(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total aset',
                            style: TextStyle(color: colors.onSurfaceVariant)),
                        Money(total, size: 50),
                      ],
                    ),
                  ),
                ),
                Reveal(order: 1, child: _Wallet(assets, total)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                        onPressed: () => _edit(context),
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(64, 74),
                            backgroundColor: Colors.transparent,
                            side: BorderSide(
                                color: colors.outlineVariant, width: 2),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28))),
                        icon: const Icon(PhosphorIconsRegular.plus),
                        label: const Text('Tambah aset')),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

const _assetLooks = <String, (IconData, String)>{
  'bank': (PhosphorIconsDuotone.bank, 'transport'),
  'cash': (PhosphorIconsDuotone.money, 'fun'),
  'ewallet': (PhosphorIconsDuotone.deviceMobile, 'health'),
  'investment': (PhosphorIconsDuotone.trendUp, 'shopping'),
  'property': (PhosphorIconsDuotone.buildings, 'home'),
  'vehicle': (PhosphorIconsDuotone.car, 'food'),
};

(IconData, String) _look(String type) =>
    _assetLooks[type] ?? (PhosphorIconsDuotone.shapes, 'other');

/// Tapping any card lifts it to the top; the card that was there slides back into the stack.
class _Wallet extends StatefulWidget {
  final List<Asset> assets;
  final double total;

  const _Wallet(this.assets, this.total);

  @override
  State<_Wallet> createState() => _WalletState();
}

class _WalletState extends State<_Wallet> {
  static const _overlap = 30.0, _gap = 10.0;

  String? _open;

  @override
  Widget build(BuildContext context) {
    final sorted = [...widget.assets]
      ..sort((a, b) => b.value.compareTo(a.value));
    final open =
        sorted.firstWhere((a) => a.id == _open, orElse: () => sorted.first);
    final scale =
        (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1.0, 2.0);
    final folded = 74 * scale, full = 74 * scale + 120 * scale;
    final time = motion(context, 480);

    final cards = <Widget>[];
    final seen = <String, int>{};
    late Widget front;
    final last = sorted.lastWhere((a) => a != open, orElse: () => open);
    var top = full + _gap;
    for (final a in sorted) {
      final isOpen = a == open;
      // A second account of the same kind gets a neighbouring hue.
      final repeat = seen.update(a.type, (n) => n + 1, ifAbsent: () => 0);
      final card = AnimatedPositioned(
        key: ValueKey(a.id),
        duration: time,
        curve: Curves.easeInOutCubicEmphasized,
        top: isOpen ? 0 : top,
        left: 0,
        right: 0,
        height: isOpen ? full : folded + (a == last ? 0 : _overlap),
        child: _Card(
          a,
          share: widget.total <= 0 ? 0 : a.value / widget.total,
          repeat: repeat,
          open: isOpen,
          headerHeight: folded,
          onTap: isOpen ? null : () => setState(() => _open = a.id),
        ),
      );
      if (isOpen) {
        front = card;
      } else {
        cards.add(card);
        top += folded;
      }
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AnimatedContainer(
        duration: time,
        curve: Curves.easeInOutCubicEmphasized,
        height: sorted.length == 1 ? full : top,
        // The chosen card is painted last, so it travels over the others.
        child: Stack(clipBehavior: Clip.none, children: [...cards, front]),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Asset asset;
  final double share, headerHeight;
  final int repeat;
  final bool open;
  final VoidCallback? onTap;

  const _Card(this.asset,
      {required this.share,
      required this.repeat,
      required this.open,
      required this.headerHeight,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (icon, hueName) = _look(asset.type);
    final hsl = HSLColor.fromColor(assetHue(hueName));
    final base = hsl.withHue((hsl.hue + repeat * 28) % 360).toColor();
    return Semantics(
      button: true,
      expanded: open,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(base, Colors.black, 0.28)!,
                Color.lerp(base, Colors.black, 0.05)!,
              ],
            ),
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                  center: Alignment(1.1, 1.5),
                  radius: 1.1,
                  colors: [Color(0x99FFC9E6), Color(0x00FFC9E6)]),
            ),
            // A bright top edge separates cards that overlap.
            child: DecoratedBox(
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0x40FFFFFF))),
              child: Material(
                type: MaterialType.transparency,
                textStyle: DefaultTextStyle.of(context)
                    .style
                    .copyWith(color: Colors.white),
                child: InkWell(
                  onTap: onTap,
                  child: SingleChildScrollView(
                    physics: const NeverScrollableScrollPhysics(),
                    child: Column(
                      children: [
                        SizedBox(height: headerHeight, child: _header(icon)),
                        AnimatedOpacity(
                          opacity: open ? 1 : 0,
                          duration: motion(context, 260),
                          child: ExcludeSemantics(
                            excluding: !open,
                            child: IgnorePointer(
                                ignoring: !open, child: _details(context)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(IconData icon) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                  color: Color(0x33FFFFFF), shape: BoxShape.circle),
              child: PhosphorIcon(icon, size: 21, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Text(asset.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3)),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: Builder(
                builder: (context) => AnimatedOpacity(
                  opacity: open ? 0 : 1,
                  duration: motion(context, 260),
                  child: ExcludeSemantics(
                    excluding: open,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(rupiah(asset.value),
                          style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              fontFeatures: tabular)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _details(BuildContext context) {
    final note = asset.note ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              note.isEmpty
                  ? assetTypes[asset.type] ?? asset.type
                  : '${assetTypes[asset.type] ?? asset.type}, $note',
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          Row(
            children: [
              Expanded(
                  child: Money(asset.value, size: 34, color: Colors.white)),
              const SizedBox(width: 10),
              IconButton(
                onPressed: () => _edit(context, asset),
                tooltip: 'Ubah ${asset.name}',
                style: IconButton.styleFrom(
                    minimumSize: const Size.square(48),
                    backgroundColor: const Color(0x40FFFFFF),
                    foregroundColor: Colors.white),
                icon: const Icon(PhosphorIconsRegular.pencilSimple, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: open ? share : 0),
                      duration: motion(context, 800),
                      curve: glide,
                      builder: (_, v, __) => LinearProgressIndicator(
                          value: v.clamp(0, 1).toDouble(),
                          minHeight: 6,
                          color: Colors.white,
                          backgroundColor: const Color(0x40FFFFFF)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text('${percent(share)} dari total',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AssetSheet extends ConsumerStatefulWidget {
  final Asset? asset;

  const _AssetSheet(this.asset);

  @override
  ConsumerState<_AssetSheet> createState() => _AssetSheetState();
}

class _AssetSheetState extends ConsumerState<_AssetSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.asset?.name ?? '');
  late final _value =
      TextEditingController(text: formatAmountInput(widget.asset?.value ?? 0));
  late final _note = TextEditingController(text: widget.asset?.note ?? '');
  late String _type = widget.asset?.type ?? 'bank';

  @override
  void dispose() {
    _name.dispose();
    _value.dispose();
    _note.dispose();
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
        'assets',
        scope,
        {
          'name': _name.text.trim(),
          'type': _type,
          'value': parseAmount(_value.text),
          'note': _note.text.trim().isEmpty ? null : _note.text.trim(),
        },
        id: widget.asset?.id));
  }

  Future<void> _delete() async {
    final sure = await confirm(context,
        title: 'Hapus aset?', message: widget.asset!.name, action: 'Hapus');
    if (!sure || !mounted) return;
    await _finish((scope) =>
        ref.read(apiProvider).delete('assets', scope, widget.asset!.id));
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _name,
            autofocus: widget.asset == null,
            maxLength: 60,
            decoration:
                const InputDecoration(labelText: 'Nama aset', counterText: ''),
            validator: (v) =>
                (v?.trim().isEmpty ?? true) ? 'Isi namanya' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Jenis'),
            items: [
              for (final t in assetTypes.entries)
                DropdownMenuItem(value: t.key, child: Text(t.value)),
            ],
            onChanged: (v) => _type = v ?? _type,
          ),
          const SizedBox(height: 12),
          AmountField(_value, label: 'Nilai saat ini', required: false),
          const SizedBox(height: 12),
          TextFormField(
            controller: _note,
            maxLength: 200,
            decoration: const InputDecoration(
                labelText: 'Catatan (opsional)', counterText: ''),
          ),
          const SizedBox(height: 16),
          BusyButton('Simpan', onPressed: _save),
          if (widget.asset != null)
            TextButton(
              onPressed: _delete,
              style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error),
              child: const Text('Hapus aset'),
            ),
        ],
      ),
    );
  }
}
