import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/brisket_repository.dart';
import 'services/firestore_repository.dart';
import 'services/local_repository.dart';
import 'state/brisket_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  BrisketRepository repository = LocalBrisketRepository();

  // إذا تم ربط مشروع Firebase عبر `flutterfire configure` يعمل التطبيق سحابياً تلقائياً
  if (DefaultFirebaseOptions.isConfigured) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      repository = FirestoreBrisketRepository();
    } catch (_) {
      repository = LocalBrisketRepository();
    }
  }

  runApp(BrisketApp(repository: repository));
}

class BrisketApp extends StatelessWidget {
  const BrisketApp({super.key, required this.repository});

  final BrisketRepository repository;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => BrisketProvider(repository: repository)..initialize(),
      child: MaterialApp(
        title: 'Brisket — إدارة مطعم المشويات',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        themeMode: ThemeMode.dark,
        darkTheme: BrisketTheme.darkTheme(),
        theme: BrisketTheme.darkTheme(),
        home: const _RootGate(),
      ),
    );
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BrisketProvider>();

    if (provider.isInitializing) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: BrisketColors.ember),
              SizedBox(height: 14),
              Text(
                'جاري تجهيز نظام Brisket...',
                style: TextStyle(color: BrisketColors.stoneText),
              ),
            ],
          ),
        ),
      );
    }

    if (provider.currentStaff == null) {
      return const LoginScreen();
    }

    return const HomeShell();
  }
}
