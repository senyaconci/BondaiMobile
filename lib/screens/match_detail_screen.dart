import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/match.dart';
import '../providers/participant_provider.dart';
import '../providers/matches_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/formatted_text.dart';
import '../widgets/meeting_recording_widget.dart';

class MatchDetailScreen extends StatelessWidget {
  final TradingMatch match;

  const MatchDetailScreen({super.key, required this.match});

  @override
  Widget build(BuildContext context) {
    final participant = context.watch<ParticipantProvider>().participant;
    final other = match.getOtherParticipant(participant?.id ?? '');
    final meeting = match.scheduledMeeting;

    return Scaffold(
      appBar: AppBar(
        title: Text(other?.name ?? 'Match Details'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with avatar and score
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryBlue.withOpacity(0.1),
                    Colors.white,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: other?.isBuyer == true 
                        ? AppTheme.buyerColor 
                        : AppTheme.sellerColor,
                    backgroundImage: other?.avatarUrl != null 
                        ? NetworkImage(other!.avatarUrl!) 
                        : null,
                    child: other?.avatarUrl == null
                        ? Text(
                            other?.name.substring(0, 1).toUpperCase() ?? '?',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    other?.name ?? 'Unknown',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  if (other?.company != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${other?.title ?? ''} ${other?.title != null ? 'at' : ''} ${other?.company}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: _getScoreColor(match.score).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.star,
                          size: 20,
                          color: _getScoreColor(match.score),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Match Score: ${match.score}/10',
                          style: TextStyle(
                            color: _getScoreColor(match.score),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Executive Summary
            if (match.getExecutiveSummary(participant?.id ?? '') != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Card(
                  color: AppTheme.primaryBlue.withOpacity(0.05),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.summarize, 
                              color: AppTheme.primaryBlue, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Executive Summary',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: AppTheme.primaryBlue,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          match.getExecutiveSummary(participant?.id ?? '')!,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Match reasons
            if (match.reasons.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.lightbulb, 
                              color: AppTheme.warningOrange, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Why you match',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ...match.reasons.map((reason) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• ', style: TextStyle(color: AppTheme.textSecondary)),
                              Expanded(
                                child: Text(
                                  reason,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        )),
                      ],
                    ),
                  ),
                ),
              ),

            // Contact info (LinkedIn, Website)
            if (other?.linkedinUrl != null || other?.websiteUrl != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.contact_page, 
                              color: AppTheme.primaryBlue, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Contact',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (other?.linkedinUrl != null)
                          _buildLinkRow(
                            context,
                            Icons.link,
                            'LinkedIn Profile',
                            other!.linkedinUrl!,
                          ),
                        if (other?.linkedinUrl != null && other?.websiteUrl != null)
                          const SizedBox(height: 8),
                        if (other?.websiteUrl != null)
                          _buildLinkRow(
                            context,
                            Icons.language,
                            other!.websiteUrl!.replaceAll(RegExp(r'^https?://'), ''),
                            other.websiteUrl!,
                          ),
                      ],
                    ),
                  ),
                ),
              ),

            // Profile description
            if (other?.profileDescription != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'About ${other?.name.split(' ').first}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        FormattedTextBlock(text: other!.profileDescription!),
                      ],
                    ),
                  ),
                ),
              ),

            // Meeting section
            if (meeting != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.calendar_today, 
                              color: AppTheme.primaryBlue, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Scheduled Meeting',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          meeting.formattedDateTime,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        Text(
                          '${meeting.startTime} - ${meeting.endTime}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        // Recording widget (if exists)
                        if (meeting.hasRecording) ...[
                          const SizedBox(height: 16),
                          MeetingRecordingWidget(meeting: meeting),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }


  Color _getScoreColor(int score) {
    if (score >= 9) return AppTheme.accentGreen;
    if (score >= 7) return AppTheme.primaryBlue;
    return AppTheme.warningOrange;
  }

  Widget _buildLinkRow(BuildContext context, IconData icon, String label, String url) {
    return InkWell(
      onTap: () => _launchUrl(url),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppTheme.primaryBlue),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: AppTheme.primaryBlue,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
            Icon(Icons.open_in_new, size: 16, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }

  void _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

