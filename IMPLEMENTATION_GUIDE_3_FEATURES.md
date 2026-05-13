# 🚀 HƯỚNG DẪN TRIỂN KHAI 3 TÍNH NĂNG CỐT LỖI

**Dự án:** ShopZone - E-Commerce Application  
**Ngày:** May 2026  
**Tech Stack:** Flutter + Firebase/Firestore + Node.js  
**Version:** 1.0

---

## 📑 Mục lục

1. [Tính năng 1: Google Sign-In](#tính-năng-1-google-sign-in)
2. [Tính năng 2: Thanh toán QR/STK](#tính-năng-2-thanh-toán-qrstk)
3. [Tính năng 3: Kiểm tra & Xác nhận Thanh toán](#tính-năng-3-kiểm-tra--xác-nhận-thanh-toán)
4. [Database Schema Mở Rộng](#database-schema-mở-rộng)
5. [Hướng dẫn Cấu hình Dịch vụ Bên thứ 3](#hướng-dẫn-cấu-hình-dịch-vụ-bên-thứ-ba)

---

# 🔐 TÍNH NĂNG 1: GOOGLE SIGN-IN

## 1.1 Luồng Hoạt Động (Flow Diagram)

```
┌─────────────────────┐
│   User Opens App    │
│   Click "Sign-In    │
│   with Google"      │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────────────────────────┐
│   Frontend (Flutter)                    │
│   1. Trigger Google Sign-In             │
│   2. Get ID Token from Google           │
│   3. Get Access Token from Google       │
│   4. Send tokens to Backend API         │
└──────────┬──────────────────────────────┘
           │ HTTPS POST /api/auth/google-signin
           │ {idToken, accessToken}
           ▼
┌─────────────────────────────────────────┐
│   Backend (Node.js/Express)             │
│   1. Verify ID Token with Google API    │
│   2. Extract user info (email, name)    │
│   3. Check if user exists in DB         │
│   4. Create new user if not exists      │
│   5. Generate JWT Token (local)         │
│   6. Save refresh token in DB           │
└──────────┬──────────────────────────────┘
           │ Response: {
           │   jwt: "jwt_token_here",
           │   user: {...},
           │   refreshToken: "..."
           │ }
           ▼
┌─────────────────────────────────────────┐
│   Frontend (Flutter)                    │
│   1. Store JWT & Refresh Token locally  │
│   2. Update app state (AuthProvider)    │
│   3. Redirect to Home Screen            │
└─────────────────────────────────────────┘
```

## 1.2 Kiến Trúc Xác Thực An Toàn

### 🔒 Token Flow

```
Google OAuth 2.0
     │
     ├─► ID Token (chứa thông tin user)
     │      - Xác thực danh tính người dùng
     │      - Không thay đổi
     │
     └─► Access Token
            - Dùng để gọi Google APIs
            - Có thời hạn hết hạn (vài giờ)
            
Backend JWT System
     │
     ├─► JWT Access Token (15 mins)
     │      - Dùng cho các API requests thông thường
     │      - Thời hạn ngắn
     │
     └─► JWT Refresh Token (7 days)
            - Lưu trữ an toàn (HttpOnly cookie)
            - Dùng để lấy access token mới
```

### 📋 Token Verification Flow

1. **Frontend nhận ID Token từ Google**
   - Token được ký bằng private key của Google
   - Chứa: user_id, email, name, picture, aud, iss, exp

2. **Backend xác thực ID Token**
   ```
   GET https://www.googleapis.com/oauth2/v1/tokeninfo?id_token={ID_TOKEN}
   OR
   GET https://oauth2.googleapis.com/tokeninfo?id_token={ID_TOKEN}
   ```
   - Kiểm tra signature hợp lệ
   - Kiểm tra client_id khớp
   - Kiểm tra token chưa hết hạn

3. **Backend tạo JWT của riêng ứng dụng**
   - Không lấy Google Access Token làm auth
   - Google ID Token chỉ dùng để xác thực lần đầu
   - Tạo JWT của hệ thống với payload: { userId, email, role, iat, exp }

---

## 1.3 Code Implementation

### 📱 Frontend (Flutter)

**File:** `lib/services/google_auth_service.dart`

```dart
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/app_user.dart';

class GoogleAuthService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
      'profile',
    ],
  );
  
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final String _backendUrl = 'https://api.shopzone.com'; // Replace with your URL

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
        headers: {
          'Content-Type': 'application/json',
        },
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

  /// Store tokens securely in shared preferences or secure storage
  Future<void> _storeTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    // Use flutter_secure_storage for production
    // For now using simple storage (upgrade to secure_storage in production)
    
    // Implementation depends on your chosen storage solution
    // Example with shared_preferences (NOT SECURE - use secure_storage):
    // await SharedPreferences.getInstance().then((prefs) {
    //   prefs.setString('access_token', accessToken);
    //   prefs.setString('refresh_token', refreshToken);
    // });

    // RECOMMENDED: Use flutter_secure_storage
    // final storage = FlutterSecureStorage();
    // await storage.write(key: 'access_token', value: accessToken);
    // await storage.write(key: 'refresh_token', value: refreshToken);
  }

  /// Clear stored tokens
  Future<void> _clearTokens() async {
    // Implementation depends on your chosen storage solution
    // await SharedPreferences.getInstance().then((prefs) {
    //   prefs.remove('access_token');
    //   prefs.remove('refresh_token');
    // });
  }

  /// Get stored access token
  Future<String?> getAccessToken() async {
    // Implementation depends on your chosen storage solution
    // return await SharedPreferences.getInstance().then((prefs) {
    //   return prefs.getString('access_token');
    // });
    return null;
  }

  /// Refresh access token using refresh token
  Future<String?> refreshAccessToken() async {
    try {
      // final refreshToken = await _getRefreshToken();
      // if (refreshToken == null) return null;

      // final response = await http.post(
      //   Uri.parse('$_backendUrl/api/auth/refresh-token'),
      //   headers: {'Content-Type': 'application/json'},
      //   body: jsonEncode({'refreshToken': refreshToken}),
      // );

      // if (response.statusCode == 200) {
      //   final data = jsonDecode(response.body);
      //   await _storeTokens(
      //     accessToken: data['accessToken'],
      //     refreshToken: data['refreshToken'],
      //   );
      //   return data['accessToken'];
      // }
      return null;
    } catch (e) {
      print('Error refreshing token: $e');
      return null;
    }
  }
}
```

**File:** `lib/providers/auth_provider.dart` (Updated)

```dart
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';
import '../services/google_auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final GoogleAuthService _googleAuthService = GoogleAuthService();
  
  AppUser? _currentUser;
  String? _accessToken;
  bool _isLoading = false;
  String? _error;

  // Getters
  AppUser? get currentUser => _currentUser;
  String? get accessToken => _accessToken;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _currentUser != null;

  /// Sign in with Google
  Future<bool> signInWithGoogle() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _googleAuthService.signInWithGoogle();
      
      if (result['success']) {
        _currentUser = result['user'];
        _accessToken = result['accessToken'];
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

  /// Sign out
  Future<void> signOut() async {
    try {
      await _googleAuthService.signOut();
      _currentUser = null;
      _accessToken = null;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  /// Clear error message
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
```

### 🖥️ Backend (Node.js/Express)

**File:** `backend/routes/auth.routes.js`

```javascript
const express = require('express');
const router = express.Router();
const axios = require('axios');
const jwt = require('jsonwebtoken');
const User = require('../models/User');
const { verifyToken } = require('../middleware/auth');

const GOOGLE_OAUTH_URL = 'https://oauth2.googleapis.com/tokeninfo';
const JWT_SECRET = process.env.JWT_SECRET || 'your-secret-key';
const JWT_REFRESH_SECRET = process.env.JWT_REFRESH_SECRET || 'your-refresh-secret';
const JWT_EXPIRY = '15m'; // 15 minutes
const REFRESH_TOKEN_EXPIRY = '7d'; // 7 days

/// POST /api/auth/google-signin
/// Verify Google ID Token and create/update user with JWT
router.post('/google-signin', async (req, res) => {
  try {
    const { idToken, email, displayName, photoUrl } = req.body;

    if (!idToken) {
      return res.status(400).json({ 
        success: false, 
        message: 'ID Token is required' 
      });
    }

    // Step 1: Verify ID Token with Google
    const googleResponse = await axios.get(
      `${GOOGLE_OAUTH_URL}?id_token=${idToken}`
    );

    const { aud, email: googleEmail, sub: googleId } = googleResponse.data;

    // Verify that the token was issued for your client
    if (aud !== process.env.GOOGLE_CLIENT_ID) {
      return res.status(401).json({ 
        success: false, 
        message: 'Invalid audience in ID Token' 
      });
    }

    // Step 2: Find or create user in database
    let user = await User.findOne({ email: googleEmail });

    if (!user) {
      // Create new user
      user = new User({
        googleId: googleId,
        email: googleEmail,
        displayName: displayName || '',
        photoUrl: photoUrl || '',
        role: 'customer',
        authProvider: 'google',
        isActive: true,
        createdAt: new Date(),
      });
      await user.save();
    } else if (!user.googleId) {
      // Update existing user with Google ID
      user.googleId = googleId;
      user.authProvider = 'google';
      await user.save();
    }

    // Step 3: Generate JWT tokens
    const accessToken = jwt.sign(
      {
        userId: user._id,
        email: user.email,
        role: user.role,
      },
      JWT_SECRET,
      { expiresIn: JWT_EXPIRY }
    );

    const refreshToken = jwt.sign(
      {
        userId: user._id,
        tokenVersion: user.tokenVersion || 0,
      },
      JWT_REFRESH_SECRET,
      { expiresIn: REFRESH_TOKEN_EXPIRY }
    );

    // Step 4: Save refresh token to database
    user.refreshTokens = user.refreshTokens || [];
    user.refreshTokens.push({
      token: refreshToken,
      createdAt: new Date(),
      expiresAt: new Date(Date.now() + 7 * 24 * 60 * 60 * 1000), // 7 days
    });
    await user.save();

    // Step 5: Return tokens and user info
    res.status(200).json({
      success: true,
      message: 'Signed in successfully',
      accessToken: accessToken,
      refreshToken: refreshToken,
      user: {
        uid: user._id,
        email: user.email,
        displayName: user.displayName,
        photoUrl: user.photoUrl,
        role: user.role,
      },
    });

  } catch (error) {
    console.error('Google Sign-In Error:', error);

    if (error.response?.status === 400) {
      return res.status(401).json({ 
        success: false, 
        message: 'Invalid or expired ID Token' 
      });
    }

    res.status(500).json({ 
      success: false, 
      message: error.message || 'Server error during sign-in' 
    });
  }
});

/// POST /api/auth/refresh-token
/// Refresh access token using refresh token
router.post('/refresh-token', async (req, res) => {
  try {
    const { refreshToken } = req.body;

    if (!refreshToken) {
      return res.status(400).json({ 
        success: false, 
        message: 'Refresh token is required' 
      });
    }

    // Verify refresh token
    const decoded = jwt.verify(refreshToken, JWT_REFRESH_SECRET);

    // Find user and check if refresh token exists
    const user = await User.findById(decoded.userId);
    
    if (!user) {
      return res.status(401).json({ 
        success: false, 
        message: 'User not found' 
      });
    }

    // Check if refresh token exists and is valid
    const tokenExists = user.refreshTokens.some(
      t => t.token === refreshToken && t.expiresAt > new Date()
    );

    if (!tokenExists) {
      return res.status(401).json({ 
        success: false, 
        message: 'Invalid or expired refresh token' 
      });
    }

    // Generate new access token
    const newAccessToken = jwt.sign(
      {
        userId: user._id,
        email: user.email,
        role: user.role,
      },
      JWT_SECRET,
      { expiresIn: JWT_EXPIRY }
    );

    res.status(200).json({
      success: true,
      accessToken: newAccessToken,
    });

  } catch (error) {
    console.error('Refresh Token Error:', error);
    res.status(401).json({ 
      success: false, 
      message: 'Invalid refresh token' 
    });
  }
});

/// POST /api/auth/logout
/// Logout user and invalidate refresh token
router.post('/logout', verifyToken, async (req, res) => {
  try {
    const { refreshToken } = req.body;
    const userId = req.userId;

    if (refreshToken) {
      // Remove refresh token from database
      await User.updateOne(
        { _id: userId },
        { 
          $pull: { 
            refreshTokens: { token: refreshToken }
          }
        }
      );
    }

    res.status(200).json({
      success: true,
      message: 'Logged out successfully',
    });

  } catch (error) {
    console.error('Logout Error:', error);
    res.status(500).json({ 
      success: false, 
      message: 'Logout failed' 
    });
  }
});

module.exports = router;
```

**File:** `backend/models/User.js`

```javascript
const mongoose = require('mongoose');

const userSchema = new mongoose.Schema({
  googleId: { type: String, sparse: true },
  email: { type: String, required: true, unique: true, lowercase: true },
  displayName: { type: String },
  photoUrl: { type: String },
  role: { type: String, enum: ['customer', 'admin'], default: 'customer' },
  authProvider: { type: String, enum: ['google', 'email'], default: 'email' },
  isActive: { type: Boolean, default: true },
  
  // Refresh tokens for JWT invalidation
  refreshTokens: [{
    token: String,
    createdAt: { type: Date, default: Date.now },
    expiresAt: Date,
  }],
  
  tokenVersion: { type: Number, default: 0 }, // For token invalidation strategy
  
  createdAt: { type: Date, default: Date.now },
  updatedAt: { type: Date, default: Date.now },
});

// Index for email queries
userSchema.index({ email: 1 });

// Clean up expired tokens before saving
userSchema.pre('save', function(next) {
  this.refreshTokens = this.refreshTokens.filter(
    t => t.expiresAt > new Date()
  );
  this.updatedAt = new Date();
  next();
});

module.exports = mongoose.model('User', userSchema);
```

---

# 💳 TÍNH NĂNG 2: THANH TOÁN QR/STK

## 2.1 Luồng Hoạt Động (Flow Diagram)

```
User Completes Order
       │
       ▼
┌─────────────────────────────────────────┐
│   Frontend (Flutter)                    │
│   Show Payment Method Selection:        │
│   - QR Code Payment                     │
│   - Manual Bank Transfer                │
│   - Stripe/PayPal (optional)            │
└──────────┬──────────────────────────────┘
           │
           ├─ [QR Code Payment Selected]
           │       │
           │       ▼
           │  ┌────────────────────────┐
           │  │ Request QR Code from   │
           │  │ /api/payment/qr-code   │
           │  │ POST {orderId, amount} │
           │  └────────┬───────────────┘
           │           │ API Response:
           │           │ {qrCode, bankInfo}
           │           │
           │           ▼
           │  ┌────────────────────────┐
           │  │ Display QR + Bank Info │
           │  │ User scans & transfers │
           │  │ OR copy bank info      │
           │  └────────────────────────┘
           │
           └─ [Manual Transfer Selected]
                   │
                   ▼
           ┌────────────────────────┐
           │ Display Bank Details:  │
           │ - Account Number       │
           │ - Bank Name            │
           │ - Amount               │
           │ - Transfer Content     │
           │ - Option to upload     │
           │   receipt/screenshot   │
           └────────┬───────────────┘
                    │ User uploads receipt
                    │
                    ▼
           ┌────────────────────────┐
           │ POST /api/payment/     │
           │ upload-receipt         │
           │ {orderId, receiptImage}│
           └────────┬───────────────┘
                    │ Response: pending
                    │ (waiting for admin)
                    │
                    ▼
           ┌────────────────────────┐
           │ Show: "Waiting for     │
           │ confirmation from Admin│
           └────────────────────────┘

Backend Processing (VietQR / PayOS API):
           │
           ├─► Option 1: Webhook from PayOS/VietQR
           │   - Transaction confirmed
           │   - Auto-update order status
           │
           └─► Option 2: Manual Admin Review
               - Admin checks receipt
               - Approves/Rejects
               - Updates order status
```

## 2.2 Banking QR Code Generation

```
┌─────────────────────────────────────┐
│   QR Code Structure                 │
│   (VietQR Standard)                 │
└─────────────────────────────────────┘

vietqr://transfer?
  bank=VIETCOMBANK
  &account=1234567890
  &amount=5000000
  &description=Order_ORD20260512001

┌─────────────────────────────────────┐
│   QR Code Data                      │
│   (Decoded)                         │
└─────────────────────────────────────┘

{
  "bankCode": "970436",           // Vietcombank
  "bankName": "Vietcombank",
  "accountNumber": "1234567890",
  "amount": 5000000,              // VNĐ
  "description": "Order_ORD20260512001",
  "qrDataUrl": "...",             // Base64 or URL
}
```

## 2.3 Code Implementation

### 📱 Frontend (Flutter)

**File:** `lib/models/payment.dart`

```dart
class PaymentMethod {
  final String id;
  final String name;
  final String description;
  final String icon;

  PaymentMethod({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
  });
}

class BankInfo {
  final String bankCode;
  final String bankName;
  final String accountNumber;
  final String accountName;

  BankInfo({
    required this.bankCode,
    required this.bankName,
    required this.accountNumber,
    required this.accountName,
  });
}

class QRPaymentData {
  final String qrCode;          // Base64 or image URL
  final BankInfo bankInfo;
  final double amount;
  final String description;
  final DateTime expiresAt;

  QRPaymentData({
    required this.qrCode,
    required this.bankInfo,
    required this.amount,
    required this.description,
    required this.expiresAt,
  });

  factory QRPaymentData.fromJson(Map<String, dynamic> json) {
    return QRPaymentData(
      qrCode: json['qrCode'] ?? '',
      bankInfo: BankInfo(
        bankCode: json['bankInfo']['bankCode'] ?? '',
        bankName: json['bankInfo']['bankName'] ?? '',
        accountNumber: json['bankInfo']['accountNumber'] ?? '',
        accountName: json['bankInfo']['accountName'] ?? '',
      ),
      amount: (json['amount'] ?? 0).toDouble(),
      description: json['description'] ?? '',
      expiresAt: DateTime.parse(json['expiresAt']),
    );
  }
}
```

**File:** `lib/services/payment_service.dart`

```dart
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/payment.dart';

class PaymentService {
  final String _backendUrl = 'https://api.shopzone.com';
  final String? _accessToken; // Passed from AuthProvider

  PaymentService({String? accessToken}) : _accessToken = accessToken;

  /// Generate QR Code for bank transfer
  Future<QRPaymentData> generateQRCode({
    required String orderId,
    required double amount,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_backendUrl/api/payment/generate-qr'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({
          'orderId': orderId,
          'amount': amount,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return QRPaymentData.fromJson(data['data']);
      } else {
        throw Exception('Failed to generate QR code');
      }
    } catch (e) {
      print('Error generating QR code: $e');
      rethrow;
    }
  }

  /// Upload payment receipt/proof
  Future<Map<String, dynamic>> uploadPaymentReceipt({
    required String orderId,
    required String imagePath,
    required String transferMethod, // 'qr' or 'manual'
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_backendUrl/api/payment/upload-receipt'),
      );

      request.headers['Authorization'] = 'Bearer $_accessToken';
      request.fields['orderId'] = orderId;
      request.fields['transferMethod'] = transferMethod;
      
      // Add image file
      request.files.add(
        await http.MultipartFile.fromPath('receipt', imagePath),
      );

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        return jsonDecode(responseBody);
      } else {
        throw Exception('Failed to upload receipt');
      }
    } catch (e) {
      print('Error uploading receipt: $e');
      rethrow;
    }
  }

  /// Confirm manual bank transfer (user-initiated)
  Future<Map<String, dynamic>> confirmManualTransfer({
    required String orderId,
    required String bankName,
    required String transferDate,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_backendUrl/api/payment/confirm-manual-transfer'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_accessToken',
        },
        body: jsonEncode({
          'orderId': orderId,
          'bankName': bankName,
          'transferDate': transferDate,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to confirm transfer');
      }
    } catch (e) {
      print('Error confirming transfer: $e');
      rethrow;
    }
  }

  /// Get bank information from backend
  Future<BankInfo> getBankInfo() async {
    try {
      final response = await http.get(
        Uri.parse('$_backendUrl/api/payment/bank-info'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return BankInfo(
          bankCode: data['bankCode'],
          bankName: data['bankName'],
          accountNumber: data['accountNumber'],
          accountName: data['accountName'],
        );
      } else {
        throw Exception('Failed to fetch bank info');
      }
    } catch (e) {
      print('Error fetching bank info: $e');
      rethrow;
    }
  }
}
```

**File:** `lib/screens/payment/qr_payment_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/payment.dart';
import '../../models/order.dart';
import '../../services/payment_service.dart';
import '../../providers/auth_provider.dart';

class QRPaymentScreen extends StatefulWidget {
  final Order order;

  const QRPaymentScreen({required this.order});

  @override
  State<QRPaymentScreen> createState() => _QRPaymentScreenState();
}

class _QRPaymentScreenState extends State<QRPaymentScreen> {
  late PaymentService _paymentService;
  QRPaymentData? _qrPaymentData;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializePayment();
  }

  void _initializePayment() async {
    final authProvider = context.read<AuthProvider>();
    _paymentService = PaymentService(accessToken: authProvider.accessToken);

    try {
      final qrData = await _paymentService.generateQRCode(
        orderId: widget.order.id,
        amount: widget.order.totalAmount,
      );

      setState(() {
        _qrPaymentData = qrData;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _uploadReceipt() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
    );

    if (pickedFile != null) {
      try {
        setState(() => _isLoading = true);

        await _paymentService.uploadPaymentReceipt(
          orderId: widget.order.id,
          imagePath: pickedFile.path,
          transferMethod: 'qr',
        );

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Receipt uploaded successfully')),
        );

        // Navigate back or to order confirmation
        Navigator.pop(context);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload receipt: $e')),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  void _copyToClipboard(String text) {
    // Copy account number to clipboard
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied: $text')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text('Thanh toán QR')),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text('Thanh toán QR')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error, size: 48, color: Colors.red),
              SizedBox(height: 16),
              Text('Error: $_error'),
              SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() => _isLoading = true);
                  _initializePayment();
                },
                child: Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('Thanh toán QR')),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Amount
              Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Số tiền thanh toán',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      SizedBox(height: 8),
                      Text(
                        '${_qrPaymentData!.amount.toStringAsFixed(0)} VNĐ',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 24),

              // QR Code
              Text(
                'Quét mã QR để chuyển khoản',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SizedBox(height: 12),
              Center(
                child: Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: QrImage(
                    data: _qrPaymentData!.qrCode,
                    version: QrVersions.auto,
                    size: 250,
                  ),
                ),
              ),
              SizedBox(height: 12),
              Center(
                child: ElevatedButton.icon(
                  onPressed: _uploadReceipt,
                  icon: Icon(Icons.image),
                  label: Text('Upload hình chứng minh'),
                ),
              ),
              SizedBox(height: 24),

              // Bank Information
              Text(
                'Thông tin tài khoản',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBankInfoRow(
                        'Ngân hàng',
                        _qrPaymentData!.bankInfo.bankName,
                      ),
                      Divider(),
                      _buildBankInfoRow(
                        'Số tài khoản',
                        _qrPaymentData!.bankInfo.accountNumber,
                        copyable: true,
                      ),
                      Divider(),
                      _buildBankInfoRow(
                        'Chủ tài khoản',
                        _qrPaymentData!.bankInfo.accountName,
                      ),
                      Divider(),
                      _buildBankInfoRow(
                        'Nội dung chuyển',
                        _qrPaymentData!.description,
                        copyable: true,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 24),

              // Important Notes
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  border: Border.all(color: Colors.amber.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '⚠️ Lưu ý quan trọng',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '• Vui lòng nhập đúng nội dung chuyển khoản\n'
                      '• Hóa đơn sẽ được cập nhật trong vòng 10 phút\n'
                      '• Nếu không nhận được tiền, vui lòng upload hình chứng minh',
                      style: TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBankInfoRow(String label, String value, {bool copyable = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade600)),
        Expanded(
          child: GestureDetector(
            onTap: copyable ? () => _copyToClipboard(value) : null,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: copyable ? Colors.blue : Colors.black,
              ),
            ),
          ),
        ),
        if (copyable)
          Padding(
            padding: EdgeInsets.only(left: 8),
            child: Icon(Icons.copy, size: 18, color: Colors.blue),
          ),
      ],
    );
  }
}
```

### 🖥️ Backend (Node.js/Express)

**File:** `backend/routes/payment.routes.js`

```javascript
const express = require('express');
const router = express.Router();
const axios = require('axios');
const qrcode = require('qrcode');
const { verifyToken } = require('../middleware/auth');
const Order = require('../models/Order');
const Payment = require('../models/Payment');

// VietQR or PayOS API configuration
const PAYOS_CLIENT_ID = process.env.PAYOS_CLIENT_ID;
const PAYOS_API_KEY = process.env.PAYOS_API_KEY;
const PAYOS_CHECKSUM_KEY = process.env.PAYOS_CHECKSUM_KEY;

// Bank information (hardcoded or from environment)
const BANK_INFO = {
  bankCode: '970436', // Vietcombank code
  bankName: 'Vietcombank',
  accountNumber: process.env.BANK_ACCOUNT_NUMBER || '1234567890',
  accountName: 'SHOPZONE COMPANY',
};

/// Generate QR Code for bank transfer
/// POST /api/payment/generate-qr
router.post('/generate-qr', verifyToken, async (req, res) => {
  try {
    const { orderId, amount } = req.body;
    const userId = req.userId;

    // Validate order exists and belongs to user
    const order = await Order.findById(orderId);
    if (!order || order.userId.toString() !== userId) {
      return res.status(404).json({
        success: false,
        message: 'Order not found',
      });
    }

    if (order.status !== 'pending') {
      return res.status(400).json({
        success: false,
        message: 'Order already processed',
      });
    }

    // Generate QR Code data using VietQR format
    // Format: https://vietqr.io/
    const description = `Order_${order._id}`.substring(0, 40);
    
    // Method 1: Using VietQR API
    const vietqrUrl = `https://api.vietqr.io/build/${BANK_INFO.bankCode}/` +
      `${BANK_INFO.accountNumber}/${Math.round(amount)}/` +
      `${encodeURIComponent(description)}/`;

    // Download QR from VietQR API
    let qrDataUrl;
    try {
      const vietqrResponse = await axios.get(vietqrUrl, {
        responseType: 'arraybuffer',
      });
      qrDataUrl = Buffer.from(vietqrResponse.data, 'binary').toString('base64');
      qrDataUrl = `data:image/png;base64,${qrDataUrl}`;
    } catch (e) {
      // Fallback: Generate QR code locally
      qrDataUrl = await qrcode.toDataURL(vietqrUrl);
    }

    // Create payment record
    const payment = new Payment({
      orderId: order._id,
      userId: userId,
      amount: amount,
      method: 'bank_transfer',
      bankInfo: BANK_INFO,
      qrCode: qrDataUrl,
      description: description,
      status: 'pending',
      expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1000), // 24 hours
    });

    await payment.save();

    // Update order payment method
    order.paymentMethod = 'Bank Transfer - QR';
    order.paymentStatus = 'pending';
    order.paymentId = payment._id;
    await order.save();

    res.status(200).json({
      success: true,
      message: 'QR Code generated successfully',
      data: {
        qrCode: qrDataUrl,
        bankInfo: BANK_INFO,
        amount: amount,
        description: description,
        expiresAt: payment.expiresAt.toISOString(),
      },
    });

  } catch (error) {
    console.error('Generate QR Error:', error);
    res.status(500).json({
      success: false,
      message: error.message || 'Failed to generate QR code',
    });
  }
});

/// Get bank information
/// GET /api/payment/bank-info
router.get('/bank-info', verifyToken, async (req, res) => {
  try {
    res.status(200).json({
      success: true,
      ...BANK_INFO,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Failed to fetch bank info',
    });
  }
});

/// Upload payment receipt
/// POST /api/payment/upload-receipt
router.post('/upload-receipt', verifyToken, async (req, res) => {
  try {
    const { orderId, transferMethod } = req.body;
    const receipt = req.file;
    const userId = req.userId;

    if (!receipt) {
      return res.status(400).json({
        success: false,
        message: 'Receipt image is required',
      });
    }

    // Validate order
    const order = await Order.findById(orderId);
    if (!order || order.userId.toString() !== userId) {
      return res.status(404).json({
        success: false,
        message: 'Order not found',
      });
    }

    // Upload file to storage (AWS S3, GCP, Azure, etc.)
    const receiptUrl = await uploadToStorage(receipt);

    // Create payment record
    const payment = new Payment({
      orderId: order._id,
      userId: userId,
      amount: order.totalAmount,
      method: `bank_transfer_${transferMethod}`,
      receiptUrl: receiptUrl,
      status: 'pending_verification',
      uploadedAt: new Date(),
    });

    await payment.save();

    // Update order
    order.paymentStatus = 'pending_verification';
    order.paymentId = payment._id;
    await order.save();

    // Send notification to admin for manual verification
    await sendAdminNotification({
      type: 'payment_receipt_uploaded',
      orderId: order._id,
      amount: order.totalAmount,
      receiptUrl: receiptUrl,
    });

    res.status(200).json({
      success: true,
      message: 'Receipt uploaded successfully. Waiting for admin verification.',
      paymentId: payment._id,
    });

  } catch (error) {
    console.error('Upload Receipt Error:', error);
    res.status(500).json({
      success: false,
      message: 'Failed to upload receipt',
    });
  }
});

/// Confirm manual bank transfer
/// POST /api/payment/confirm-manual-transfer
router.post('/confirm-manual-transfer', verifyToken, async (req, res) => {
  try {
    const { orderId, bankName, transferDate } = req.body;
    const userId = req.userId;

    // Validate order
    const order = await Order.findById(orderId);
    if (!order || order.userId.toString() !== userId) {
      return res.status(404).json({
        success: false,
        message: 'Order not found',
      });
    }

    // Create payment record
    const payment = new Payment({
      orderId: order._id,
      userId: userId,
      amount: order.totalAmount,
      method: 'manual_transfer',
      bankName: bankName,
      transferDate: new Date(transferDate),
      status: 'pending_verification',
      confirmedAt: new Date(),
    });

    await payment.save();

    // Update order
    order.paymentStatus = 'pending_verification';
    order.paymentId = payment._id;
    await order.save();

    // Send notification to admin
    await sendAdminNotification({
      type: 'manual_transfer_confirmed',
      orderId: order._id,
      amount: order.totalAmount,
      bankName: bankName,
      transferDate: transferDate,
    });

    res.status(200).json({
      success: true,
      message: 'Transfer confirmed. Waiting for admin verification.',
      paymentId: payment._id,
    });

  } catch (error) {
    console.error('Confirm Transfer Error:', error);
    res.status(500).json({
      success: false,
      message: 'Failed to confirm transfer',
    });
  }
});

// Helper function: Upload to cloud storage
async function uploadToStorage(file) {
  // Implement with your cloud storage provider
  // AWS S3, Google Cloud Storage, Azure Blob, etc.
  // Return URL of uploaded file
  return 'https://storage.example.com/receipts/' + file.filename;
}

// Helper function: Send notification to admin
async function sendAdminNotification(notification) {
  // Send to admin via email, Firebase, or push notification
  console.log('Admin notification:', notification);
}

module.exports = router;
```

**File:** `backend/models/Payment.js`

```javascript
const mongoose = require('mongoose');

const paymentSchema = new mongoose.Schema({
  orderId: { 
    type: mongoose.Schema.Types.ObjectId, 
    ref: 'Order',
    required: true 
  },
  userId: { 
    type: mongoose.Schema.Types.ObjectId, 
    ref: 'User',
    required: true 
  },
  amount: { 
    type: Number, 
    required: true 
  },
  method: { 
    type: String, 
    enum: ['bank_transfer', 'bank_transfer_qr', 'bank_transfer_manual', 'stripe', 'paypal'], 
    required: true 
  },
  
  // Bank transfer fields
  bankInfo: {
    bankCode: String,
    bankName: String,
    accountNumber: String,
    accountName: String,
  },
  qrCode: String,           // Base64 or URL
  receiptUrl: String,       // URL of uploaded receipt
  
  description: String,      // Transfer content/reference
  bankName: String,         // For manual transfer
  transferDate: Date,       // When user transferred
  
  status: { 
    type: String, 
    enum: ['pending', 'pending_verification', 'verified', 'failed', 'cancelled'], 
    default: 'pending' 
  },
  
  // Webhook data (from PayOS, Casso, etc.)
  webhookData: mongoose.Schema.Types.Mixed,
  transactionId: String,    // From payment gateway
  
  // Timestamps
  uploadedAt: Date,
  confirmedAt: Date,
  verifiedAt: Date,
  verifiedBy: String,       // Admin ID who verified
  notes: String,            // Admin notes
  
  createdAt: { type: Date, default: Date.now },
  updatedAt: { type: Date, default: Date.now },
  expiresAt: Date,          // QR code expiry time
});

// Index for queries
paymentSchema.index({ orderId: 1 });
paymentSchema.index({ userId: 1 });
paymentSchema.index({ status: 1 });

module.exports = mongoose.model('Payment', paymentSchema);
```

---

# ✅ TÍNH NĂNG 3: KIỂM TRA & XÁC NHẬN THANH TOÁN

## 3.1 Luồng Hoạt Động (Flow Diagram)

```
Payment Made by User
       │
       ├─► Scenario 1: Webhook from PayOS/Casso/SePay
       │   (Automatic Detection)
       │   │
       │   ▼
       │   ┌──────────────────────────────────┐
       │   │ PayOS/Casso API Detects          │
       │   │ Transaction from Bank            │
       │   │ (Webhook endpoint called)         │
       │   └────────┬───────────────────────┘
       │            │ HTTPS POST Webhook
       │            │ /api/webhook/payment-confirmed
       │            │ {transactionId, amount, ref, ...}
       │            ▼
       │   ┌──────────────────────────────────┐
       │   │ Backend Verifies Webhook         │
       │   │ - Signature validation            │
       │   │ - Amount match                    │
       │   │ - Reference (Order ID) match      │
       │   └────────┬───────────────────────┘
       │            │
       │            ▼
       │   ┌──────────────────────────────────┐
       │   │ Update Order Status              │
       │   │ status = 'confirmed'             │
       │   │ paymentStatus = 'completed'      │
       │   │ confirmedAt = now                │
       │   └────────┬───────────────────────┘
       │            │
       │            ▼
       │   ┌──────────────────────────────────┐
       │   │ Send Notification to User        │
       │   │ - Push notification              │
       │   │ - Email                          │
       │   │ - Update UI in real-time         │
       │   └────────┬───────────────────────┘
       │            │
       └──────┬─────┘
              │
       ┌──────────────────────────────────────┐
       │ Scenario 2: Manual Admin Verification│
       │ (Fallback / Receipt Upload)          │
       │ │
       │ ▼
       │ ┌──────────────────────────────────┐
       │ │ Admin Reviews Receipt/Screenshot │
       │ │ in Admin Panel                    │
       │ └────────┬───────────────────────┘
       │          │
       │          ▼
       │ ┌──────────────────────────────────┐
       │ │ Admin Actions:                   │
       │ │ - Approve → status = 'confirmed' │
       │ │ - Reject → status = 'rejected'   │
       │ └────────┬───────────────────────┘
       │          │ API: POST /api/admin/
       │          │      verify-payment
       │          ▼
       │ ┌──────────────────────────────────┐
       │ │ Update Order + Payment           │
       │ │ Send Notification to User        │
       │ └────────┬───────────────────────┘
       │          │
       └──────────┘
              │
              ▼
       ┌──────────────────────────────────┐
       │ Order Fulfilled                  │
       │ - Prepare shipment               │
       │ - Send tracking number           │
       │ - Update order status            │
       └──────────────────────────────────┘
```

## 3.2 Webhook Integration (PayOS Example)

```
PayOS Webhook Flow:

1. Transaction happens at bank
   │
   ├─► PayOS detects transaction
   │
   ├─► PayOS creates webhook signature:
   │   HMAC-SHA256(
   │     payload + timestamp,
   │     api_key
   │   )
   │
   └─► Send HTTPS POST to backend webhook endpoint
       with:
       - Transaction data (amount, ref, date, etc.)
       - Timestamp
       - Signature (for verification)
```

## 3.3 Code Implementation

### 📱 Frontend (Flutter)

**File:** `lib/services/payment_verification_service.dart`

```dart
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

class PaymentVerificationService {
  final String _backendUrl = 'https://api.shopzone.com';
  final String? _accessToken;

  PaymentVerificationService({String? accessToken}) 
    : _accessToken = accessToken;

  /// Polling: Check payment status periodically (fallback method)
  Future<Map<String, dynamic>> checkPaymentStatus({
    required String orderId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$_backendUrl/api/payment/status/$orderId'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to check payment status');
      }
    } catch (e) {
      print('Error checking payment status: $e');
      rethrow;
    }
  }

  /// WebSocket: Real-time payment status updates
  /// Returns stream of payment status updates
  Stream<Map<String, dynamic>> listenToPaymentUpdates({
    required String orderId,
  }) async* {
    // For real-time updates, use WebSocket or Firebase Realtime DB
    // This example uses polling with stream
    
    for (int i = 0; i < 120; i++) { // Poll for 2 hours max
      try {
        final status = await checkPaymentStatus(orderId: orderId);
        
        yield status;
        
        // Stop polling if payment confirmed or rejected
        if (status['data']['status'] == 'confirmed' || 
            status['data']['status'] == 'rejected') {
          break;
        }
        
        // Wait 5 seconds before next check
        await Future.delayed(Duration(seconds: 5));
      } catch (e) {
        print('Error in payment stream: $e');
        await Future.delayed(Duration(seconds: 5));
      }
    }
  }

  /// Firebase Realtime Database approach (better for real-time)
  Stream<Map<String, dynamic>> listenToPaymentUpdatesRealtime({
    required String orderId,
  }) {
    // Using Firebase Realtime Database for real-time updates
    // return FirebaseDatabase.instance
    //     .ref('orders/$orderId/payment')
    //     .onValue
    //     .map((event) => event.snapshot.value as Map<String, dynamic>);
    
    return Stream.empty();
  }

  /// Get payment history for an order
  Future<List<Map<String, dynamic>>> getPaymentHistory({
    required String orderId,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$_backendUrl/api/payment/history/$orderId'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data['data'] ?? []);
      } else {
        throw Exception('Failed to fetch payment history');
      }
    } catch (e) {
      print('Error fetching payment history: $e');
      rethrow;
    }
  }
}
```

**File:** `lib/screens/payment/payment_verification_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lottie/lottie.dart';
import '../../models/order.dart';
import '../../services/payment_verification_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';

class PaymentVerificationScreen extends StatefulWidget {
  final Order order;

  const PaymentVerificationScreen({required this.order});

  @override
  State<PaymentVerificationScreen> createState() => 
      _PaymentVerificationScreenState();
}

class _PaymentVerificationScreenState extends State<PaymentVerificationScreen> {
  late PaymentVerificationService _verificationService;
  late Stream<Map<String, dynamic>> _paymentStream;

  @override
  void initState() {
    super.initState();
    final authProvider = context.read<AuthProvider>();
    _verificationService = PaymentVerificationService(
      accessToken: authProvider.accessToken,
    );

    // Start listening to payment updates
    _paymentStream = _verificationService.listenToPaymentUpdates(
      orderId: widget.order.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Xác nhận Thanh toán'),
        elevation: 0,
      ),
      body: StreamBuilder<Map<String, dynamic>>(
        stream: _paymentStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildWaitingScreen();
          }

          if (snapshot.hasError) {
            return _buildErrorScreen(snapshot.error.toString());
          }

          if (!snapshot.hasData) {
            return _buildWaitingScreen();
          }

          final paymentData = snapshot.data!;
          final status = paymentData['data']['status'] ?? 'pending';

          switch (status) {
            case 'confirmed':
              return _buildSuccessScreen(paymentData);
            case 'rejected':
              return _buildFailedScreen(paymentData);
            case 'pending':
            case 'pending_verification':
              return _buildWaitingScreen();
            default:
              return _buildWaitingScreen();
          }
        },
      ),
    );
  }

  Widget _buildWaitingScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/animations/loading.json',
            width: 150,
            height: 150,
          ),
          SizedBox(height: 24),
          Text(
            'Đang xác nhận thanh toán',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SizedBox(height: 12),
          Text(
            'Vui lòng đợi trong khi chúng tôi xác nhận giao dịch của bạn...',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          SizedBox(height: 24),
          Text(
            'Mã đơn hàng: ${widget.order.id}',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessScreen(Map<String, dynamic> paymentData) {
    // Update order status in provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final orderProvider = context.read<OrderProvider>();
      // Update order status if needed
    });

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/animations/success.json',
            width: 150,
            height: 150,
            repeat: false,
          ),
          SizedBox(height: 24),
          Text(
            'Thanh toán thành công!',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.green,
            ),
          ),
          SizedBox(height: 12),
          Card(
            margin: EdgeInsets.symmetric(horizontal: 16),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildInfoRow(
                    'Số tiền',
                    '${paymentData['data']['amount']} VNĐ',
                  ),
                  Divider(),
                  _buildInfoRow(
                    'Trạng thái',
                    'Đã xác nhận',
                  ),
                  Divider(),
                  _buildInfoRow(
                    'Thời gian',
                    _formatDateTime(
                      paymentData['data']['verifiedAt'] ?? DateTime.now()
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              Navigator.popUntil(context, (route) => route.isFirst);
            },
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 48, vertical: 12),
            ),
            child: Text('Quay về Trang chủ'),
          ),
        ],
      ),
    );
  }

  Widget _buildFailedScreen(Map<String, dynamic> paymentData) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 80,
            color: Colors.red,
          ),
          SizedBox(height: 24),
          Text(
            'Thanh toán không thành công',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Colors.red,
            ),
          ),
          SizedBox(height: 12),
          Text(
            paymentData['data']['notes'] ?? 
            'Vui lòng liên hệ với chúng tôi để hỗ trợ',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Quay lại'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorScreen(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.warning_outlined, size: 80, color: Colors.orange),
          SizedBox(height: 16),
          Text('Có lỗi xảy ra'),
          SizedBox(height: 8),
          Text(error, style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey)),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  String _formatDateTime(dynamic dateTime) {
    if (dateTime is String) {
      dateTime = DateTime.parse(dateTime);
    }
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} '
        '${dateTime.hour}:${dateTime.minute}';
  }
}
```

### 🖥️ Backend (Node.js/Express)

**File:** `backend/routes/webhook.routes.js`

```javascript
const express = require('express');
const router = express.Router();
const crypto = require('crypto');
const Order = require('../models/Order');
const Payment = require('../models/Payment');
const PaymentWebhook = require('../models/PaymentWebhook');
const { sendNotification } = require('../services/notification-service');

// PayOS Webhook Secret (from environment)
const PAYOS_CHECKSUM_KEY = process.env.PAYOS_CHECKSUM_KEY;

/// Webhook from PayOS for payment confirmation
/// POST /api/webhook/payos
router.post('/payos', async (req, res) => {
  try {
    const {
      code,
      desc,
      data,
      signature,
    } = req.body;

    // Step 1: Verify webhook signature
    if (!verifyPayOSSignature(req.body, signature)) {
      console.warn('Invalid PayOS webhook signature');
      return res.status(401).json({
        success: false,
        message: 'Invalid signature',
      });
    }

    // Store webhook for audit trail
    const webhookRecord = new PaymentWebhook({
      provider: 'payos',
      rawData: req.body,
      status: 'received',
    });
    await webhookRecord.save();

    // Step 2: Check response code
    if (code !== '00') {
      console.log('PayOS webhook with non-success code:', code, desc);
      return res.status(200).json({
        success: false,
        message: 'Non-success payment',
      });
    }

    // Step 3: Extract transaction data
    const {
      orderCode,
      amount,
      transactionDateTime,
      counterAccountBankId,
      counterAccountNumber,
      transactionContent,
      referenceCode,
    } = data;

    // Step 4: Find order by reference
    // Reference format: Order_ORD20260512001 or similar
    const orderId = extractOrderId(transactionContent);
    const order = await Order.findById(orderId);

    if (!order) {
      console.warn('Order not found for webhook:', transactionContent);
      webhookRecord.status = 'failed';
      webhookRecord.reason = 'Order not found';
      await webhookRecord.save();

      return res.status(200).json({
        success: false,
        message: 'Order not found',
      });
    }

    // Step 5: Verify amount matches
    if (amount !== order.totalAmount * 100) { // PayOS uses cents
      console.warn('Amount mismatch for order:', orderId);
      webhookRecord.status = 'failed';
      webhookRecord.reason = 'Amount mismatch';
      await webhookRecord.save();

      return res.status(200).json({
        success: false,
        message: 'Amount mismatch',
      });
    }

    // Step 6: Update payment record
    let payment = await Payment.findOne({ orderId: order._id });

    if (!payment) {
      payment = new Payment({
        orderId: order._id,
        userId: order.userId,
        amount: order.totalAmount,
        method: 'bank_transfer_payos',
      });
    }

    payment.status = 'verified';
    payment.transactionId = orderCode;
    payment.webhookData = data;
    payment.verifiedAt = new Date(transactionDateTime);
    await payment.save();

    // Step 7: Update order status
    order.paymentStatus = 'completed';
    order.status = 'confirmed'; // Ready for processing
    order.paymentId = payment._id;
    order.paymentConfirmedAt = new Date();
    await order.save();

    // Step 8: Update webhook record
    webhookRecord.status = 'processed';
    webhookRecord.orderId = order._id;
    webhookRecord.paymentId = payment._id;
    await webhookRecord.save();

    // Step 9: Send notifications
    await sendNotification({
      type: 'payment_confirmed',
      userId: order.userId,
      orderId: order._id,
      amount: order.totalAmount,
      channel: ['push', 'email', 'sms'],
    });

    // Notify admin
    await sendAdminNotification({
      type: 'order_payment_confirmed',
      orderId: order._id,
      amount: order.totalAmount,
    });

    console.log('Payment confirmed for order:', orderId);

    res.status(200).json({
      success: true,
      message: 'Webhook processed successfully',
    });

  } catch (error) {
    console.error('PayOS Webhook Error:', error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
});

/// Webhook from Casso API
/// POST /api/webhook/casso
router.post('/casso', async (req, res) => {
  try {
    const {
      id,
      transactionDate,
      accountNumber,
      transactionAmount,
      transactionContent,
      referenceCode,
      status,
    } = req.body;

    // Similar flow as PayOS
    // Extract order ID, verify amount, update status
    const orderId = extractOrderId(transactionContent);
    const order = await Order.findById(orderId);

    if (order && status === 'SUCCESS') {
      let payment = await Payment.findOne({ orderId: order._id });
      if (!payment) {
        payment = new Payment({
          orderId: order._id,
          userId: order.userId,
          amount: order.totalAmount,
          method: 'bank_transfer_casso',
        });
      }

      payment.status = 'verified';
      payment.transactionId = id;
      payment.verifiedAt = new Date(transactionDate);
      payment.webhookData = req.body;
      await payment.save();

      order.paymentStatus = 'completed';
      order.status = 'confirmed';
      order.paymentId = payment._id;
      await order.save();

      // Send notifications
      await sendNotification({
        type: 'payment_confirmed',
        userId: order.userId,
        orderId: order._id,
      });
    }

    res.status(200).json({ success: true });

  } catch (error) {
    console.error('Casso Webhook Error:', error);
    res.status(500).json({ success: false });
  }
});

/// Manual payment verification by admin
/// POST /api/admin/verify-payment
router.post('/verify-payment', requireAdmin, async (req, res) => {
  try {
    const { paymentId, action, notes } = req.body;
    const adminId = req.userId;

    const payment = await Payment.findById(paymentId);
    if (!payment) {
      return res.status(404).json({
        success: false,
        message: 'Payment not found',
      });
    }

    const order = await Order.findById(payment.orderId);

    if (action === 'approve') {
      payment.status = 'verified';
      payment.verifiedAt = new Date();
      payment.verifiedBy = adminId;
      payment.notes = notes;
      await payment.save();

      order.paymentStatus = 'completed';
      order.status = 'confirmed';
      order.paymentConfirmedAt = new Date();
      await order.save();

      // Send notification to user
      await sendNotification({
        type: 'payment_confirmed',
        userId: order.userId,
        orderId: order._id,
      });

    } else if (action === 'reject') {
      payment.status = 'rejected';
      payment.verifiedBy = adminId;
      payment.notes = notes;
      await payment.save();

      order.paymentStatus = 'failed';
      order.status = 'cancelled';
      await order.save();

      // Send notification to user
      await sendNotification({
        type: 'payment_rejected',
        userId: order.userId,
        orderId: order._id,
        reason: notes,
      });
    }

    res.status(200).json({
      success: true,
      message: `Payment ${action}ed successfully`,
    });

  } catch (error) {
    console.error('Verify Payment Error:', error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
});

// Helper functions

function verifyPayOSSignature(data, signature) {
  // Create signature from data
  const dataStr = JSON.stringify(data.data);
  const hmac = crypto
    .createHmac('sha256', PAYOS_CHECKSUM_KEY)
    .update(dataStr)
    .digest('hex');

  return hmac === signature;
}

function extractOrderId(transactionContent) {
  // Extract order ID from transaction content
  // Example: "Order_ORD20260512001" or "ORD20260512001"
  const match = transactionContent.match(/ORD\d+/);
  return match ? match[0] : null;
}

async function sendAdminNotification(notification) {
  // Send to admin via email or push
  console.log('Admin notification:', notification);
}

module.exports = router;
```

**File:** `backend/routes/payment-status.routes.js`

```javascript
const express = require('express');
const router = express.Router();
const Order = require('../models/Order');
const Payment = require('../models/Payment');
const { verifyToken } = require('../middleware/auth');

/// GET /api/payment/status/:orderId
/// Get current payment status for an order
router.get('/status/:orderId', verifyToken, async (req, res) => {
  try {
    const orderId = req.params.orderId;
    const userId = req.userId;

    const order = await Order.findById(orderId);
    if (!order || order.userId.toString() !== userId) {
      return res.status(404).json({
        success: false,
        message: 'Order not found',
      });
    }

    const payment = await Payment.findOne({ orderId });

    res.status(200).json({
      success: true,
      data: {
        orderId: order._id,
        status: payment?.status || 'pending',
        paymentStatus: order.paymentStatus,
        amount: order.totalAmount,
        method: payment?.method,
        verifiedAt: payment?.verifiedAt,
        notes: payment?.notes,
      },
    });

  } catch (error) {
    console.error('Get Payment Status Error:', error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
});

/// GET /api/payment/history/:orderId
/// Get payment history for an order
router.get('/history/:orderId', verifyToken, async (req, res) => {
  try {
    const orderId = req.params.orderId;
    const userId = req.userId;

    const order = await Order.findById(orderId);
    if (!order || order.userId.toString() !== userId) {
      return res.status(404).json({
        success: false,
        message: 'Order not found',
      });
    }

    const payments = await Payment.find({ orderId })
      .sort({ createdAt: -1 });

    res.status(200).json({
      success: true,
      data: payments.map(p => ({
        id: p._id,
        amount: p.amount,
        method: p.method,
        status: p.status,
        createdAt: p.createdAt,
        verifiedAt: p.verifiedAt,
      })),
    });

  } catch (error) {
    console.error('Get Payment History Error:', error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
});

module.exports = router;
```

---

# 📊 DATABASE SCHEMA MỞ RỘNG

## Cấu Trúc Firestore (Firebase)

```javascript
// 1. USERS Collection (Updated)
{
  uid: "user_123",
  email: "user@example.com",
  displayName: "John Doe",
  photoUrl: "https://...",
  role: "customer",
  googleId: "google_oauth_id",
  authProvider: "google",
  addresses: [
    {
      addressId: "addr_1",
      label: "Home",
      street: "123 Main St",
      district: "District 1",
      city: "Ho Chi Minh",
      postalCode: "70000",
      isDefault: true
    }
  ],
  createdAt: Timestamp,
  updatedAt: Timestamp,
  lastLogin: Timestamp
}

// 2. ORDERS Collection (Updated)
{
  orderId: "ORD20260512001",
  userId: "user_123",
  items: [
    {
      productId: "prod_456",
      productName: "iPhone 15",
      price: 25000000,
      quantity: 1
    }
  ],
  totalAmount: 25000000,
  shippingAddress: {...},
  shippingName: "John Doe",
  shippingPhone: "0901234567",
  
  // Payment fields (NEW)
  paymentMethod: "Bank Transfer - QR",
  paymentStatus: "pending" | "pending_verification" | "completed" | "failed",
  paymentId: "payment_789",
  paymentConfirmedAt: Timestamp,
  
  status: "pending" | "confirmed" | "processing" | "shipped" | "delivered" | "cancelled",
  
  createdAt: Timestamp,
  updatedAt: Timestamp,
  expiresAt: Timestamp // For 30-min payment window
}

// 3. PAYMENTS Collection (NEW)
{
  paymentId: "payment_789",
  orderId: "ORD20260512001",
  userId: "user_123",
  
  // General
  amount: 25000000,
  method: "bank_transfer" | "bank_transfer_qr" | "bank_transfer_manual" | "stripe",
  status: "pending" | "pending_verification" | "verified" | "failed",
  
  // Bank Transfer Fields
  bankInfo: {
    bankCode: "970436",
    bankName: "Vietcombank",
    accountNumber: "1234567890",
    accountName: "SHOPZONE COMPANY"
  },
  qrCode: "data:image/png;base64,...",  // or URL
  description: "Order_ORD20260512001",
  
  // Manual Upload Fields
  receiptUrl: "https://storage.../receipts/...",
  receiptUploadedAt: Timestamp,
  
  // Webhook Fields
  webhookData: {...},
  transactionId: "txn_payos_12345",
  
  // Verification
  verifiedAt: Timestamp,
  verifiedBy: "admin_id",
  notes: "Manual approval from admin",
  
  // Timestamps
  createdAt: Timestamp,
  updatedAt: Timestamp,
  expiresAt: Timestamp // For 24-hour QR code validity
}

// 4. PAYMENT_WEBHOOKS Collection (NEW - Audit Trail)
{
  webhookId: "webhook_xyz",
  provider: "payos" | "casso" | "sepay",
  status: "received" | "processed" | "failed",
  rawData: {...},
  
  orderId: "ORD20260512001",
  paymentId: "payment_789",
  
  reason: "Error message if failed",
  
  receivedAt: Timestamp,
  processedAt: Timestamp
}
```

## Cấu Trúc MongoDB (Node.js)

### Collections Schema

```javascript
// Users Schema
db.createCollection("users", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["email", "displayName", "role"],
      properties: {
        _id: { bsonType: "objectId" },
        email: { bsonType: "string" },
        displayName: { bsonType: "string" },
        photoUrl: { bsonType: "string" },
        googleId: { bsonType: "string" },
        role: { enum: ["customer", "admin"] },
        authProvider: { enum: ["google", "email"] },
        refreshTokens: {
          bsonType: "array",
          items: {
            bsonType: "object",
            properties: {
              token: { bsonType: "string" },
              createdAt: { bsonType: "date" },
              expiresAt: { bsonType: "date" }
            }
          }
        },
        addresses: {
          bsonType: "array",
          items: {
            bsonType: "object",
            properties: {
              addressId: { bsonType: "string" },
              label: { bsonType: "string" },
              street: { bsonType: "string" },
              district: { bsonType: "string" },
              city: { bsonType: "string" },
              isDefault: { bsonType: "bool" }
            }
          }
        },
        createdAt: { bsonType: "date" },
        updatedAt: { bsonType: "date" },
        isActive: { bsonType: "bool" }
      }
    }
  }
});

// Orders Schema
db.createCollection("orders", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["userId", "totalAmount", "status"],
      properties: {
        _id: { bsonType: "objectId" },
        userId: { bsonType: "objectId" },
        orderNumber: { bsonType: "string" },
        items: {
          bsonType: "array",
          items: {
            bsonType: "object",
            properties: {
              productId: { bsonType: "objectId" },
              quantity: { bsonType: "int" },
              price: { bsonType: "double" }
            }
          }
        },
        totalAmount: { bsonType: "double" },
        paymentMethod: { bsonType: "string" },
        paymentStatus: { enum: ["pending", "pending_verification", "completed", "failed"] },
        paymentId: { bsonType: "objectId" },
        paymentConfirmedAt: { bsonType: "date" },
        status: { enum: ["pending", "confirmed", "processing", "shipped", "delivered", "cancelled"] },
        shippingAddress: { bsonType: "object" },
        createdAt: { bsonType: "date" },
        updatedAt: { bsonType: "date" }
      }
    }
  }
});

// Payments Schema
db.createCollection("payments", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["orderId", "userId", "amount", "method"],
      properties: {
        _id: { bsonType: "objectId" },
        orderId: { bsonType: "objectId" },
        userId: { bsonType: "objectId" },
        amount: { bsonType: "double" },
        method: { enum: ["bank_transfer", "bank_transfer_qr", "stripe", "paypal"] },
        status: { enum: ["pending", "pending_verification", "verified", "failed"] },
        bankInfo: {
          bsonType: "object",
          properties: {
            bankCode: { bsonType: "string" },
            bankName: { bsonType: "string" },
            accountNumber: { bsonType: "string" }
          }
        },
        qrCode: { bsonType: "string" },
        description: { bsonType: "string" },
        receiptUrl: { bsonType: "string" },
        webhookData: { bsonType: "object" },
        transactionId: { bsonType: "string" },
        verifiedAt: { bsonType: "date" },
        verifiedBy: { bsonType: "string" },
        createdAt: { bsonType: "date" },
        expiresAt: { bsonType: "date" }
      }
    }
  }
});

// Create indexes
db.users.createIndex({ email: 1 }, { unique: true });
db.users.createIndex({ googleId: 1 }, { sparse: true });
db.orders.createIndex({ userId: 1 });
db.orders.createIndex({ status: 1 });
db.orders.createIndex({ createdAt: -1 });
db.payments.createIndex({ orderId: 1 });
db.payments.createIndex({ userId: 1 });
db.payments.createIndex({ status: 1 });
```

---

# 🔧 HƯỚNG DẪN CẤU HÌNH DỊCH VỤ BÊN THỨ BA

## 1. Google Cloud Console (Google Sign-In)

### Bước 1: Tạo Google Cloud Project

1. Truy cập https://console.cloud.google.com
2. Tạo project mới: "ShopZone"
3. Enable APIs:
   - Google+ API
   - Identity Toolkit API

### Bước 2: Tạo OAuth 2.0 Credentials

1. Đi tới **Credentials**
2. Click "Create Credentials" → "OAuth 2.0 Client ID"
3. Choose **Web application**
4. Add Authorized Redirect URIs:
   ```
   - http://localhost:3000/auth/google/callback
   - https://api.shopzone.com/auth/google/callback
   - https://shopzone.com/auth/google/callback
   ```
5. Add Authorized JavaScript Origins:
   ```
   - http://localhost:3000
   - https://shopzone.com
   ```
6. Download credentials JSON

### Bước 3: Cấu hình cho Flutter Mobile

1. Download `google-services.json` từ Firebase Console
2. Đặt vào `android/app/google-services.json`
3. Cấu hình `pubspec.yaml`:
   ```yaml
   dependencies:
     google_sign_in: ^6.2.0
     firebase_auth: ^5.5.4
   ```

### Bước 4: Cấu hình Environment Variables

```bash
# .env (Backend)
GOOGLE_CLIENT_ID=your_client_id.apps.googleusercontent.com
GOOGLE_CLIENT_SECRET=your_client_secret
GOOGLE_REDIRECT_URI=https://api.shopzone.com/auth/google/callback
```

---

## 2. PayOS Configuration (QR Code & Webhook)

### Đăng ký PayOS

1. Truy cập https://dashboard.payos.vn
2. Đăng ký tài khoản Business
3. Verify bank account
4. Get API credentials:
   - **Client ID**
   - **API Key**
   - **Checksum Key**

### Cấu hình API Keys

**File:** `backend/.env`

```bash
PAYOS_CLIENT_ID=your_client_id
PAYOS_API_KEY=your_api_key
PAYOS_CHECKSUM_KEY=your_checksum_key
PAYOS_WEBHOOK_URL=https://api.shopzone.com/webhook/payos

# Bank Information
BANK_ACCOUNT_NUMBER=1234567890
BANK_ACCOUNT_NAME=SHOPZONE COMPANY
BANK_CODE=970436
```

### Cấu hình Webhook

1. Trong PayOS Dashboard:
   - Đi tới **Integration** → **Webhook**
   - URL: `https://api.shopzone.com/webhook/payos`
   - Events: `TRANSACTION_COMPLETE`, `TRANSACTION_FAILED`

2. Backend Implementation:
   ```javascript
   // Verify webhook from PayOS
   const hmac = crypto
     .createHmac('sha256', PAYOS_CHECKSUM_KEY)
     .update(JSON.stringify(data))
     .digest('hex');
   
   if (hmac !== signature) {
     throw new Error('Invalid signature');
   }
   ```

---

## 3. Casso Configuration (Optional - Alternative)

### Đăng ký Casso API

1. Truy cập https://dashboard.casso.vn
2. Kết nối ngân hàng
3. Get API Key từ Settings

### Cấu hình

```bash
# .env
CASSO_API_KEY=your_api_key
CASSO_WEBHOOK_SECRET=your_webhook_secret
```

### Webhook Endpoint

```javascript
// GET transactions
GET https://api.casso.vn/v2/transactions
Headers: {
  'Authorization': `ApiKey ${CASSO_API_KEY}`
}

// Setup Webhook
POST https://api.casso.vn/v2/webhooks
{
  "url": "https://api.shopzone.com/webhook/casso",
  "events": ["TRANSACTION"]
}
```

---

## 4. VietQR Integration (QR Code Generation)

VietQR là dịch vụ free để tạo QR code chuyển khoản.

### API Endpoint

```
GET https://api.vietqr.io/build/{bankCode}/{accountNumber}/{amount}/{content}/
```

### Example

```bash
# Generate QR
GET https://api.vietqr.io/build/970436/1234567890/5000000/Order_ORD001/

# Response: PNG image
```

### Usage in Backend

```javascript
const vietqrUrl = `https://api.vietqr.io/build/${bankCode}/${accountNumber}/${amount}/${description}/`;

// Download QR image
const response = await axios.get(vietqrUrl, {
  responseType: 'arraybuffer'
});

const qrBase64 = Buffer.from(response.data).toString('base64');
const qrDataUrl = `data:image/png;base64,${qrBase64}`;
```

---

## 5. Firebase Realtime Database (Real-time Updates)

Để cập nhật thanh toán real-time, sử dụng Firebase:

```dart
// Flutter
FirebaseDatabase.instance
  .ref('orders/${orderId}/payment/status')
  .onValue
  .listen((event) {
    // Update UI when payment status changes
  });
```

```javascript
// Backend - Update Firebase
const db = admin.database();

await db.ref(`orders/${orderId}/payment`).update({
  status: 'confirmed',
  verifiedAt: new Date().toISOString(),
  amount: payment.amount,
});
```

---

## 6. Push Notification Service

### Firebase Cloud Messaging (FCM)

```dart
// Flutter
import 'package:firebase_messaging/firebase_messaging.dart';

final messaging = FirebaseMessaging.instance;
final fcmToken = await messaging.getToken();

// Save token to backend
```

```javascript
// Backend
const admin = require('firebase-admin');

await admin.messaging().send({
  token: userFCMToken,
  notification: {
    title: 'Payment Confirmed',
    body: 'Your payment has been confirmed',
  },
  data: {
    orderId: orderId,
    amount: amount,
  },
});
```

---

## 7. Email Service Configuration

### SendGrid (Recommended)

```bash
# .env
SENDGRID_API_KEY=your_api_key
SENDGRID_FROM_EMAIL=noreply@shopzone.com
```

```javascript
const sgMail = require('@sendgrid/mail');
sgMail.setApiKey(process.env.SENDGRID_API_KEY);

await sgMail.send({
  to: user.email,
  from: process.env.SENDGRID_FROM_EMAIL,
  subject: 'Payment Confirmed',
  html: `
    <h1>Thank you for your purchase!</h1>
    <p>Your payment has been confirmed.</p>
    <p>Order ID: ${orderId}</p>
  `,
});
```

---

## 8. Admin Panel Setup

Tạo giao diện admin để xác minh thanh toán thủ công:

### Admin Routes

```javascript
// POST /api/admin/verify-payment
// GET /api/admin/pending-payments
// GET /api/admin/payment-receipts/:paymentId
```

### Admin Features

- View pending payments
- Review uploaded receipts
- Approve/Reject payments
- Add notes
- Export payment reports

---

# 📋 SUMMARY CHECKLIST

## Frontend (Flutter)

- [ ] Add `google_sign_in` package to pubspec.yaml
- [ ] Implement `GoogleAuthService`
- [ ] Update `AuthProvider` with Google Sign-In
- [ ] Create `PaymentService` for QR code generation
- [ ] Build `QRPaymentScreen` UI
- [ ] Implement `PaymentVerificationService`
- [ ] Build `PaymentVerificationScreen` with real-time updates
- [ ] Add token storage (secure_storage)
- [ ] Implement token refresh logic
- [ ] Add error handling and retry logic

## Backend (Node.js)

- [ ] Setup Express server
- [ ] Configure MongoDB/Firebase Firestore
- [ ] Implement Google OAuth verification
- [ ] Create JWT token generation/validation
- [ ] Setup payment routes (generate QR, upload receipt)
- [ ] Configure webhook endpoints
- [ ] Implement PayOS/Casso webhook handlers
- [ ] Setup email notifications
- [ ] Create admin APIs for payment verification
- [ ] Setup logging and error handling
- [ ] Configure CORS and security

## Configuration

- [ ] Setup Google Cloud Console
- [ ] Get PayOS API credentials
- [ ] Configure Firebase/Firestore
- [ ] Setup email service (SendGrid)
- [ ] Configure webhook URLs
- [ ] Setup SSL certificates
- [ ] Create environment files

## Database

- [ ] Create User schema
- [ ] Create Order schema (with payment fields)
- [ ] Create Payment schema
- [ ] Create PaymentWebhook schema
- [ ] Setup indexes
- [ ] Create validation rules

---

**Tài liệu này cung cấp đầy đủ hướng dẫn triển khai. Nếu bạn cần giải thích thêm hoặc cần code cho một phần cụ thể, vui lòng cho tôi biết!**
