import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../config/api_config.dart';
import '../models/participant.dart';
import '../models/match.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  final Map<String, String> _headers = {
    'Content-Type': 'application/json',
  };

  /// Fetch participant by ID (public endpoint)
  Future<Participant?> getParticipant(String participantId) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConfig.participant(participantId)),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Participant.fromJson(data['participant']);
      }
      return null;
    } catch (e) {
      print('Error fetching participant: $e');
      return null;
    }
  }

  /// Fetch matches for a participant (public endpoint - no auth required)
  Future<List<TradingMatch>> getMatches(String participantId) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConfig.participantMatches(participantId)),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final matches = data['matches'] as List? ?? [];
        
        print('📱 Fetched ${matches.length} matches');
        
        // Log recording data for debugging
        for (var m in matches) {
          if (m['scheduledMeeting'] != null) {
            final meeting = m['scheduledMeeting'];
            print('🎙️ Meeting ${meeting['id']}: recordingUrl=${meeting['recordingUrl']}, transcript=${meeting['transcript']?.substring(0, meeting['transcript']?.length > 50 ? 50 : meeting['transcript']?.length ?? 0)}');
          }
        }
        
        return matches.map((m) => TradingMatch.fromJson(m)).toList();
      }
      print('Error fetching matches: ${response.statusCode} ${response.body}');
      return [];
    } catch (e) {
      print('Error fetching matches: $e');
      return [];
    }
  }

  /// Fetch schedule for a participant (public endpoint - no auth required)
  Future<Map<String, dynamic>> getSchedule(String participantId) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConfig.participantSchedule(participantId)),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data;
      }
      print('Error fetching schedule: ${response.statusCode} ${response.body}');
      return {};
    } catch (e) {
      print('Error fetching schedule: $e');
      return {};
    }
  }

  /// Respond to a meeting (accept/decline)
  Future<bool> respondToMeeting({
    required String meetingId,
    required String participantId,
    required String response, // 'accepted' or 'declined'
  }) async {
    try {
      final res = await http.post(
        Uri.parse(ApiConfig.meetingResponse(meetingId)),
        headers: _headers,
        body: jsonEncode({
          'participantId': participantId,
          'response': response,
        }),
      );

      return res.statusCode == 200;
    } catch (e) {
      print('Error responding to meeting: $e');
      return false;
    }
  }

  /// Update participant profile
  Future<bool> updateProfile({
    required String poolId,
    required String participantId,
    required Map<String, dynamic> updates,
  }) async {
    try {
      final response = await http.patch(
        Uri.parse(ApiConfig.updateProfile(poolId, participantId)),
        headers: _headers,
        body: jsonEncode(updates),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error updating profile: $e');
      return false;
    }
  }

  /// Upload meeting recording
  Future<bool> uploadMeetingRecording({
    required String meetingId,
    required String participantId,
    required File audioFile,
  }) async {
    try {
      final uri = Uri.parse(ApiConfig.meetingRecording(meetingId));
      final request = http.MultipartRequest('POST', uri);
      
      request.fields['participantId'] = participantId;
      
      // Determine file extension and MIME type
      final fileName = audioFile.path.split('/').last;
      final extension = fileName.split('.').last.toLowerCase();
      final mimeType = _getMimeType(extension);
      
      request.files.add(await http.MultipartFile.fromPath(
        'audio',
        audioFile.path,
        filename: fileName,
        contentType: MediaType.parse(mimeType),
      ));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        print('Recording uploaded successfully');
        return true;
      }
      
      print('Error uploading recording: ${response.statusCode} ${response.body}');
      return false;
    } catch (e) {
      print('Error uploading recording: $e');
      return false;
    }
  }

  String _getMimeType(String extension) {
    switch (extension) {
      case 'm4a':
        return 'audio/mp4';
      case 'aac':
        return 'audio/aac';
      case 'wav':
        return 'audio/wav';
      case 'webm':
        return 'audio/webm';
      case 'mp3':
        return 'audio/mpeg';
      default:
        return 'audio/mp4';
    }
  }

  /// Send AI query (participant scoped)
  Future<Map<String, dynamic>?> sendAiQuery({
    required String poolId,
    required String participantId,
    required String message,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.aiQuery(poolId, participantId)),
        headers: _headers,
        body: jsonEncode({'message': message}),
      );

      final data = jsonDecode(response.body);
      
      if (response.statusCode == 200) {
        return {'success': true, 'message': data['message']};
      }
      
      return {'success': false, 'error': data['error'] ?? 'Unknown error'};
    } catch (e) {
      print('Error sending AI query: $e');
      return {'success': false, 'error': e.toString()};
    }
  }
}

