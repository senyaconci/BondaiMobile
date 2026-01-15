import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'providers/participant_provider.dart';
import 'services/deep_link_service.dart';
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
  InviteSource? _inviteSource;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Initialize deep link service
    final deepLinkService = context.read<DeepLinkService>();
    final initialDeepLink = await deepLinkService.initialize();
    
    final provider = context.read<ParticipantProvider>();
    
    // Handle initial deep link
    if (initialDeepLink != null) {
      print('📊 App opened via deep link: ${initialDeepLink.type}');
      if (initialDeepLink.type == DeepLinkType.qrLogin) {
        await _handleQrLoginDeepLink(initialDeepLink.params['token']!, provider);
      } else if (initialDeepLink.type == DeepLinkType.login) {
        _inviteSource = initialDeepLink.source;
      }
    }
    
    // Listen for deep links while app is running
    deepLinkService.onDeepLink = (data) {
      print('📊 Deep link received while app running: ${data.type}');
      if (data.type == DeepLinkType.qrLogin) {
        _handleQrLoginDeepLink(data.params['token']!, provider);
      } else if (data.type == DeepLinkType.login) {
        setState(() => _inviteSource = data.source);
      }
    };
    
    // Restore session if not already logged in via deep link
    if (!provider.isLoggedIn) {
      await provider.tryRestoreSession();
    }
    
    if (mounted) {
      setState(() => _initialized = true);
    }
  }

  Future<void> _handleQrLoginDeepLink(String token, ParticipantProvider provider) async {
    print('🔐 Attempting QR login via deep link');
    final success = await provider.loginWithQrToken(token);
    if (success) {
      print('✅ QR deep link login successful');
    } else {
      print('❌ QR deep link login failed: ${provider.error}');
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
        return LoginScreen(inviteSource: _inviteSource);
      },
    );
  }
}

