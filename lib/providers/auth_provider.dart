import 'package:flutter/foundation.dart';
import 'package:appwrite/models.dart' as models;
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  models.User? _user;
  bool _isLoading = true;
  String? _errorMessage;

  models.User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _user != null;

  AuthProvider() {
    checkSession();
  }

  Future<void> checkSession() async {
    _isLoading = true;
    notifyListeners();
    try {
      _user = await _authService.getUser();
    } catch (e) {
      _user = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loginWithGoogle() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (kIsWeb) {
        // Redirect to root
        final String redirectUrl = Uri.base.origin;
        await _authService.loginWithGoogle(
          success: redirectUrl,
          failure: redirectUrl,
        );
      } else {
        await _authService.loginWithGoogle();
        // On mobile, await returns when flow is done
        await checkSession();
      }
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _authService.logout();
      _user = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
