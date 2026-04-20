import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import '../../core/mock/mock_data.dart';
import '../../core/models/app_transaction.dart';
import '../../core/models/budget_category.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/theme/app_colors.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState
    extends ConsumerState<AddTransactionScreen> {
  TransactionType _type = TransactionType.expense;
  final _amountCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String? _catId;
  DateTime _date = DateTime(2026, 4, 13);
  String _memberId = MockData.currentUserId;
  bool _saving = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final p = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2025),
      lastDate: DateTime(2027),
    );
    if (p != null) setState(() => _date = p);
  }

  Future<void> _save() async {
    final raw = _amountCtrl.text.replaceAll('.', '').replaceAll(',', '');
    final amount = double.tryParse(raw) ?? 0;

    if (_titleCtrl.text.isEmpty || _catId == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lengkapi semua field yang diperlukan')),
      );
      return;
    }
    setState(() => _saving = true);
    await Future.delayed(const Duration(milliseconds: 400));
    ref.read(transactionProvider.notifier).add(AppTransaction(
          id: '',
          title: _titleCtrl.text,
          amount: amount,
          type: _type,
          categoryId: _catId!,
          date: _date,
          note: _noteCtrl.text.isEmpty ? null : _noteCtrl.text,
          memberId: _memberId,
        ));
    if (mounted) {
      setState(() => _saving = false);
      context.pop();
    }
  }

  List<BudgetCategory> get _cats => MockData.budgetCategories
      .where((c) => _type == TransactionType.income ? c.isIncome : !c.isIncome)
      .toList();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.textPrimary : AppColors.textDark;
    final textSec = isDark ? AppColors.textSecondary : AppColors.textDarkSecondary;
    final cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final primary = isDark ? AppColors.primary : AppColors.primaryDark;
    final accentColor =
        _type == TransactionType.expense ? AppColors.expense : AppColors.income;
    final dateFmt = DateFormat('d MMMM yyyy', 'id_ID');

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text(
          _type == TransactionType.expense
              ? 'Tambah Pengeluaran'
              : 'Tambah Pemasukan',
          style: TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text('Simpan',
                style: TextStyle(
                    color: primary, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Type toggle ────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                children: [
                  _TypeBtn(
                    label: 'Pengeluaran',
                    icon: Icons.arrow_circle_down_rounded,
                    selected: _type == TransactionType.expense,
                    activeColor: AppColors.expense,
                    onTap: () => setState(() {
                      _type = TransactionType.expense;
                      _catId = null;
                    }),
                  ),
                  _TypeBtn(
                    label: 'Pemasukan',
                    icon: Icons.arrow_circle_up_rounded,
                    selected: _type == TransactionType.income,
                    activeColor: AppColors.income,
                    onTap: () => setState(() {
                      _type = TransactionType.income;
                      _catId = null;
                    }),
                  ),
                ],
              ),
            ),
            const Gap(24),

            // ── Amount ────────────────────────────────────────────────
            _Label(text: 'Jumlah', textSec: textSec),
            const Gap(8),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: TextStyle(color: textPrimary, fontSize: 26, fontWeight: FontWeight.w800),
              onChanged: (val) {
                if (val.isEmpty) return;
                final n = int.tryParse(val.replaceAll('.', '')) ?? 0;
                final fmt = NumberFormat('#,###', 'id_ID').format(n);
                _amountCtrl.value = TextEditingValue(
                    text: fmt,
                    selection: TextSelection.collapsed(offset: fmt.length));
              },
              decoration: InputDecoration(
                prefixText: 'Rp ',
                prefixStyle: TextStyle(color: textSec, fontSize: 20, fontWeight: FontWeight.w600),
                hintText: '0',
                hintStyle: TextStyle(color: isDark ? AppColors.textTertiary : AppColors.textDarkTertiary, fontSize: 26, fontWeight: FontWeight.w800),
                filled: true,
                fillColor: cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: accentColor, width: 2)),
              ),
            ),
            const Gap(20),

            // ── Title ─────────────────────────────────────────────────
            _Label(text: 'Keterangan', textSec: textSec),
            const Gap(8),
            TextField(
              controller: _titleCtrl,
              style: TextStyle(color: textPrimary),
              decoration: InputDecoration(
                hintText: 'Contoh: Makan siang, Gaji Maret...',
                filled: true,
                fillColor: cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: primary, width: 2)),
              ),
            ),
            const Gap(20),

            // ── Category ──────────────────────────────────────────────
            _Label(text: 'Kategori', textSec: textSec),
            const Gap(10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _cats.map((cat) {
                final sel = _catId == cat.id;
                return GestureDetector(
                  onTap: () => setState(() => _catId = cat.id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: sel
                          ? cat.color.withOpacity(0.18)
                          : cardColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: sel ? cat.color : borderColor,
                          width: sel ? 2 : 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(cat.icon, color: cat.color, size: 16),
                        const Gap(6),
                        Text(cat.name,
                            style: TextStyle(
                                color: sel ? cat.color : textPrimary,
                                fontSize: 13,
                                fontWeight: sel ? FontWeight.w600 : FontWeight.w400)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const Gap(20),

            // ── Date ──────────────────────────────────────────────────
            _Label(text: 'Tanggal', textSec: textSec),
            const Gap(8),
            GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded, color: textSec, size: 18),
                    const Gap(10),
                    Text(dateFmt.format(_date),
                        style: TextStyle(color: textPrimary, fontSize: 15)),
                  ],
                ),
              ),
            ),
            const Gap(20),

            // ── Member ────────────────────────────────────────────────
            _Label(text: 'Dicatat oleh', textSec: textSec),
            const Gap(8),
            Row(
              children: MockData.familyMembers.map((m) {
                final sel = _memberId == m.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: GestureDetector(
                    onTap: () => setState(() => _memberId = m.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: sel
                            ? Color(m.avatarColor).withOpacity(0.15)
                            : cardColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: sel ? Color(m.avatarColor) : borderColor,
                            width: sel ? 2 : 1),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: Color(m.avatarColor),
                            child: Text(m.initials,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                          ),
                          const Gap(6),
                          Text(m.name.split(' ').first,
                              style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 13,
                                  fontWeight: sel ? FontWeight.w600 : FontWeight.w400)),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const Gap(20),

            // ── Notes ─────────────────────────────────────────────────
            _Label(text: 'Catatan (opsional)', textSec: textSec),
            const Gap(8),
            TextField(
              controller: _noteCtrl,
              maxLines: 3,
              style: TextStyle(color: textPrimary),
              decoration: InputDecoration(
                hintText: 'Tambahkan catatan...',
                filled: true,
                fillColor: cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: primary, width: 2)),
              ),
            ),
            const Gap(32),

            // ── Save button ───────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _type == TransactionType.expense
                        ? [AppColors.expense, const Color(0xFFDC2626)]
                        : [AppColors.income, const Color(0xFF059669)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _saving
                      ? const CircularProgressIndicator(strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _type == TransactionType.expense
                                  ? Icons.arrow_circle_down_rounded
                                  : Icons.arrow_circle_up_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            const Gap(8),
                            Text(
                              _type == TransactionType.expense
                                  ? 'Simpan Pengeluaran'
                                  : 'Simpan Pemasukan',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            const Gap(40),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  final Color textSec;
  const _Label({required this.text, required this.textSec});
  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: TextStyle(color: textSec, fontSize: 13, fontWeight: FontWeight.w500));
  }
}

class _TypeBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;
  const _TypeBtn(
      {required this.label,
      required this.icon,
      required this.selected,
      required this.activeColor,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  color: selected ? Colors.white : AppColors.textSecondary,
                  size: 18),
              const Gap(6),
              Text(label,
                  style: TextStyle(
                      color: selected ? Colors.white : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}
