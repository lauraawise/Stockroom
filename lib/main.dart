import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_scope.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/state_views.dart';
import 'features/authentication/presentation/auth_controller.dart';
import 'features/authentication/presentation/login_page.dart';
import 'features/shell/app_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StockroomApp());
}

/// Widget akar aplikasi Stockroom yang mengelola dependensi, tema, dan status autentikasi.
class StockroomApp extends StatefulWidget {
  const StockroomApp({super.key, this.dependencies});

  final StockroomDependencies? dependencies;

  @override
  State<StockroomApp> createState() => _StockroomAppState();
}

class _StockroomAppState extends State<StockroomApp> {
  late final StockroomDependencies _deps =
      widget.dependencies ?? StockroomDependencies.create();

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _deps.preferences.load();
    final savedUrl = _deps.preferences.savedApiUrl;
    if (savedUrl != null && savedUrl.isNotEmpty) {
      _deps.apiClient.updateBaseUrl(savedUrl);
    }
    await _deps.auth.restoreSession();
    if (_deps.auth.isAuthenticated) {
      _deps.refreshAllData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StockroomScope(
      deps: _deps,
      child: ListenableBuilder(
        listenable: Listenable.merge([_deps.preferences, _deps.auth]),
        builder: (context, _) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Stockroom',
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: _deps.preferences.themeMode,
            locale: const Locale('id', 'ID'),
            supportedLocales: const [
              Locale('id', 'ID'),
              Locale('en', 'US'),
            ],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: switch (_deps.auth.status) {
              AuthStatus.unknown => const Scaffold(
                  body: LoadingStateView(message: 'Memeriksa sesi pengguna...'),
                ),
              AuthStatus.unauthenticated => const LoginPage(),
              AuthStatus.authenticated => const AppShell(),
            },
          );
        },
      ),
    );
  }
}
