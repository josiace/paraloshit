import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/app_state.dart';
import 'screens/home_screen.dart';
import 'screens/auth/login_screen.dart';
import 'themes/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CodeNakaApp());
}

class CodeNakaApp extends StatelessWidget {
  const CodeNakaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState()..restoreSession(),
      child: Consumer<AppState>(
        builder: (context, state, _) {
          if (state.restoring) {
            return MaterialApp(
              theme: AppTheme.dark(),
              home: const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              ),
            );
          }
          return MaterialApp(
            title: 'CodeNaka',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark(),
            home: state.isLoggedIn ? const HomeScreen() : const LoginScreen(),
          );
        },
      ),
    );
  }
}
