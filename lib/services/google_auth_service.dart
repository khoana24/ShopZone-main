import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/app_user.dart';

class GoogleAuthService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);

  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final String _backendUrl =
      'https://api.shopzone.com'; // Replace with your URL

  /// Sign in with Google
  Future<Map<String, dynamic>> signInWithGoogle() async {
    try {
      // 1. Show Google Sign-In dialog
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        throw Exception('Google Sign-In was cancelled by the user.');
      }

      // 2. Get authentication details
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // 3. Get ID Token (for backend verification)
      final String idToken = googleAuth.idToken ?? '';

      if (idToken.isEmpty) {
        throw Exception('Failed to get ID Token from Google');
      }

      // 4. Send to backend for verification and JWT generation
      final response = await http.post(
        Uri.parse('$_backendUrl/api/auth/google-signin'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'idToken': idToken,
          'email': googleUser.email,
          'displayName': googleUser.displayName,
          'photoUrl': googleUser.photoUrl,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // 5. Store JWT tokens securely
        await _storeTokens(
          accessToken: data['accessToken'],
          refreshToken: data['refreshToken'],
        );

        // 6. Return user data
        return {
          'success': true,
          'user': AppUser(
            uid: data['user']['uid'],
            email: data['user']['email'],
            displayName: data['user']['displayName'],
            photoUrl: data['user']['photoUrl'],
          ),
          'accessToken': data['accessToken'],
          'refreshToken': data['refreshToken'],
        };
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['message'] ?? 'Failed to sign in with Google');
      }
    } catch (e) {
      print('Error signing in with Google: $e');
      rethrow;
    }
  }

  /// Sign out from Google
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _firebaseAuth.signOut();
      await _clearTokens();
    } catch (e) {
      print('Error signing out: $e');
      rethrow;
    }
  }

  /// Get current signed in user
  GoogleSignInAccount? get currentUser => _googleSignIn.currentUser;

  /// Check if user is signed in
  Future<bool> isSignedIn() async {
    final isSignedIn = await _googleSignIn.isSignedIn();
    return isSignedIn;
  }

  /// Get current user silently
  Future<GoogleSignInAccount?> signInSilently() async {
    try {
      final account = await _googleSignIn.signInSilently();
      return account;
    } catch (e) {
      print('Error signing in silently: $e');
      return null;
    }
  }

  /// Store tokens securely in secure storage
  Future<void> _storeTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    // Use flutter_secure_storage for production
    // For now using simple storage (upgrade to secure_storage in production)

    // TODO: Implement with flutter_secure_storage
    // final storage = FlutterSecureStorage();
    // await storage.write(key: 'access_token', value: accessToken);
    // await storage.write(key: 'refresh_token', value: refreshToken);
  }

  /// Clear stored tokens
  Future<void> _clearTokens() async {
    // TODO: Implement token clearing
    // final storage = FlutterSecureStorage();
    // await storage.delete(key: 'access_token');
    // await storage.delete(key: 'refresh_token');
  }

  /// Get stored access token
  Future<String?> getAccessToken() async {
    // TODO: Implement token retrieval
    // final storage = FlutterSecureStorage();
    // return await storage.read(key: 'access_token');
    return null;
  }

  /// Get stored refresh token
  Future<String?> getRefreshToken() async {
    // TODO: Implement token retrieval
    // final storage = FlutterSecureStorage();
    // return await storage.read(key: 'refresh_token');
    return null;
  }

  /// Refresh access token using refresh token
  Future<String?> refreshAccessToken() async {
    try {
      final refreshToken = await getRefreshToken();
      if (refreshToken == null) return null;

      final response = await http.post(
        Uri.parse('$_backendUrl/api/auth/refresh-token'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Store new access token
        await _storeTokens(
          accessToken: data['accessToken'],
          refreshToken: refreshToken,
        );
        return data['accessToken'];
      }
      return null;
    } catch (e) {
      print('Error refreshing token: $e');
      return null;
    }
  }

  /// Get user info from backend
  Future<Map<String, dynamic>?> getUserInfo(String accessToken) async {
    try {
      final response = await http.get(
        Uri.parse('$_backendUrl/api/auth/me'),
        headers: {'Authorization': 'Bearer $accessToken'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['user'];
      }
      return null;
    } catch (e) {
      print('Error fetching user info: $e');
      return null;
    }
  }

  /// Logout and invalidate tokens
  Future<void> logout(String accessToken, String refreshToken) async {
    try {
      await http.post(
        Uri.parse('$_backendUrl/api/auth/logout'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode({'refreshToken': refreshToken}),
      );

      // Clear local tokens
      await _clearTokens();
    } catch (e) {
      print('Error logging out: $e');
    }
  }
}
