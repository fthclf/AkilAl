/// Authentication providers for state management
/// 
/// This file contains Riverpod providers for authentication state management,
/// including auth repository, current user state, and authentication actions.
/// It implements automatic login state persistence and proper cleanup on logout.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/repositories.dart';
import '../../domain/repositories/repositories.dart';
import '../../core/logging/app_logger.dart';

/// Provider for the authentication repository implementation
/// 
/// This provider creates and manages the Firebase Auth repository instance
/// that handles all authentication operations.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository();
});

/// Provider for the current authentication state
/// 
/// This provider streams the current authentication state and automatically
/// updates when the user signs in or out. It returns null when no user
/// is authenticated and AuthUser when authenticated.
final authStateProvider = StreamProvider<AuthUser?>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.authStateChanges;
});

/// Provider for the current authenticated user
/// 
/// This provider returns the currently authenticated user or null if
/// no user is signed in. It's a synchronous alternative to authStateProvider
/// for cases where you need immediate access to the current user.
final currentUserProvider = Provider<AuthUser?>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return authRepository.currentUser;
});

/// Provider for authentication actions
/// 
/// This provider exposes authentication methods like sign in, sign out,
/// register, etc. It handles proper state management and error handling.
final authActionsProvider = Provider<AuthActions>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  return AuthActions(authRepository, ref);
});

/// Authentication actions class
/// 
/// This class wraps authentication operations and provides proper error
/// handling and state management integration with Riverpod.
class AuthActions {
  final AuthRepository _authRepository;
  final Ref _ref;
  
  AuthActions(this._authRepository, this._ref);
  
  /// Sign in with email and password
  /// 
  /// Returns the authenticated user on success
  /// Throws AuthException on failure
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    AppLogger.auth('Attempting sign in', data: {'email': email});
    
    try {
      final user = await _authRepository.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      AppLogger.auth('Sign in successful', data: {'userId': user.id});
      
      // Invalidate providers to refresh state
      _ref.invalidate(authStateProvider);
      _ref.invalidate(currentUserProvider);
      
      return user;
    } catch (e, stackTrace) {
      AppLogger.auth(
        'Sign in failed',
        level: LogLevel.error,
        data: {'email': email, 'error': e.toString()},
      );
      rethrow;
    }
  }
  
  /// Register a new user with email and password
  /// 
  /// Returns the created user on success
  /// Throws AuthException on failure
  Future<AuthUser> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    AppLogger.auth('Attempting registration', data: {'email': email});
    
    try {
      final user = await _authRepository.registerWithEmailAndPassword(
        email: email,
        password: password,
        displayName: displayName,
      );
      
      AppLogger.auth('Registration successful', data: {'userId': user.id});
      
      // Invalidate providers to refresh state
      _ref.invalidate(authStateProvider);
      _ref.invalidate(currentUserProvider);
      
      return user;
    } catch (e, stackTrace) {
      AppLogger.auth(
        'Registration failed',
        level: LogLevel.error,
        data: {'email': email, 'error': e.toString()},
      );
      rethrow;
    }
  }
  
  /// Sign out the current user
  /// 
  /// Performs proper cleanup of user data and state
  /// Throws AuthException on failure
  Future<void> signOut() async {
    AppLogger.auth('Attempting sign out');
    
    try {
      await _authRepository.signOut();
      
      AppLogger.auth('Sign out successful');
      
      // Invalidate all user-related providers for cleanup
      _ref.invalidate(authStateProvider);
      _ref.invalidate(currentUserProvider);
      
      // TODO: Add cleanup for user-specific data providers when implemented
      // This should include decision lists, AI suggestions, etc.
      
    } catch (e, stackTrace) {
      AppLogger.auth(
        'Sign out failed',
        level: LogLevel.error,
        data: {'error': e.toString()},
      );
      rethrow;
    }
  }
  
  /// Send password reset email
  /// 
  /// Throws AuthException on failure
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _authRepository.sendPasswordResetEmail(email);
    } catch (e) {
      rethrow;
    }
  }
  
  /// Update user profile information
  /// 
  /// Throws AuthException on failure
  Future<void> updateProfile({String? displayName}) async {
    try {
      await _authRepository.updateProfile(displayName: displayName);
      
      // Invalidate providers to refresh user data
      _ref.invalidate(authStateProvider);
      _ref.invalidate(currentUserProvider);
    } catch (e) {
      rethrow;
    }
  }
  
  /// Delete the current user account
  /// 
  /// Performs complete cleanup of user data
  /// Throws AuthException on failure
  Future<void> deleteAccount() async {
    try {
      await _authRepository.deleteAccount();
      
      // Invalidate all providers for complete cleanup
      _ref.invalidate(authStateProvider);
      _ref.invalidate(currentUserProvider);
      
      // TODO: Add cleanup for user-specific data when implemented
      
    } catch (e) {
      rethrow;
    }
  }
  
  /// Refresh the current user's authentication token
  /// 
  /// Throws AuthException on failure
  Future<void> refreshToken() async {
    try {
      await _authRepository.refreshToken();
    } catch (e) {
      rethrow;
    }
  }
}

/// Provider for checking if user is authenticated
/// 
/// This is a convenience provider that returns true if a user is signed in
/// and false otherwise. Useful for conditional UI rendering.
final isAuthenticatedProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (user) => user != null,
    loading: () => false,
    error: (_, __) => false,
  );
});

/// Provider for user ID
/// 
/// This provider returns the current user's ID or null if not authenticated.
/// Useful for operations that need the user ID without the full user object.
final userIdProvider = Provider<String?>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.id;
});