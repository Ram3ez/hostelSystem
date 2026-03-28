import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/auth_provider.dart';
import '../widgets/gradient_background.dart';
import '../theme/app_theme.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      body: GradientBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(30.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Minimal Logo
                const Icon(
                  Icons.apartment_rounded,
                  size: 80, // Larger, standalone icon
                  color: Colors.white,
                ).animate().fadeIn(duration: 800.ms),

                const SizedBox(height: 20),

                Text(
                  'HOSTEL SYSTEM',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 3.0, // Wider spacing for modern minimal look
                  ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(delay: 200.ms),

                const SizedBox(height: 60),

                // Error Message
                if (auth.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Text(
                      auth.errorMessage!,
                      style: GoogleFonts.poppins(
                        color: AppTheme.errorColor,
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ).animate().fadeIn(),

                // Minimal Login Button
                if (auth.isLoading)
                  const CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  )
                else
                  _buildMinimalLoginButton(context, auth),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMinimalLoginButton(BuildContext context, AuthProvider auth) {
    return Container(
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8), // Less rounded
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => auth.loginWithGoogle(),
          borderRadius: BorderRadius.circular(8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.login_rounded, color: Colors.black, size: 20),
              const SizedBox(width: 12),
              Text(
                'CONTINUE WITH GOOGLE',
                style: GoogleFonts.poppins(
                  color: Colors.black,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: 400.ms);
  }
}
