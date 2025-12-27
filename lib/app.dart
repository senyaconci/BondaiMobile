import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'providers/participant_provider.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'screens/match_detail_screen.dart';
import 'models/match.dart';

class BondaiApp extends StatelessWidget {
  const BondaiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bondai Trading',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const _AuthWrapper(),
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/':
          case '/login':
            return MaterialPageRoute(
              builder: (_) => const LoginScreen(),
            );
          case '/dashboard':
            return MaterialPageRoute(
              builder: (_) => const MainShell(initialIndex: 0),
            );
          case '/matches':
            return MaterialPageRoute(
              builder: (_) => const MainShell(initialIndex: 1),
            );
          case '/match-detail':
            final match = settings.arguments as TradingMatch;
            return MaterialPageRoute(
              builder: (_) => MatchDetailScreen(match: match),
            );
          case '/meetings':
            return MaterialPageRoute(
              builder: (_) => const MainShell(initialIndex: 2),
            );
          case '/settings':
            return MaterialPageRoute(
              builder: (_) => const MainShell(initialIndex: 3),
            );
          default:
            return MaterialPageRoute(
              builder: (_) => const LoginScreen(),
            );
        }
      },
    );
  }
}

/// Wrapper that handles session restoration on app start
class _AuthWrapper extends StatefulWidget {
  const _AuthWrapper();

  @override
  State<_AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<_AuthWrapper> {
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _tryRestoreSession();
  }

  Future<void> _tryRestoreSession() async {
    final provider = context.read<ParticipantProvider>();
    await provider.tryRestoreSession();
    if (mounted) {
      setState(() => _initialized = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ParticipantProvider>(
      builder: (context, provider, child) {
        // Show loading while checking for stored session
        if (!_initialized || provider.isLoading) {
          return Scaffold(
            backgroundColor: AppTheme.backgroundLight,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Bondai',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const CircularProgressIndicator(),
                ],
              ),
            ),
          );
        }

        // Show main app if logged in, otherwise show login
        if (provider.isLoggedIn) {
          return const MainShell();
        }
        return const LoginScreen();
      },
    );
  }
}

