import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../home/home_screen.dart';
import 'login_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    // Remove splash screen after first frame
    FlutterNativeSplash.remove();

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, child) {
          debugPrint(
            'AuthWrapper building: isLoading=${authProvider.isLoading}, isAuthenticated=${authProvider.isAuthenticated}',
          );

          if (authProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            );
          }

          if (authProvider.isAuthenticated) {
            debugPrint('User authenticated, navigating to appropriate screen');

            // No need to seed questions since we're using hardcoded questions
            WidgetsBinding.instance.addPostFrameCallback((_) {
              debugPrint('Using hardcoded questions - no seeding needed');
            });

            // Use Navigator to push to appropriate screen instead of replacing
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!Navigator.of(context).canPop()) {
                // Only navigate if this is the initial load
                debugPrint('Initial load, navigating to HomeScreen');
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (context) => const HomeScreen()),
                );
              } else {
                debugPrint('Already on a screen, staying put');
              }
            });
            return const SizedBox.shrink();
          } else {
            debugPrint('User not authenticated, showing LoginScreen');
            // Always show LoginScreen when not authenticated, regardless of navigation stack
            return const LoginScreen();
          }
        },
      ),
    );
  }
}
