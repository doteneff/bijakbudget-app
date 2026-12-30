import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/session_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/tab_page.dart';
import '../../core/widgets/ui.dart';
import '../bills/bills_screen.dart';
import '../categories/categories_screen.dart';
import 'edit_profile_screen.dart';
import 'family_screen.dart';
import 'security_screen.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider.select((s) => s.user));
    if (user == null) return const SizedBox.shrink();

    final colors = Theme.of(context).colorScheme;
    TintCard link(IconData icon, String hue, String title, String subtitle,
            Widget screen) =>
        TintCard(
          icon: icon,
          hue: colors.category(hue),
          title: title,
          subtitle: subtitle,
          onTap: () => openScreen(context, screen),
        );

    return TabPage(
      title: 'Akun',
      controls: false,
      children: [
        Reveal(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Tooltip(
              message: 'Edit profil',
              child: InkCard(
                onTap: () => openScreen(context, const EditProfileScreen()),
                child: Row(
                  children: [
                    Avatar(name: user.name, url: user.avatarUrl, radius: 26),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4)),
                          Text(
                              user.username == null
                                  ? user.email
                                  : '@${user.username}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(PhosphorIconsRegular.pencilSimple,
                        size: 18, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
        ),
        TwoColumns([
          link(
              PhosphorIconsDuotone.usersThree,
              'food',
              'Keluarga',
              user.familyId == null ? 'Buat atau gabung' : 'Anggota dan kode',
              const FamilyScreen()),
          link(PhosphorIconsDuotone.calendarCheck, 'bills', 'Tagihan rutin',
              'Listrik, internet, cicilan', const BillsScreen()),
          link(PhosphorIconsDuotone.shapes, 'fun', 'Kategori', 'Ikon dan batas',
              const CategoriesScreen()),
          link(
              PhosphorIconsDuotone.lockKey,
              'transport',
              'Keamanan',
              user.totpEnabled
                  ? 'Verifikasi dua langkah aktif'
                  : 'Kunci dan kata sandi',
              const SecurityScreen()),
        ]),
        const SectionTitle('Tampilan'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: PillSwitch<ThemeMode>(
            options: const [
              (ThemeMode.system, 'Sistem'),
              (ThemeMode.light, 'Terang'),
              (ThemeMode.dark, 'Gelap'),
            ],
            selected: ref.watch(themeModeProvider),
            onChanged: ref.read(themeModeProvider.notifier).set,
          ),
        ),
        const SizedBox(height: 18),
        Panel(
            child: ListTile(
          leading: const Icon(PhosphorIconsRegular.signOut),
          title: const Text('Keluar'),
          onTap: () async {
            final sure = await confirm(context,
                title: 'Keluar dari akun?',
                message: 'Kamu perlu masuk lagi untuk melihat data.',
                action: 'Keluar');
            if (sure) await ref.read(sessionProvider.notifier).signOut();
          },
        )),
      ],
    );
  }
}
