import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/participant.dart';
import '../models/match.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  String? _sessionToken;
  
  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (_sessionToken != null) 'Authorization': 'Bearer $_sessionToken',
  };

  /// Set session token (called after login)
  void setSessionToken(String? token) {
    _sessionToken = token;
  }

  /// Get stored session token
  String? get sessionToken => _sessionToken;

  /// Login with email and password
  Future<Map<String, dynamic>?> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          _sessionToken = data['sessionToken'];
          // Store token persistently
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('sessionToken', _sessionToken!);
          await prefs.setString('authRole', data['role'] ?? 'participant');
          
          return data;
        }
      }
      
      final errorData = jsonDecode(response.body);
      return {'success': false, 'error': errorData['error'] ?? 'Login failed'};
    } catch (e) {
      print('Login error: $e');
      return {'success': false, 'error': 'Network error. Please try again.'};
    }
  }

  /// Redeem QR one-time token
  Future<Map<String, dynamic>?> redeemQrToken(String scannedValue) async {
    try {
      // Extract token from URL if scanned value is a full URL
      final token = _extractTokenFromQrValue(scannedValue);
      
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/participant-auth/redeem-qr-token'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          _sessionToken = data['sessionToken'];
          // Store token persistently
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('sessionToken', _sessionToken!);
          await prefs.setString('authRole', 'participant');
          
          return data;
        }
      }
      
      final errorData = jsonDecode(response.body);
      return {'success': false, 'error': errorData['error'] ?? 'Invalid QR code'};
    } catch (e) {
      print('QR token error: $e');
      return {'success': false, 'error': 'Network error. Please try again.'};
    }
  }

  /// Check if we have a stored session and validate it
  Future<Map<String, dynamic>?> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedToken = prefs.getString('sessionToken');
      final authRole = prefs.getString('authRole');
      
      if (storedToken == null) return null;
      
      _sessionToken = storedToken;
      
      // Try to validate the session
      final endpoint = authRole == 'participant' 
          ? '${ApiConfig.baseUrl}/participant-auth/me'
          : '${ApiConfig.baseUrl}/auth/me';
          
      final response = await http.get(
        Uri.parse(endpoint),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return data;
        }
      }
      
      // Session invalid - clear stored token
      await clearSession();
      return null;
    } catch (e) {
      print('Restore session error: $e');
      return null;
    }
  }

  /// Logout and clear session
  Future<void> logout() async {
    try {
      if (_sessionToken != null) {
        await http.post(
          Uri.parse('${ApiConfig.baseUrl}/participant-auth/logout'),
          headers: _headers,
        );
      }
    } catch (e) {
      print('Logout error: $e');
    } finally {
      await clearSession();
    }
  }

  /// Clear stored session
  Future<void> clearSession() async {
    _sessionToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('sessionToken');
    await prefs.remove('authRole');
  }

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

  /// Extract token from QR scanned value (handles both raw tokens and URLs)
  String _extractTokenFromQrValue(String scannedValue) {
    // Check if it's a URL containing /qr-login/
    if (scannedValue.contains('/qr-login/')) {
      final uri = Uri.tryParse(scannedValue);
      if (uri != null && uri.pathSegments.isNotEmpty) {
        final qrLoginIndex = uri.pathSegments.indexOf('qr-login');
        if (qrLoginIndex >= 0 && qrLoginIndex < uri.pathSegments.length - 1) {
          return uri.pathSegments[qrLoginIndex + 1];
        }
      }
    }
    // Return as-is if it's already just a token
    return scannedValue;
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

