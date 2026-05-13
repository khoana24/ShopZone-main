import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/app_user.dart';

/// Provider quản lý trạng thái xác thực (Authentication State Management)
class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  User? _user;
  AppUser? _appUser;
  bool _isLoading = false;
  String? _error;

  // Getters cơ bản
  User? get user => _user;
  AppUser? get appUser => _appUser;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;
  String? get error => _error;
  String get userId => _user?.uid ?? '';

  // Ưu tiên lấy thông tin hiển thị từ model AppUser (Firestore), fallback về đối tượng Firebase Auth
  String get displayName => _appUser?.displayName.isNotEmpty == true
      ? _appUser!.displayName
      : (_user?.displayName ?? 'User');

  String get email => _appUser?.email.isNotEmpty == true
      ? _appUser!.email
      : (_user?.email ?? '');

  // Các getter bổ trợ truy xuất thông tin chi tiết cho UI (Checkout, Profile, Admin)
  String get phoneNumber => _appUser?.phoneNumber ?? '';
  String get address => _appUser?.address ?? '';
  bool get isAdmin => _appUser?.isAdmin ?? false; // Hỗ trợ kiểm tra phân quyền Admin

  AuthProvider() {
    // Lắng nghe sự thay đổi trạng thái xác thực từ Firebase Auth
    _authService.authStateChanges.listen((User? user) async {
      _user = user;
      if (user != null) {
        // Tải profile chi tiết từ Firestore khi người dùng đăng nhập thành công
        await _fetchAppUser(user.uid);
      } else {
        _appUser = null;
      }
      notifyListeners();
    });
  }

  /// Tải thông tin chi tiết AppUser từ Firestore
  Future<void> _fetchAppUser(String uid) async {
    try {
      final doc = await FirestoreService().getUserProfile(uid);
      if (doc.exists) {
        _appUser = AppUser.fromFirestore(doc);
      } else {
        // Khởi tạo profile gốc trên Firestore nếu user mới đăng nhập lần đầu
        _appUser = AppUser(
          uid: uid,
          email: _user?.email ?? '',
          displayName: _user?.displayName ?? '',
        );
        await FirestoreService().updateUserProfile(_appUser!);
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error fetching AppUser: $e');
    }
  }

  /// Luồng Đăng nhập bằng Google
  Future<bool> signInWithGoogle() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final credential = await _authService.signInWithGoogle();
      
      if (credential == null) {
        // Người dùng chủ động hủy hoặc đóng pop-up chọn tài khoản Google
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Tải thông tin user từ Firestore sau khi Google Auth thành công
      if (credential.user != null) {
        await _fetchAppUser(credential.user!.uid);
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Đăng nhập Google thất bại. Vui lòng thử lại.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Đăng nhập bằng Email & Password
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _authService.signIn(email: email, password: password);
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Đã xảy ra lỗi không xác định. Vui lòng thử lại.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Đăng ký tài khoản mới
  Future<bool> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _authService.register(
        email: email,
        password: password,
        displayName: displayName,
      );
      _isLoading = false;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _getErrorMessage(e.code);
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Đã xảy ra lỗi không xác định. Vui lòng thử lại.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Cập nhật thông tin Profile (Họ tên, SĐT, Địa chỉ)
  Future<bool> updateProfile({
    required String displayName,
    required String phoneNumber,
    required String address,
  }) async {
    if (_user == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final updatedUser = AppUser(
        uid: _user!.uid,
        email: _user!.email ?? _appUser?.email ?? '',
        displayName: displayName.trim(),
        photoUrl: _appUser?.photoUrl ?? _user!.photoURL ?? '',
        phoneNumber: phoneNumber.trim(),
        address: address.trim(),
        role: _appUser?.role ?? 'user', // Giữ nguyên phân quyền hiện tại
        createdAt: _appUser?.createdAt,
      );

      // Cập nhật dữ liệu trên Firestore
      await FirestoreService().updateUserProfile(updatedUser);

      // Cập nhật Display Name trên Firebase Auth SDK nếu có thay đổi
      if (_user!.displayName != displayName.trim()) {
        await _user!.updateDisplayName(displayName.trim());
      }

      // Đồng bộ state cục bộ
      _appUser = updatedUser;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Không thể cập nhật thông tin. Vui lòng thử lại.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Đăng xuất
  Future<void> signOut() async {
    await _authService.signOut();
    _user = null;
    _appUser = null;
    notifyListeners();
  }

  /// Gửi email đặt lại mật khẩu
  Future<bool> resetPassword(String email) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _authService.resetPassword(email);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Không thể gửi email đặt lại mật khẩu. Vui lòng thử lại.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Xóa thông báo lỗi
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Chuyển đổi mã lỗi Firebase sang thông điệp thân thiện
  String _getErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'Không tìm thấy tài khoản nào với email này.';
      case 'wrong-password':
        return 'Mật khẩu không chính xác. Vui lòng thử lại.';
      case 'email-already-in-use':
        return 'Email này đã được sử dụng cho một tài khoản khác.';
      case 'weak-password':
        return 'Mật khẩu phải có ít nhất 6 ký tự.';
      case 'invalid-email':
        return 'Vui lòng nhập một địa chỉ email hợp lệ.';
      case 'too-many-requests':
        return 'Đăng nhập thất bại quá nhiều lần. Vui lòng thử lại sau.';
      default:
        return 'Xác thực thất bại. Vui lòng thử lại.';
    }
  }
}