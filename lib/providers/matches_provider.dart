import 'package:flutter/foundation.dart';
import '../models/match.dart';
import '../services/api_service.dart';

class MatchesProvider extends ChangeNotifier {
  List<TradingMatch> _matches = [];
  bool _isLoading = false;
  String? _error;
  String? _currentParticipantId;
  String? _currentPoolId;

  List<TradingMatch> get matches => _matches;
  bool get isLoading => _isLoading;
  String? get error => _error;

  final ApiService _apiService = ApiService();

  /// Load matches for a participant (only needs participantId now)
  Future<void> loadMatches(String participantId, {String? poolId}) async {
    _isLoading = true;
    _error = null;
    _currentParticipantId = participantId;
    if (poolId != null) _currentPoolId = poolId;
    notifyListeners();

    try {
      _matches = await _apiService.getMatches(participantId);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load matches: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Get matches with scheduled meetings (sorted by day and time)
  List<TradingMatch> get matchesWithMeetings {
    final withMeetings = _matches.where((m) => m.scheduledMeeting != null).toList();
    
    // Sort by day, then by start time
    withMeetings.sort((a, b) {
      final meetingA = a.scheduledMeeting!;
      final meetingB = b.scheduledMeeting!;
      
      // First compare by day
      final dayCompare = meetingA.day.compareTo(meetingB.day);
      if (dayCompare != 0) return dayCompare;
      
      // Then by start time
      return meetingA.startTime.compareTo(meetingB.startTime);
    });
    
    return withMeetings;
  }

  /// Get matches pending response (has meeting, needs response)
  List<TradingMatch> getPendingMeetings(String participantId) {
    return _matches.where((m) {
      if (m.scheduledMeeting == null) return false;
      final meeting = m.scheduledMeeting!;
      
      // Check if this participant hasn't responded yet
      if (m.buyerId == participantId) {
        return meeting.buyerResponse == 'pending';
      } else if (m.sellerId == participantId) {
        return meeting.sellerResponse == 'pending';
      }
      return false;
    }).toList();
  }

  /// Respond to a meeting (optimistic update)
  Future<bool> respondToMeeting({
    required String meetingId,
    required String participantId,
    required String response,
  }) async {
    // Optimistically update local state immediately
    _updateMeetingResponseLocally(meetingId, participantId, response);
    notifyListeners();

    // Make API call in background
    final success = await _apiService.respondToMeeting(
      meetingId: meetingId,
      participantId: participantId,
      response: response,
    );

    if (!success && _currentParticipantId != null) {
      // Revert on failure - reload from server
      await loadMatches(_currentParticipantId!);
    }

    return success;
  }

  /// Update meeting response locally for optimistic UI
  void _updateMeetingResponseLocally(String meetingId, String participantId, String response) {
    for (int i = 0; i < _matches.length; i++) {
      final match = _matches[i];
      if (match.scheduledMeeting?.id == meetingId) {
        final meeting = match.scheduledMeeting!;
        final isBuyer = match.buyerId == participantId;
        
        // Create updated meeting
        final updatedMeeting = ScheduledMeeting(
          id: meeting.id,
          day: meeting.day,
          startTime: meeting.startTime,
          endTime: meeting.endTime,
          status: meeting.status,
          meetingLink: meeting.meetingLink,
          buyerResponse: isBuyer ? response : meeting.buyerResponse,
          sellerResponse: isBuyer ? meeting.sellerResponse : response,
          recordingUrl: meeting.recordingUrl,
          transcript: meeting.transcript,
        );
        
        // Create updated match with new meeting
        _matches[i] = TradingMatch(
          id: match.id,
          poolId: match.poolId,
          buyerId: match.buyerId,
          sellerId: match.sellerId,
          score: match.score,
          reasons: match.reasons,
          status: match.status,
          buyer: match.buyer,
          seller: match.seller,
          scheduledMeeting: updatedMeeting,
          createdAt: match.createdAt,
        );
        break;
      }
    }
  }

  /// Clear matches (on logout)
  void clear() {
    _matches = [];
    _error = null;
    _currentParticipantId = null;
    _currentPoolId = null;
    notifyListeners();
  }
}

