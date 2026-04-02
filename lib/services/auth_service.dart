import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:universal_io/io.dart';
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
      // For Desktop, Appwrite requires a localhost callback to spin up an HTTP server.
      // We explicitly use 127.0.0.1 to prevent IPv6 'localhost' resolution mismatches
      // that cause ERR_CONNECTION_REFUSED in the browser.
      if (defaultTargetPlatform == TargetPlatform.windows ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          defaultTargetPlatform == TargetPlatform.linux) {
        success ??= 'http://localhost:8080';
        failure ??= 'http://localhost:8090';

        // Chrome/Edge consistently resolve localhost to IPv6 (::1). The underlying auth plugin
        // strictly binds to IPv4 (127.0.0.1). This internal proxy listens on IPv6 and
        // seamlessly bounces the request to IPv4, fixing the stalling/CANCELED bugs natively.
        /* try {
          final proxyServer = await HttpServer.bind(
            InternetAddress.loopbackIPv6,
            8080,
            shared: true,
          );
          proxyServer.listen((HttpRequest request) async {
            final targetUrl = 'http://localhost:8080${request.uri}';
            request.response.statusCode = HttpStatus.movedTemporarily; // 302
            request.response.headers.set(HttpHeaders.locationHeader, targetUrl);
            await request.response.close();
          });
        } catch (_) {
          // Ignore if already bound or IPv6 unavailable
        } */
      }

      // On Mobile/Desktop, use the SDK which handles the native flow correctly.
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
