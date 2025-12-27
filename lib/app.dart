import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'providers/participant_provider.dart';
import 'screens/scan_screen.dart';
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
      home: Consumer<ParticipantProvider>(
        builder: (context, provider, child) {
          // If participant is loaded, go to main shell with tabs
          // Otherwise, show scan screen
          if (provider.isLoggedIn) {
            return const MainShell();
          }
          return const ScanScreen();
        },
      ),
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/':
            return MaterialPageRoute(
              builder: (_) => const ScanScreen(),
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
              builder: (_) => const ScanScreen(),
            );
        }
      },
    );
  }
}

