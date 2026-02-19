/// Authentication wrapper widget
/// 
/// This widget handles authentication state and displays the appropriate
/// screen based on whether the user is authenticated or not.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../presentation/providers/auth_providers.dart';
import '../../presentation/screens/decision_list_screen.dart';
import 'login_screen.dart';
import '../shared/loading_screen.dart';
import '../shared/error_screen.dart';

/// Wrapper widget that handles authentication state and navigation
/// 
/// This widget listens to authentication state changes and displays
/// the appropriate screen based on whether the user is authenticated.
class AuthWrapper extends ConsumerWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    
    return authState.when(
      data: (user) {
        if (user != null) {
          // User is authenticated - show main app
          return const DecisionListScreen();
        } else {
          // User is not authenticated - show login screen
          return const LoginScreen();
        }
      },
      loading: () => const LoadingScreen(),
      error: (error, stackTrace) => ErrorScreen(error: error.toString()),
    );
  }
}