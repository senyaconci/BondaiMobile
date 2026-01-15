import 'dart:async';
import 'package:app_links/app_links.dart';

/// Handles incoming deep links (bondai://)
class DeepLinkService {
  static final DeepLinkService _instance = DeepLinkService._internal();
  factory DeepLinkService() => _instance;
  DeepLinkService._internal();

  final _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;
  
  // Callback for when a deep link is received
  void Function(DeepLinkData)? onDeepLink;
  
  /// Initialize the deep link listener
  Future<DeepLinkData?> initialize() async {
    // Get the initial link if app was opened via deep link
    final initialLink = await _appLinks.getInitialLink();
    
    // Listen for incoming links while app is running
    _linkSubscription = _appLinks.uriLinkStream.listen((uri) {
      final data = _parseDeepLink(uri);
      if (data != null && onDeepLink != null) {
        onDeepLink!(data);
      }
    });
    
    // Return initial link data if exists
    if (initialLink != null) {
      return _parseDeepLink(initialLink);
    }
    return null;
  }
  
  /// Parse a deep link URI into structured data
  DeepLinkData? _parseDeepLink(Uri uri) {
    print('🔗 Deep link received: $uri');
    
    // Handle bondai:// scheme
    if (uri.scheme != 'bondai') return null;
    
    final path = uri.host.isNotEmpty ? uri.host : uri.path;
    final params = uri.queryParameters;
    
    switch (path) {
      case 'login':
        final source = params['source']; // 's' for SMS, 'm' for email
        return DeepLinkData(
          type: DeepLinkType.login,
          source: source == 's' ? InviteSource.sms : InviteSource.email,
        );
      case 'qr-login':
        final token = params['token'];
        if (token == null || token.isEmpty) {
          print('QR login deep link missing token');
          return null;
        }
        return DeepLinkData(
          type: DeepLinkType.qrLogin,
          params: {'token': token},
        );
      default:
        print('Unknown deep link path: $path');
        return null;
    }
  }
  
  /// Clean up
  void dispose() {
    _linkSubscription?.cancel();
  }
}

enum DeepLinkType {
  login,
  qrLogin,
}

enum InviteSource {
  sms,
  email,
  unknown,
}

class DeepLinkData {
  final DeepLinkType type;
  final InviteSource source;
  final Map<String, String> params;

  DeepLinkData({
    required this.type,
    this.source = InviteSource.unknown,
    this.params = const {},
  });
}


