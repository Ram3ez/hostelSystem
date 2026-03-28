import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/auth_provider.dart';
import '../widgets/gradient_background.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => auth.logout(),
          ).animate().fadeIn(delay: 500.ms),
        ],
      ),
      body: GradientBackground(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 100), // Top spacing
              // Minimal Welcome Text
              Text(
                'HELLO,',
                style: GoogleFonts.poppins(
                  color: Colors.white54,
                  fontSize: 14,
                  letterSpacing: 2.0,
                  fontWeight: FontWeight.w500,
                ),
              ).animate().fadeIn(),
              const SizedBox(height: 8),
              Text(
                (user?.name ?? 'STUDENT').toUpperCase(),
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ).animate().fadeIn(delay: 200.ms),

              Expanded(
                flex: 4, // Allocate significant space for buttons
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    bool isWide = constraints.maxWidth > 600;

                    return Flex(
                      direction: isWide ? Axis.horizontal : Axis.vertical,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Outing Button
                        Expanded(
                          child: _buildActionButton(
                            context,
                            title: 'OUTING',
                            subtitle: 'Short Duration',
                            icon: Icons.directions_walk,
                            color: AppTheme.secondaryColor,
                            delay: 300,
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Initiate Outing Clicked'),
                                ),
                              );
                            },
                          ),
                        ),

                        SizedBox(
                          width: isWide ? 20 : 0,
                          height: isWide ? 0 : 20,
                        ),

                        // Leave Button
                        Expanded(
                          child: _buildActionButton(
                            context,
                            title: 'LEAVE',
                            subtitle: 'Long Duration',
                            icon: Icons.home_filled,
                            color: AppTheme.primaryColor,
                            delay: 400,
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Request Leave Clicked'),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => Navigator.pushNamed(context, '/system'),
                icon: const Icon(Icons.settings),
                label: const Text('Go to System', style: TextStyle(fontSize: 16)),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppTheme.surfaceColor,
                ),
              ).animate().fadeIn(delay: 500.ms),

              const Spacer(flex: 1),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required int delay,
    required VoidCallback onTap,
  }) {
    return Container(
          // Height is determined by parent Expanded
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              splashColor: color.withOpacity(0.1),
              highlightColor: Colors.white.withOpacity(0.02),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      size: 48,
                      color: color.withOpacity(0.9),
                    ), // Larger Icon
                    const SizedBox(height: 16),
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 20, // Larger Text
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withOpacity(0.9),
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.4),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(delay: delay.ms)
        .slideY(begin: 0.1, curve: Curves.easeOut);
  }
}
