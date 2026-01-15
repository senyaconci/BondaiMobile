import 'participant.dart';

class TradingMatch {
  final String id;
  final String poolId;
  final String buyerId;
  final String sellerId;
  final int score;
  final List<String> reasons;
  final String? buyerMatchProfile;
  final String? sellerMatchProfile;
  final String status;
  final Participant? buyer;
  final Participant? seller;
  final ScheduledMeeting? scheduledMeeting;
  final DateTime createdAt;

  TradingMatch({
    required this.id,
    required this.poolId,
    required this.buyerId,
    required this.sellerId,
    required this.score,
    required this.reasons,
    this.buyerMatchProfile,
    this.sellerMatchProfile,
    required this.status,
    this.buyer,
    this.seller,
    this.scheduledMeeting,
    required this.createdAt,
  });

  /// Get the executive summary for a given participant
  String? getExecutiveSummary(String myId) {
    if (buyerId == myId) return buyerMatchProfile;
    if (sellerId == myId) return sellerMatchProfile;
    return null;
  }

  /// Get the "other" participant for a given participant
  Participant? getOtherParticipant(String myId) {
    if (buyerId == myId) return seller;
    if (sellerId == myId) return buyer;
    return null;
  }

  factory TradingMatch.fromJson(Map<String, dynamic> json) {
    return TradingMatch(
      id: json['id'] ?? '',
      poolId: json['poolId'] ?? '',
      buyerId: json['buyerId'] ?? '',
      sellerId: json['sellerId'] ?? '',
      score: json['matchScore'] ?? json['score'] ?? 0,
      reasons: json['reasons'] != null 
          ? List<String>.from(json['reasons']) 
          : [],
      buyerMatchProfile: json['buyerMatchProfile'],
      sellerMatchProfile: json['sellerMatchProfile'],
      status: json['status'] ?? 'pending',
      buyer: json['buyer'] != null ? Participant.fromJson(json['buyer']) : null,
      seller: json['seller'] != null ? Participant.fromJson(json['seller']) : null,
      scheduledMeeting: json['scheduledMeeting'] != null 
          ? ScheduledMeeting.fromJson(json['scheduledMeeting']) 
          : null,
      createdAt: json['createdAt'] != null 
          ? DateTime.parse(json['createdAt']) 
          : DateTime.now(),
    );
  }
}

class ScheduledMeeting {
  final String id;
  final String day; // "2025-12-09"
  final String startTime; // "09:00"
  final String endTime; // "09:15"
  final String status; // "scheduled", "completed"
  final String? meetingLink;
  final String buyerResponse; // 'pending', 'accepted', 'declined'
  final String sellerResponse;
  final String? recordingUrl;
  final String? transcript;

  ScheduledMeeting({
    required this.id,
    required this.day,
    required this.startTime,
    required this.endTime,
    required this.status,
    this.meetingLink,
    required this.buyerResponse,
    required this.sellerResponse,
    this.recordingUrl,
    this.transcript,
  });

  bool get hasRecording => recordingUrl != null && recordingUrl!.isNotEmpty;

  /// Get formatted date/time string
  String get formattedDateTime {
    try {
      final date = DateTime.parse(day);
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[date.month - 1]} ${date.day}, ${date.year} at $startTime';
    } catch (e) {
      return '$day at $startTime';
    }
  }

  factory ScheduledMeeting.fromJson(Map<String, dynamic> json) {
    return ScheduledMeeting(
      id: json['id'] ?? '',
      day: json['day'] ?? '',
      startTime: json['startTime'] ?? '',
      endTime: json['endTime'] ?? '',
      status: json['status'] ?? 'scheduled',
      meetingLink: json['meetingLink'],
      buyerResponse: json['buyerResponse'] ?? 'pending',
      sellerResponse: json['sellerResponse'] ?? 'pending',
      recordingUrl: json['recordingUrl'],
      transcript: json['transcript'],
    );
  }
}

