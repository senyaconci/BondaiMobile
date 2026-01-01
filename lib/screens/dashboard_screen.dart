import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/participant_provider.dart';
import '../providers/matches_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/profile_header.dart';
import '../widgets/activity_card.dart';
import '../widgets/formatted_text.dart';

/// Dashboard content - used inside MainShell tabs
class DashboardContent extends StatefulWidget {
  const DashboardContent({super.key});

  @override
  State<DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends State<DashboardContent> {
  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final participant = context.read<ParticipantProvider>().participant;
    if (participant != null) {
      context.read<MatchesProvider>().loadMatches(participant.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<ParticipantProvider, MatchesProvider>(
      builder: (context, participantProvider, matchesProvider, child) {
        final participant = participantProvider.participant;
        
        if (participant == null) {
          return const Center(child: Text('No participant loaded'));
        }

        final totalMatches = matchesProvider.matches.length;
        final meetingsCount = matchesProvider.matchesWithMeetings.length;

        return RefreshIndicator(
          onRefresh: () async {
            await participantProvider.refresh();
            await matchesProvider.loadMatches(participant.id);
          },
          child: CustomScrollView(
            slivers: [
              // Profile header
              SliverToBoxAdapter(
                child: ProfileHeader(participant: participant),
              ),

              // Activity summary
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Activity Summary',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ActivityCard(
                              icon: Icons.people,
                              label: 'Matches',
                              value: '$totalMatches',
                              color: AppTheme.primaryBlue,
                              onTap: () {}, // Tab navigation handles this
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ActivityCard(
                              icon: Icons.calendar_today,
                              label: 'Meetings',
                              value: '$meetingsCount',
                              color: AppTheme.accentGreen,
                              onTap: () {}, // Tab navigation handles this
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Profile section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Profile',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (participant.company != null) ...[
                                _buildInfoRow(Icons.business, 
                                  '${participant.title ?? ''} ${participant.title != null ? 'at' : ''} ${participant.company}'),
                                const SizedBox(height: 8),
                              ],
                              if (participant.email != null) ...[
                                _buildInfoRow(Icons.email, participant.email!),
                                const SizedBox(height: 8),
                              ],
                              if (participant.phoneNumber != null) ...[
                                _buildInfoRow(Icons.phone, participant.phoneNumber!),
                                const SizedBox(height: 8),
                              ],
                              if (participant.location != null) ...[
                                _buildInfoRow(Icons.location_on, participant.location!),
                                const SizedBox(height: 8),
                              ],
                              if (participant.linkedinUrl != null) ...[
                                _buildLinkRow(
                                  Icons.link,
                                  'LinkedIn Profile',
                                  participant.linkedinUrl!,
                                ),
                                const SizedBox(height: 8),
                              ],
                              if (participant.websiteUrl != null)
                                _buildLinkRow(
                                  Icons.language,
                                  participant.websiteUrl!.replaceAll(RegExp(r'^https?://'), ''),
                                  participant.websiteUrl!,
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (participant.profileDescription != null) ...[
                        const SizedBox(height: 12),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'About',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 8),
                                FormattedTextBlock(text: participant.profileDescription!),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Bottom padding
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildLinkRow(IconData icon, String displayText, String url) {
    return GestureDetector(
      onTap: () async {
        final uri = Uri.parse(url);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryBlue),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              displayText,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.primaryBlue,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

