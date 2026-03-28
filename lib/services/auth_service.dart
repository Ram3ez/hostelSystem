import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants.dart';

class AuthService {
  final Client _client = Client();
  late final Account _account;

  AuthService() {
    _client
        .setEndpoint(AppConstants.appwriteEndpoint)
        .setProject(AppConstants.appwriteProjectId);

    _account = Account(_client);
  }

  Future<models.User?> getUser() async {
    try {
      // Add a timeout to prevent infinite loading if network is poor
      return await _account.get().timeout(const Duration(seconds: 5));
    } catch (e) {
      return null;
    }
  }

  Future<void> loginWithGoogle({String? success, String? failure}) async {
    if (kIsWeb) {
      // On Web, manually construct the OAuth2 URL and launch it in the same tab ('_self')
      // to avoid popup blockers and ensure a smooth redirect flow.
      final String url =
          '${AppConstants.appwriteEndpoint}/account/sessions/oauth2/google'
          '?project=${AppConstants.appwriteProjectId}'
          '&success=$success'
          '&failure=$failure'
          '&mode=admin'; // Mode is optional, but robust apps often use it.

      await launchUrl(Uri.parse(url), webOnlyWindowName: '_self');
    } else {
      // On Mobile, use the SDK which handles the native flow correctly.
      try {
        await _account.createOAuth2Session(
          provider: OAuthProvider.google,
          success: success,
          failure: failure,
        );
      } catch (e) {
        rethrow;
      }
    }
  }

  Future<void> logout() async {
    try {
      await _account.deleteSession(sessionId: 'current');
    } catch (e) {
      rethrow;
    }
  }
}
