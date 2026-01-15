import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/participant_provider.dart';
import '../providers/matches_provider.dart';
import '../models/match.dart';
import '../theme/app_theme.dart';
import '../widgets/meeting_recording_widget.dart';
import 'meeting_recording_screen.dart';

class MeetingsScreen extends StatelessWidget {
  const MeetingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Meetings'),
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

          // Get only matches that have scheduled meetings
          final meetings = matchesProvider.matchesWithMeetings;

          if (meetings.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('📅', style: TextStyle(fontSize: 64)),
                  const SizedBox(height: 16),
                  Text(
                    'No meetings scheduled',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'When matches are scheduled,\nthey will appear here',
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
              itemCount: meetings.length,
              itemBuilder: (context, index) {
                final match = meetings[index];
                return _MeetingCard(
                  match: match,
                  currentParticipantId: participant.id,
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
}

class _MeetingCard extends StatefulWidget {
  final TradingMatch match;
  final String currentParticipantId;

  const _MeetingCard({
    required this.match,
    required this.currentParticipantId,
  });

  @override
  State<_MeetingCard> createState() => _MeetingCardState();
}

class _MeetingCardState extends State<_MeetingCard> {
  @override
  Widget build(BuildContext context) {
    final other = widget.match.getOtherParticipant(widget.currentParticipantId);
    final meeting = widget.match.scheduledMeeting!;
    
    // Debug logging
    print('🔍 Meeting ${meeting.id}: hasRecording=${meeting.hasRecording}, recordingUrl=${meeting.recordingUrl}, transcript length=${meeting.transcript?.length ?? 0}');
    
    // Determine my response status
    final myResponse = widget.match.buyerId == widget.currentParticipantId 
        ? meeting.buyerResponse 
        : meeting.sellerResponse;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with participant info
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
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
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Meeting with ${other?.name ?? "Unknown"}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (other?.company != null)
                        Text(
                          other!.company!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                // Match score
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${widget.match.score}/10',
                    style: const TextStyle(
                      color: AppTheme.primaryBlue,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),

            // Executive Summary
            if (widget.match.getExecutiveSummary(widget.currentParticipantId) != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.primaryBlue.withOpacity(0.1)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.summarize, size: 16, color: AppTheme.primaryBlue),
                        const SizedBox(width: 6),
                        Text(
                          'Executive Summary',
                          style: TextStyle(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.match.getExecutiveSummary(widget.currentParticipantId)!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            
            // Meeting time
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.schedule, size: 20, color: AppTheme.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meeting.formattedDateTime,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '${meeting.startTime} - ${meeting.endTime}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  // Status badge - only show if declined
                  if (myResponse == 'declined')
                    _buildStatusBadge(myResponse),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Recording widget (if exists)
            if (meeting.hasRecording) ...[
              MeetingRecordingWidget(meeting: meeting),
              const SizedBox(height: 16),
            ],
            
            // Action buttons based on status (hide if recording exists)
            if (!meeting.hasRecording)
              _buildActionButtons(context, myResponse, meeting),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String response) {
    // Only show badge for declined status
    if (response != 'declined') return const SizedBox.shrink();
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.errorRed.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cancel, size: 14, color: AppTheme.errorRed),
          SizedBox(width: 4),
          Text(
            'Declined',
            style: TextStyle(
              color: AppTheme.errorRed,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, String myResponse, ScheduledMeeting meeting) {
    // If not declined, show Start Meeting and Can't Come buttons
    if (myResponse == 'pending' || myResponse == 'accepted') {
      const buttonHeight = 48.0;
      const fontSize = 14.0;
      
      return Row(
        children: [
          Expanded(
            child: SizedBox(
              height: buttonHeight,
              child: OutlinedButton(
                onPressed: () => _respondToMeeting(context, 'declined'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.errorRed,
                  side: const BorderSide(color: AppTheme.errorRed),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text(
                  "Can't Come",
                  style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: buttonHeight,
              child: ElevatedButton.icon(
                onPressed: () => _startMeetingRecording(context),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.mic, size: 18),
                label: const Text(
                  'Start',
                  style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      );
    }
    
    // If declined, show nothing
    return const SizedBox.shrink();
  }

  void _respondToMeeting(BuildContext context, String response) {
    final matchesProvider = context.read<MatchesProvider>();
    
    // Optimistic update - fire and forget, UI updates immediately
    matchesProvider.respondToMeeting(
      meetingId: widget.match.scheduledMeeting!.id,
      participantId: widget.currentParticipantId,
      response: response,
    ).then((success) {
      // Show error only if failed
      if (!success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update - please try again'),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    });
  }

  void _startMeetingRecording(BuildContext context) async {
    final other = widget.match.getOtherParticipant(widget.currentParticipantId);
    
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => MeetingRecordingScreen(
          meetingId: widget.match.scheduledMeeting!.id,
          participantId: widget.currentParticipantId,
          counterpartyName: other?.name ?? 'Unknown',
          executiveSummary: widget.match.getExecutiveSummary(widget.currentParticipantId),
        ),
      ),
    );

    // Refresh meetings if recording was saved
    if (result == true && context.mounted) {
      final participant = context.read<ParticipantProvider>().participant;
      if (participant != null) {
        context.read<MatchesProvider>().loadMatches(participant.id);
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Meeting recording saved!'),
          backgroundColor: AppTheme.accentGreen,
        ),
      );
    }
  }
}

