import 'package:flutter/material.dart';
import '../models/match.dart';
import '../theme/app_theme.dart';

class MatchCard extends StatelessWidget {
  final TradingMatch match;
  final String currentParticipantId;
  final VoidCallback? onTap;

  const MatchCard({
    super.key,
    required this.match,
    required this.currentParticipantId,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final other = match.getOtherParticipant(currentParticipantId);
    final meeting = match.scheduledMeeting;
    
    // Determine my response status if there's a meeting
    String? myResponse;
    if (meeting != null) {
      myResponse = match.buyerId == currentParticipantId 
          ? meeting.buyerResponse 
          : meeting.sellerResponse;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row
              Row(
                children: [
                  // Avatar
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
                  
                  // Name and company
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          other?.name ?? 'Unknown',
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
                  
                  // Score badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getScoreColor(match.score).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.star,
                          size: 16,
                          color: _getScoreColor(match.score),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${match.score}',
                          style: TextStyle(
                            color: _getScoreColor(match.score),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              // Executive summary preview
              if (match.getExecutiveSummary(currentParticipantId) != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    match.getExecutiveSummary(currentParticipantId)!,
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ] else if (match.reasons.isNotEmpty) ...[
                // Fallback to reasons if no executive summary
                const SizedBox(height: 12),
                Text(
                  '💡 ${match.reasons.first}',
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              
              
              // Arrow indicator
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'View details',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_forward,
                    size: 14,
                    color: AppTheme.primaryBlue,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getScoreColor(int score) {
    if (score >= 9) return AppTheme.accentGreen;
    if (score >= 7) return AppTheme.primaryBlue;
    return AppTheme.warningOrange;
  }

  Color _getResponseColor(String response) {
    switch (response) {
      case 'accepted':
        return AppTheme.accentGreen;
      case 'declined':
        return AppTheme.errorRed;
      default:
        return AppTheme.warningOrange;
    }
  }
}


