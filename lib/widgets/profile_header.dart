import 'package:flutter/material.dart';
import '../models/participant.dart';
import '../theme/app_theme.dart';

class ProfileHeader extends StatelessWidget {
  final Participant participant;

  const ProfileHeader({super.key, required this.participant});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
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
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Avatar
            CircleAvatar(
              radius: 40,
              backgroundColor: participant.isBuyer 
                  ? AppTheme.buyerColor 
                  : AppTheme.sellerColor,
              backgroundImage: participant.avatarUrl != null 
                  ? NetworkImage(participant.avatarUrl!) 
                  : null,
              child: participant.avatarUrl == null
                  ? Text(
                      participant.name.substring(0, 1).toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 12),
            
            // Name
            Text(
              participant.name,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            
            // Type badge
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: (participant.isBuyer 
                    ? AppTheme.buyerColor 
                    : AppTheme.sellerColor).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                participant.isBuyer ? '🛒 Buyer' : '💼 Seller',
                style: TextStyle(
                  color: participant.isBuyer 
                      ? AppTheme.buyerColor 
                      : AppTheme.sellerColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


