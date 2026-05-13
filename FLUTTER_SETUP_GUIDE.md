# 🔐 Google Sign-In & Payment Implementation Guide - Flutter Frontend

## Overview

This guide covers the implementation of three core features:
1. **Google Sign-In** - OAuth 2.0 authentication with JWT tokens
2. **QR/Bank Transfer Payment** - Payment initiation and receipt upload  
3. **Payment Verification** - Real-time payment status tracking via webhooks

## Dependencies Added

The following dependencies have been added to `pubspec.yaml`:

```yaml
# Google Authentication
google_sign_in: ^6.1.6

# HTTP & API
http: ^1.1.0

# QR Code Generation & Display
qr_flutter: ^4.1.0

# Image Picking (for receipt upload)
image_picker: ^1.0.4

# Secure Token Storage
flutter_secure_storage: ^9.2.2

# UI Animations
lottie: ^2.6.0
```

## Installation

Run the following command to get dependencies:

```bash
flutter pub get
```

## File Structure

```
lib/
├── services/
│   ├── google_auth_service.dart       ✅ Created
│   ├── payment_service.dart           ✅ Created
│   └── payment_verification_service.dart ✅ Created
├── models/
│   └── payment.dart                   ✅ Already exists
├── providers/
│   └── auth_provider.dart             📝 Needs update
├── screens/
│   ├── auth/
│   │   └── login_screen.dart          📝 Needs update
│   └── payment/
│       ├── qr_payment_screen.dart     📝 To be created
│       └── payment_verification_screen.dart 📝 To be created
```

## Implementation Steps

### Step 1: Update pubspec.yaml ✅

Already completed. Run:
```bash
flutter pub get
flutter pub upgrade
```

### Step 2: Services Setup ✅

Three services have been created:

#### **google_auth_service.dart**
- Handles Google Sign-In flow
- Manages tokens (access & refresh)
- Communicates with backend for JWT generation
- Provides user info retrieval

#### **payment_service.dart**
- Generate QR codes for payments
- Upload payment receipts
- Confirm manual transfers
- Get bank information

#### **payment_verification_service.dart**
- Poll payment status in real-time
- Format status for UI display
- Cache status results
- Support for Firebase Realtime DB integration

### Step 3: Update AuthProvider

The current `AuthProvider` in `providers/auth_provider.dart` needs to be updated to:

```dart
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';
import '../services/google_auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final GoogleAuthService _googleAuthService = GoogleAuthService();
  
  AppUser? _currentUser;
  String? _accessToken;
  String? _refreshToken;
  bool _isLoading = false;
  String? _error;

  // Getters
  AppUser? get currentUser => _currentUser;
  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _currentUser != null && _accessToken != null;

  // Sign in with Google
  Future<bool> signInWithGoogle() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _googleAuthService.signInWithGoogle();
      
      if (result['success']) {
        _currentUser = result['user'];
        _accessToken = result['accessToken'];
        _refreshToken = result['refreshToken'];
        _isLoading = false;
        notifyListeners();
        return true;
      }
      
      throw Exception('Sign-in failed');
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      if (_accessToken != null && _refreshToken != null) {
        await _googleAuthService.logout(_accessToken!, _refreshToken!);
      }
      _currentUser = null;
      _accessToken = null;
      _refreshToken = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  // Refresh token
  Future<bool> refreshAccessToken() async {
    try {
      final newToken = await _googleAuthService.refreshAccessToken();
      if (newToken != null) {
        _accessToken = newToken;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
```

### Step 4: Create Payment UI Screens

Two screens need to be created:

#### **qr_payment_screen.dart**
Features:
- Display QR code for scanning
- Show bank account information
- Copy account number to clipboard
- Upload receipt/proof image
- Show payment countdown timer

#### **payment_verification_screen.dart**
Features:
- Real-time payment status updates (via stream)
- Display success/pending/failed screens
- Show payment confirmation details
- Auto-navigate on success/failure

### Step 5: Configure Backend URL

Update the backend URL in services (currently set to 'https://api.shopzone.com'):

For development, update to:
```dart
final String _backendUrl = 'http://localhost:5000'; // Local development
```

For production:
```dart
final String _backendUrl = 'https://api.shopzone.com'; // Production
```

### Step 6: Android Configuration (for Google Sign-In)

In `android/app/build.gradle`:

```gradle
android {
  compileSdkVersion 33
  
  defaultConfig {
    targetSdkVersion 33
  }
}

dependencies {
  // Google Play Services
  implementation 'com.google.android.gms:play-services-auth:20.5.0'
}
```

### Step 7: iOS Configuration (for Google Sign-In)

In `ios/Runner/Info.plist`:

```xml
<dict>
  <key>GIDClientID</key>
  <string>YOUR_GOOGLE_CLIENT_ID.apps.googleusercontent.com</string>
  <key>CFBundleURLTypes</key>
  <array>
    <dict>
      <key>CFBundleTypeRole</key>
      <string>Editor</string>
      <key>CFBundleURLSchemes</key>
      <array>
        <string>com.googleusercontent.apps.YOUR_GOOGLE_CLIENT_ID</string>
      </array>
    </dict>
  </array>
</dict>
```

## Testing

### 1. Test Google Sign-In

```dart
// In a test screen
onPressed: () async {
  final result = await _authProvider.signInWithGoogle();
  if (result) {
    print('User: ${_authProvider.currentUser?.displayName}');
    print('Token: ${_authProvider.accessToken}');
  }
}
```

### 2. Test QR Payment

```dart
// Create test order and navigate to QR payment
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => QRPaymentScreen(
      order: testOrder,
    ),
  ),
);
```

### 3. Test Payment Verification

```dart
// Monitor payment status
final verificationService = PaymentVerificationService(
  accessToken: authProvider.accessToken,
);

verificationService.listenToPaymentUpdates(orderId: 'ORDER123')
  .listen((status) {
    print('Payment status: ${status['data']['status']}');
  });
```

## Environment Setup

### Development

```bash
# Get dependencies
flutter pub get

# Run in debug mode
flutter run

# Specify backend URL in services:
final String _backendUrl = 'http://localhost:5000';
```

### Production

```bash
# Build APK (Android)
flutter build apk --release

# Build IPA (iOS)
flutter build ios --release

# Update backend URL:
final String _backendUrl = 'https://api.shopzone.com';
```

## Security Best Practices

1. **Token Storage**: Use `flutter_secure_storage` for storing JWT tokens
2. **HTTPS Only**: Always use HTTPS in production
3. **Token Expiry**: Implement automatic token refresh before expiry
4. **Input Validation**: Validate all user inputs
5. **Error Handling**: Never expose sensitive data in error messages
6. **API Keys**: Never commit API keys to version control

## Troubleshooting

### Google Sign-In Not Working

- Verify Google Client ID is correct
- Check Android/iOS configuration files
- Ensure app is whitelisted in Google Cloud Console
- Check app certificate fingerprint (Android)

### QR Code Not Displaying

- Verify `qr_flutter` package is installed
- Check image data format (Base64 vs URL)
- Ensure image loading completes before display

### Payment Status Not Updating

- Check internet connection
- Verify backend URL is accessible
- Check Firebase/polling configuration
- Check access token validity

## Next Steps

1. Create UI screens for Google Sign-In
2. Integrate into existing login flow
3. Create QR/Payment screens
4. Add payment verification screens
5. Implement proper error handling
6. Add loading states and animations
7. Test with real backend

## Useful Links

- [Google Sign-In for Flutter](https://pub.dev/packages/google_sign_in)
- [HTTP Package](https://pub.dev/packages/http)
- [QR Flutter](https://pub.dev/packages/qr_flutter)
- [Image Picker](https://pub.dev/packages/image_picker)
- [Flutter Secure Storage](https://pub.dev/packages/flutter_secure_storage)
