import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/screens/splash_screen.dart';
import 'firebase_options.dart';
import 'routing/app_router.dart';
import 'services/firebase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _SmartCookBootstrapApp());
}

class _SmartCookBootstrapApp extends StatefulWidget {
  const _SmartCookBootstrapApp();

  @override
  State<_SmartCookBootstrapApp> createState() => _SmartCookBootstrapAppState();
}

class _SmartCookBootstrapAppState extends State<_SmartCookBootstrapApp> {
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await FirebaseService.initialize(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (!mounted) return;
    setState(() => _initialized = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_initialized) {
      return const ProviderScope(child: SmartCookApp());
    }
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const SmartCookSplashScreen(),
    );
  }
}

class SmartCookApp extends ConsumerWidget {
  const SmartCookApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: router,
    );
  }
}
