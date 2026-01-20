# Bondai Mobile - Trading App

Flutter mobile app for Bondai Trading module (Buyer/Seller matching platform).

## Overview

The mobile app is for **participants only** (not organizers). It allows buyers and sellers to:
- Login via QR code scan or email/password
- View their AI-generated matches with compatibility scores
- Accept/decline scheduled meetings
- Manage their profile
- Ask AI questions about their matches

## Main Screens

| Screen | Purpose |
|--------|---------|
| **Login** | QR code scan or email/password authentication |
| **Dashboard** | Home screen with pending meetings and recent activity |
| **Matches** | List of AI-matched counterparties with scores and reasons |
| **Meetings** | Scheduled meetings calendar with accept/decline actions |
| **Profile** | View/edit participant profile |
| **AI Chat** | Ask questions about matches (opens as modal) |

## Architecture

### State Management
Uses **Provider** pattern with two main providers:
- `ParticipantProvider` - handles auth state, session, and current user
- `MatchesProvider` - handles matches list and meeting responses

### Authentication Flow
1. User scans QR code OR enters email/password
2. Backend returns session token + participant data
3. Token stored in `SharedPreferences` for session persistence
4. On app restart, session is restored automatically

### Deep Links
Custom URI scheme `bondai://` handles:
- `bondai://login?source=s|m` - open app from SMS/email invite
- `bondai://qr-login?token=xxx` - one-time token login from web QR

### Project Structure
```
lib/
├── main.dart                 # Entry point
├── app.dart                  # App config, routing, auth wrapper
├── config/api_config.dart    # API base URL and endpoint builders
├── models/                   # Data models (Participant, Match, Meeting)
├── providers/                # State management (Provider pattern)
├── services/
│   ├── api_service.dart      # All HTTP calls (singleton)
│   └── deep_link_service.dart # bondai:// URI handling
├── screens/                  # UI screens (login, dashboard, matches, etc.)
├── widgets/                  # Reusable UI components
└── theme/app_theme.dart      # Colors and styling
```

## API Endpoints

All endpoints are under `/api/trading/`:

| Method | Endpoint | Purpose |
|--------|----------|---------|
| POST | `/auth/login` | Email/password login |
| POST | `/participant-auth/redeem-qr-token` | Redeem QR one-time token |
| GET | `/participant-auth/me` | Validate session |
| POST | `/participant-auth/logout` | Logout |
| GET | `/trading/participant/{id}` | Get participant details |
| GET | `/trading/participant/{id}/matches` | Get matches with scores |
| GET | `/trading/participant/{id}/schedule` | Get schedule |
| POST | `/trading/meetings/{id}/respond` | Accept/decline meeting |
| PATCH | `/trading/pools/{poolId}/participants/{id}` | Update profile |
| POST | `/trading/meetings/{id}/recording` | Upload meeting recording |
| POST | `/trading/pools/{poolId}/queries/participant/{id}/query` | AI query |

## Setup

### Prerequisites
1. Install Flutter: https://flutter.dev/docs/get-started/install
2. Verify: `flutter doctor`

### Run
```bash
cd mobile
flutter pub get
flutter run
```

### Build
```bash
flutter build apk --release   # Android
flutter build ios --release   # iOS
```

### API Configuration
Edit `lib/config/api_config.dart` to change backend URL:
```dart
static const String baseUrl = 'http://your-backend-url.com/api';
```

## Dependencies

- `provider` - State management
- `http` - API calls
- `mobile_scanner` - QR code scanning
- `app_links` - Deep link handling
- `shared_preferences` - Session persistence
- `cached_network_image` - Image caching

## QR Code Formats

The app accepts these QR formats:
- URI: `bondai://participant/{participantId}?pool={poolId}`
- Pipe: `{participantId}|{poolId}`
- UUID only: Just the participant UUID
