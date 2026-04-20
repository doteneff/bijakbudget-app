import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import '../../core/mock/mock_data.dart';
import '../../core/models/family_member.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/theme/app_colors.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = auth.currentUser;

    final textPrimary = isDark ? AppColors.textPrimary : AppColors.textDark;
    final textSec = isDark ? AppColors.textSecondary : AppColors.textDarkSecondary;
    final cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final bg = isDark ? AppColors.darkBg : AppColors.lightBg;

    // Calculate total spending this month per member
    final txns = ref.watch(selectedMonthTransactionsProvider);
    final compact = NumberFormat.compact(locale: 'id_ID');

    Map<String, double> memberSpend = {};
    for (final t in txns) {
      if (t.type.name == 'expense') {
        memberSpend[t.memberId] = (memberSpend[t.memberId] ?? 0) + t.amount;
      }
    }

    return Scaffold(
      backgroundColor: bg,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: false,
            floating: true,
            backgroundColor: bg,
            title: Text('Profil',
                style: TextStyle(
                    color: textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── User Hero Card ──────────────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF3B6CF7), Color(0xFF6B3AED)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                            color: const Color(0xFF4F8EF7).withOpacity(0.3),
                            blurRadius: 24,
                            offset: const Offset(0, 8))
                      ],
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 34,
                          backgroundColor: Colors.white.withOpacity(0.25),
                          child: Text(
                            user?.initials ?? 'AP',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800),
                          ),
                        ),
                        const Gap(16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user?.name ?? 'Andi Pratama',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700)),
                              const Gap(2),
                              Text(user?.email ?? '',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 13)),
                              const Gap(6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.home_rounded,
                                        color: Colors.white70, size: 13),
                                    const Gap(4),
                                    Text(MockData.familyName,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500)),
                                    const Gap(4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.3),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        user?.isHead == true ? 'Ketua' : 'Anggota',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Gap(28),

                  // ── Family Section ──────────────────────────────────────
                  Text('👨‍👩‍👧 Anggota Keluarga',
                      style: TextStyle(
                          color: textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  const Gap(12),
                  Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      children: [
                        ...MockData.familyMembers.asMap().entries.map((e) {
                          final i = e.key;
                          final m = e.value;
                          final spend = memberSpend[m.id] ?? 0;
                          return Column(
                            children: [
                              _MemberTile(
                                  member: m,
                                  spendLabel: 'Rp ${compact.format(spend)} bulan ini',
                                  isDark: isDark),
                              if (i < MockData.familyMembers.length - 1)
                                Divider(
                                    height: 1,
                                    indent: 64,
                                    color: isDark
                                        ? AppColors.darkDivider
                                        : AppColors.lightDivider),
                            ],
                          );
                        }),
                        // Invite button
                        InkWell(
                          onTap: () => _showInviteSheet(context, isDark),
                          borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(16)),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.person_add_alt_1_rounded,
                                    color: isDark
                                        ? AppColors.primary
                                        : AppColors.primaryDark,
                                    size: 18),
                                const Gap(8),
                                Text('Undang Anggota',
                                    style: TextStyle(
                                        color: isDark
                                            ? AppColors.primary
                                            : AppColors.primaryDark,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Gap(28),

                  // ── Settings ────────────────────────────────────────────
                  Text('⚙️ Pengaturan',
                      style: TextStyle(
                          color: textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  const Gap(12),
                  Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      children: [
                        // Dark mode toggle
                        _SettingsTile(
                          icon: Icons.dark_mode_rounded,
                          iconColor: const Color(0xFF8B5CF6),
                          title: 'Tema Gelap',
                          isDark: isDark,
                          trailing: Switch(
                            value: themeMode == ThemeMode.dark,
                            onChanged: (_) =>
                                ref.read(themeModeProvider.notifier).toggle(),
                            activeColor: isDark
                                ? AppColors.primary
                                : AppColors.primaryDark,
                          ),
                        ),
                        Divider(
                            height: 1,
                            indent: 56,
                            color: isDark
                                ? AppColors.darkDivider
                                : AppColors.lightDivider),
                        _SettingsTile(
                          icon: Icons.notifications_rounded,
                          iconColor: const Color(0xFFF59E0B),
                          title: 'Notifikasi',
                          isDark: isDark,
                          trailing: Switch(
                            value: true,
                            onChanged: (_) {},
                            activeColor: isDark
                                ? AppColors.primary
                                : AppColors.primaryDark,
                          ),
                        ),
                        Divider(
                            height: 1,
                            indent: 56,
                            color: isDark
                                ? AppColors.darkDivider
                                : AppColors.lightDivider),
                        _SettingsTile(
                          icon: Icons.currency_exchange_rounded,
                          iconColor: const Color(0xFF22C55E),
                          title: 'Mata Uang',
                          isDark: isDark,
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkBorder
                                  : AppColors.lightBorder,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text('IDR',
                                style: TextStyle(
                                    color: textSec,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600)),
                          ),
                          onTap: () {},
                        ),
                        Divider(
                            height: 1,
                            indent: 56,
                            color: isDark
                                ? AppColors.darkDivider
                                : AppColors.lightDivider),
                        _SettingsTile(
                          icon: Icons.cloud_download_rounded,
                          iconColor: const Color(0xFF06B6D4),
                          title: 'Ekspor Data',
                          subtitle: 'Export ke Excel (Segera)',
                          isDark: isDark,
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Fitur ekspor akan tersedia setelah backend siap')),
                            );
                          },
                        ),
                        Divider(
                            height: 1,
                            indent: 56,
                            color: isDark
                                ? AppColors.darkDivider
                                : AppColors.lightDivider),
                        _SettingsTile(
                          icon: Icons.info_outline_rounded,
                          iconColor: AppColors.textSecondary,
                          title: 'Tentang Aplikasi',
                          subtitle: 'BijakBudget v1.0.0 · Mode Demo',
                          isDark: isDark,
                          onTap: () {},
                        ),
                      ],
                    ),
                  ),
                  const Gap(20),

                  // ── Logout ──────────────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        ref.read(authProvider.notifier).logout();
                        context.go('/login');
                      },
                      icon: const Icon(Icons.logout_rounded,
                          color: AppColors.expense),
                      label: const Text('Keluar',
                          style: TextStyle(
                              color: AppColors.expense,
                              fontWeight: FontWeight.w600,
                              fontSize: 16)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.expense),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showInviteSheet(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.darkCard : AppColors.lightCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.textSecondary,
                    borderRadius: BorderRadius.circular(2))),
            const Gap(20),
            const Text('Undang Anggota Keluarga',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            const Gap(6),
            const Text('Bagikan kode ini kepada anggota keluarga',
                style:
                    TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const Gap(24),
            GestureDetector(
              onTap: () {
                Clipboard.setData(
                    const ClipboardData(text: MockData.familyCode));
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Kode disalin ke clipboard')));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 32, vertical: 20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    Color(0xFF3B6CF7),
                    Color(0xFF6B3AED),
                  ]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Text('Kode Keluarga',
                        style: TextStyle(
                            color: Colors.white70, fontSize: 12)),
                    const Gap(6),
                    Text(MockData.familyCode,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 3)),
                    const Gap(8),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.copy_rounded,
                            color: Colors.white70, size: 14),
                        Gap(4),
                        Text('Ketuk untuk menyalin',
                            style: TextStyle(
                                color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Gap(24),
          ],
        ),
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  final FamilyMember member;
  final String spendLabel;
  final bool isDark;
  const _MemberTile(
      {required this.member,
      required this.spendLabel,
      required this.isDark});

  @override
  Widget build(BuildContext context) {
    final textPrimary = isDark ? AppColors.textPrimary : AppColors.textDark;
    final textSec =
        isDark ? AppColors.textSecondary : AppColors.textDarkSecondary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: Color(member.avatarColor),
            child: Text(member.initials,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700)),
          ),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name,
                    style: TextStyle(
                        color: textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
                Text(spendLabel,
                    style: TextStyle(color: textSec, fontSize: 12)),
              ],
            ),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: member.isHead
                  ? AppColors.primary.withOpacity(0.15)
                  : AppColors.income.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              member.isHead ? 'Ketua' : 'Anggota',
              style: TextStyle(
                  color:
                      member.isHead ? AppColors.primary : AppColors.income,
                  fontSize: 11,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final bool isDark;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.isDark,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary = isDark ? AppColors.textPrimary : AppColors.textDark;
    final textSec =
        isDark ? AppColors.textSecondary : AppColors.textDarkSecondary;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500)),
                  if (subtitle != null)
                    Text(subtitle!,
                        style:
                            TextStyle(color: textSec, fontSize: 12)),
                ],
              ),
            ),
            if (trailing != null)
              trailing!
            else if (onTap != null)
              Icon(Icons.chevron_right_rounded, color: textSec, size: 20),
          ],
        ),
      ),
    );
  }
}
