# Bondai Mobile - Trading App

Flutter mobile app for Bondai Trading (Buyer/Seller matching platform).

## Features

- 📱 QR Code scan to login (no traditional auth)
- 👤 View and edit profile
- 🤝 View matches with scores and reasons
- 📅 Respond to meeting invitations
- 🔍 AI-powered discovery (coming soon)

## Setup

### Prerequisites

1. Install Flutter: https://flutter.dev/docs/get-started/install
2. Verify installation: `flutter doctor`

### Run the app

```bash
cd mobile

# Get dependencies
flutter pub get

# Run on connected device/emulator
flutter run
```

### Build for production

```bash
# Android
flutter build apk --release

# iOS
flutter build ios --release
```

## Architecture

```
lib/
├── main.dart              # Entry point
├── app.dart               # App configuration & routing
├── config/
│   └── api_config.dart    # API endpoints
├── models/
│   ├── participant.dart   # Participant model
│   └── match.dart         # Match & Meeting models
├── providers/
│   ├── participant_provider.dart  # Auth & participant state
│   └── matches_provider.dart      # Matches state
├── services/
│   └── api_service.dart   # HTTP API calls
├── screens/
│   ├── scan_screen.dart           # QR scanner (login)
│   ├── dashboard_screen.dart      # Home dashboard
│   ├── matches_screen.dart        # List of matches
│   ├── match_detail_screen.dart   # Match details
│   └── settings_screen.dart       # Profile settings
├── widgets/
│   ├── profile_header.dart
│   ├── activity_card.dart
│   └── match_card.dart
└── theme/
    └── app_theme.dart     # Colors & styling
```

## QR Code Format

The app accepts QR codes in these formats:

1. **URI format**: `bondai://participant/{participantId}?pool={poolId}`
2. **Pipe format**: `{participantId}|{poolId}`
3. **UUID only**: Just the participant UUID (poolId fetched from API)

## API Configuration

Edit `lib/config/api_config.dart` to change the backend URL:

```dart
static const String baseUrl = 'http://your-backend-url.com/api';
```

## Dependencies

- `provider` - State management
- `http` - API calls
- `mobile_scanner` - QR code scanning
- `url_launcher` - Opening links
- `cached_network_image` - Image caching
- `shared_preferences` - Local storage


