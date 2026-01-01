import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/participant_provider.dart';
import 'providers/matches_provider.dart';
import 'services/deep_link_service.dart';
import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize deep link service
  final deepLinkService = DeepLinkService();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ParticipantProvider()),
        ChangeNotifierProvider(create: (_) => MatchesProvider()),
        Provider<DeepLinkService>.value(value: deepLinkService),
      ],
      child: const BondaiApp(),
    ),
  );
}


