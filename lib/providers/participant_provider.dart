import 'package:flutter/foundation.dart';
import '../models/participant.dart';
import '../services/api_service.dart';

class ParticipantProvider extends ChangeNotifier {
  Participant? _participant;
  bool _isLoading = false;
  String? _error;
  bool _isInitialized = false;

  Participant? get participant => _participant;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _participant != null;
  bool get isInitialized => _isInitialized;

  final ApiService _apiService = ApiService();

  /// Try to restore a previous session
  Future<bool> tryRestoreSession() async {
    if (_isInitialized) return isLoggedIn;
    
    _isLoading = true;
    notifyListeners();

    try {
      final sessionData = await _apiService.restoreSession();
      if (sessionData != null && sessionData['participant'] != null) {
        // Fetch full participant data
        final participantData = sessionData['participant'];
        final fullParticipant = await _apiService.getParticipant(participantData['id']);
        if (fullParticipant != null) {
          _participant = fullParticipant;
          _isInitialized = true;
          _isLoading = false;
          notifyListeners();
          return true;
        }
      }
    } catch (e) {
      print('Session restore error: $e');
    }

    _isInitialized = true;
    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// Login with email and password
  Future<bool> loginWithCredentials(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _apiService.login(email, password);
      
      if (result != null && result['success'] == true) {
        // Check if this is a participant login
        if (result['participant'] != null) {
          final participantData = result['participant'];
          final fullParticipant = await _apiService.getParticipant(participantData['id']);
          if (fullParticipant != null) {
            _participant = fullParticipant;
            _isLoading = false;
            notifyListeners();
            return true;
          }
        }
        
        // Not a participant login (organizer) - can't use mobile app
        _error = 'This account is not a participant account. Please use the web app.';
        await _apiService.clearSession();
      } else {
        _error = result?['error'] ?? 'Login failed';
      }
    } catch (e) {
      _error = 'Login failed: $e';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// Login via QR one-time token
  Future<bool> loginWithQrToken(String token) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _apiService.redeemQrToken(token);
      
      if (result != null && result['success'] == true && result['participant'] != null) {
        final participantData = result['participant'];
        final fullParticipant = await _apiService.getParticipant(participantData['id']);
        if (fullParticipant != null) {
          _participant = fullParticipant;
          _isLoading = false;
          notifyListeners();
          return true;
        }
      }
      
      _error = result?['error'] ?? 'Invalid QR code';
    } catch (e) {
      _error = 'QR login failed: $e';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// Load participant from QR code data
  Future<bool> loadFromQrCode(String qrData) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Log the raw QR data for debugging
      print('🔍 Scanned QR data: "$qrData"');
      print('🔍 QR data length: ${qrData.length}');
      
      // QR format: "bondai://participant/{participantId}?pool={poolId}"
      // or simple: "{participantId}|{poolId}"
      final parsed = _parseQrData(qrData);
      if (parsed == null) {
        _error = 'Invalid QR code format. Scanned: "${qrData.substring(0, qrData.length > 50 ? 50 : qrData.length)}..."';
        print('❌ Failed to parse QR data');
        _isLoading = false;
        notifyListeners();
        return false;
      }
      
      print('✅ Parsed QR data: participantId=${parsed['participantId']}, poolId=${parsed['poolId']}');

      final participant = await _apiService.getParticipant(parsed['participantId']!);
      if (participant != null) {
        _participant = participant;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _error = 'Participant not found';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Failed to load participant: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Parse QR code data
  Map<String, String>? _parseQrData(String qrData) {
    // Try URI format first: bondai://participant/{id}?pool={poolId}
    if (qrData.startsWith('bondai://')) {
      final uri = Uri.tryParse(qrData);
      if (uri != null && uri.pathSegments.length >= 2) {
        return {
          'participantId': uri.pathSegments[1],
          'poolId': uri.queryParameters['pool'] ?? '',
        };
      }
    }

    // Try simple pipe format: {participantId}|{poolId}
    if (qrData.contains('|')) {
      final parts = qrData.split('|');
      if (parts.length >= 2) {
        return {
          'participantId': parts[0],
          'poolId': parts[1],
        };
      }
    }

    // Try JSON format
    try {
      final Map<String, dynamic> json = 
          Map<String, dynamic>.from(Uri.decodeFull(qrData) as Map);
      if (json.containsKey('participantId')) {
        return {
          'participantId': json['participantId'],
          'poolId': json['poolId'] ?? '',
        };
      }
    } catch (_) {}

    // Try just participant ID (assume poolId will come from API)
    if (qrData.length == 36 && qrData.contains('-')) {
      // Looks like a UUID
      return {'participantId': qrData, 'poolId': ''};
    }

    return null;
  }

  /// Refresh participant data
  Future<void> refresh() async {
    if (_participant == null) return;
    
    _isLoading = true;
    notifyListeners();

    final updated = await _apiService.getParticipant(_participant!.id);
    if (updated != null) {
      _participant = updated;
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Logout / clear participant
  Future<void> logout() async {
    await _apiService.logout();
    _participant = null;
    _error = null;
    notifyListeners();
  }

  /// Update profile
  Future<bool> updateProfile(Map<String, dynamic> updates) async {
    if (_participant == null) return false;

    final success = await _apiService.updateProfile(
      poolId: _participant!.poolId,
      participantId: _participant!.id,
      updates: updates,
    );

    if (success) {
      await refresh();
    }

    return success;
  }
}


