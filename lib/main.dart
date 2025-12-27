import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/participant_provider.dart';
import 'providers/matches_provider.dart';
import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ParticipantProvider()),
        ChangeNotifierProvider(create: (_) => MatchesProvider()),
      ],
      child: const BondaiApp(),
    ),
  );
}


