import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/participant_provider.dart';
import '../providers/matches_provider.dart';
import '../models/match.dart';
import '../theme/app_theme.dart';
import '../widgets/match_card.dart';

class MatchesScreen extends StatelessWidget {
  const MatchesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Matches'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _refresh(context),
          ),
        ],
      ),
      body: Consumer2<ParticipantProvider, MatchesProvider>(
        builder: (context, participantProvider, matchesProvider, child) {
          final participant = participantProvider.participant;
          
          if (participant == null) {
            return const Center(child: Text('No participant loaded'));
          }

          if (matchesProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (matchesProvider.error != null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: AppTheme.errorRed),
                  const SizedBox(height: 16),
                  Text(matchesProvider.error!),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => _refresh(context),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final matches = matchesProvider.matches;

          if (matches.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🤝', style: TextStyle(fontSize: 64)),
                  const SizedBox(height: 16),
                  Text(
                    'No matches yet',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    participant.isBuyer
                        ? 'We\'re finding the best sellers for you'
                        : 'We\'re finding interested buyers for you',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _refresh(context),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: matches.length,
              itemBuilder: (context, index) {
                final match = matches[index];
                return MatchCard(
                  match: match,
                  currentParticipantId: participant.id,
                  onTap: () => _openMatchDetail(context, match),
                );
              },
            ),
          );
        },
      ),
    );
  }

  void _refresh(BuildContext context) {
    final participant = context.read<ParticipantProvider>().participant;
    if (participant != null) {
      context.read<MatchesProvider>().loadMatches(participant.id);
    }
  }

  void _openMatchDetail(BuildContext context, TradingMatch match) {
    Navigator.pushNamed(context, '/match-detail', arguments: match);
  }
}

