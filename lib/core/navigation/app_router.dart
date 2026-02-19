/// Application routing configuration using GoRouter
/// 
/// This file defines all routes and navigation logic for the application,
/// including authentication guards, route transitions, and deep linking support.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/decision.dart';
import '../../presentation/providers/auth_providers.dart';
import '../../presentation/screens/screens.dart';
import '../auth/auth_wrapper.dart';
import '../auth/login_screen.dart';
import '../shared/loading_screen.dart';
import '../shared/error_screen.dart';

/// Provider for the GoRouter configuration
/// 
/// This provider creates and manages the router instance with proper
/// authentication state integration and route guards.
final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);
  
  return GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      return authState.when(
        data: (user) {
          final isLoggedIn = user != null;
          final isOnAuthPage = state.matchedLocation == '/login' || 
                              state.matchedLocation == '/register';
          final isOnSplash = state.matchedLocation == '/splash';
          
          // If on splash, redirect based on auth state
          if (isOnSplash) {
            return isLoggedIn ? '/decisions' : '/login';
          }
          
          // If not logged in and not on auth page, redirect to login
          if (!isLoggedIn && !isOnAuthPage) {
            return '/login';
          }
          
          // If logged in and on auth page, redirect to decisions
          if (isLoggedIn && isOnAuthPage) {
            return '/decisions';
          }
          
          return null; // No redirect needed
        },
        loading: () => '/splash',
        error: (_, __) => '/error',
      );
    },
    routes: [
      // Splash/Loading route
      GoRoute(
        path: '/splash',
        name: 'splash',
        builder: (context, state) => const LoadingScreen(),
      ),
      
      // Authentication routes
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      
      // Error route
      GoRoute(
        path: '/error',
        name: 'error',
        builder: (context, state) {
          final error = state.extra as String? ?? 'An unexpected error occurred';
          return ErrorScreen(error: error);
        },
      ),
      
      // Main application routes (require authentication)
      GoRoute(
        path: '/decisions',
        name: 'decisions',
        builder: (context, state) => const DecisionListScreen(),
        routes: [
          // Create decision route
          GoRoute(
            path: 'create',
            name: 'create-decision',
            builder: (context, state) => const CreateDecisionScreen(),
          ),
          
          // Settings route
          GoRoute(
            path: 'settings',
            name: 'settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          
          // Decision detail routes
          GoRoute(
            path: ':decisionId',
            name: 'decision-detail',
            builder: (context, state) {
              final decisionId = state.pathParameters['decisionId']!;
              final decision = state.extra as Decision?;
              
              if (decision != null) {
                return DecisionDetailScreen(decision: decision);
              } else {
                // If no decision object passed, we need to load it
                // This would typically involve a loading screen and data fetch
                return DecisionDetailLoadingScreen(decisionId: decisionId);
              }
            },
            routes: [
              // AI insights route
              GoRoute(
                path: 'insights',
                name: 'ai-insights',
                builder: (context, state) {
                  final decision = state.extra as Decision;
                  return AIInsightsScreen(decision: decision);
                },
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => ErrorScreen(
      error: 'Page not found: ${state.matchedLocation}',
    ),
  );
});

/// Extension methods for easier navigation
extension AppRouterExtension on GoRouter {
  /// Navigate to decision list
  void goToDecisions() => go('/decisions');
  
  /// Navigate to create decision
  void goToCreateDecision() => go('/decisions/create');
  
  /// Navigate to decision detail
  void goToDecisionDetail(Decision decision) => go(
    '/decisions/${decision.id}',
    extra: decision,
  );
  
  /// Navigate to AI insights
  void goToAIInsights(Decision decision) => go(
    '/decisions/${decision.id}/insights',
    extra: decision,
  );
  
  /// Navigate to settings
  void goToSettings() => go('/decisions/settings');
  
  /// Navigate to login
  void goToLogin() => go('/login');
}

/// Helper widget for loading decision details when only ID is available
class DecisionDetailLoadingScreen extends ConsumerWidget {
  final String decisionId;
  
  const DecisionDetailLoadingScreen({
    super.key,
    required this.decisionId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // TODO: Implement decision loading by ID
    // For now, show loading screen
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading decision...'),
          ],
        ),
      ),
    );
  }
}