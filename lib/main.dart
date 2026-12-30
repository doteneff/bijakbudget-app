import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/providers/data_providers.dart';
import 'core/providers/session_provider.dart';
import 'core/providers/theme_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/ui.dart';
import 'features/auth/gate_screens.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await initializeDateFormatting('id_ID', null);
  runApp(const ProviderScope(child: BijakBudgetApp()));
}

class BijakBudgetApp extends ConsumerStatefulWidget {
  const BijakBudgetApp({super.key});

  @override
  ConsumerState<BijakBudgetApp> createState() => _BijakBudgetAppState();
}

class _BijakBudgetAppState extends ConsumerState<BijakBudgetApp> {
  /// Short trips away (photo picker, authenticator app) should not lock the app.
  static const _grace = Duration(seconds: 60);
  static const _stale = Duration(seconds: 30);

  late final AppLifecycleListener _lifecycle;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    ref.read(bookProvider); // loads the saved choice before the first fetch
    _lifecycle = AppLifecycleListener(
      onHide: () => _leftAt = DateTime.now(),
      onShow: () {
        final left = _leftAt;
        _leftAt = null;
        if (left != null && DateTime.now().difference(left) > _grace) {
          ref.read(sessionProvider.notifier).lock();
        }
        // Someone else in the family may have added entries meanwhile.
        if (left != null &&
            DateTime.now().difference(left) > _stale &&
            ref.read(sessionProvider).status == SessionStatus.signedIn) {
          refreshData(ref);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locked = ref.watch(sessionProvider.select((s) => s.locked));
    return MaterialApp.router(
      title: 'BijakBudget',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
      // The lock sits above the navigator so open forms survive unlocking.
      builder: (context, child) => PhoneFrame(
          child: Stack(
        children: [
          ExcludeFocus(
            excluding: locked,
            child: Offstage(offstage: locked, child: child),
          ),
          if (locked)
            Overlay(initialEntries: [
              OverlayEntry(builder: (_) => const LockScreen()),
            ]),
        ],
      )),
    );
  }
}
