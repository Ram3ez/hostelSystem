import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';
import 'screens/system_screen.dart';
import 'screens/image_capture_screen.dart';
import 'widgets/loading_indicator.dart';
import 'widgets/gradient_background.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => AuthProvider())],
      child: const MainApp(),
    ),
  );
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Hostel System',
      theme: AppTheme.darkTheme, // Use the new theme
      routes: {
        '/system': (context) => const SystemScreen(),
        '/image_capture': (context) => const ImageCaptureScreen(),
      },
      home: Consumer<AuthProvider>(
        builder: (context, auth, _) {
          if (auth.isLoading) {
            return const Scaffold(
              body: GradientBackground(child: CustomLoadingIndicator()),
            );
          }

          return const HomeScreen(); //auth.isLoggedIn ? const HomeScreen() : const LoginScreen();
        },
      ),
    );
  }
}
