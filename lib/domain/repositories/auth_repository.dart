/// Authentication repository interface for the AI Decision Assistant
/// 
/// This interface defines the contract for authentication operations
/// including user registration, login, logout, and session management.
/// It follows Clean Architecture principles by keeping the domain layer
/// independent of specific authentication implementations.

/// Exception thrown when authentication operations fail
class AuthException implements Exception {
  final String message;
  final String? code;
  
  const AuthException(this.message, {this.code});
  
  @override
  String toString() => 'AuthException: $message${code != null ? ' (code: $code)' : ''}';
}

/// User authentication data
class AuthUser {
  final String id;
  final String email;
  final String? displayName;
  final DateTime? lastLoginAt;
  
  const AuthUser({
    required this.id,
    required this.email,
    this.displayName,
    this.lastLoginAt,
  });
  
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthUser &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          email == other.email &&
          displayName == other.displayName;
  
  @override
  int get hashCode => Object.hash(id, email, displayName);
  
  @override
  String toString() => 'AuthUser(id: $id, email: $email, displayName: $displayName)';
}

/// Abstract repository interface for authentication operations
abstract class AuthRepository {
  /// Stream of current authentication state
  /// Emits null when user is not authenticated, AuthUser when authenticated
  Stream<AuthUser?> get authStateChanges;
  
  /// Get the currently authenticated user
  /// Returns null if no user is authenticated
  AuthUser? get currentUser;
  
  /// Register a new user with email and password
  /// 
  /// Throws [AuthException] if registration fails
  /// Returns the created user data
  Future<AuthUser> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  });
  
  /// Sign in with email and password
  /// 
  /// Throws [AuthException] if sign in fails
  /// Returns the authenticated user data
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  });
  
  /// Sign out the current user
  /// 
  /// Throws [AuthException] if sign out fails
  Future<void> signOut();
  
  /// Send password reset email
  /// 
  /// Throws [AuthException] if operation fails
  Future<void> sendPasswordResetEmail(String email);
  
  /// Update user profile information
  /// 
  /// Throws [AuthException] if update fails
  Future<void> updateProfile({
    String? displayName,
  });
  
  /// Delete the current user account
  /// 
  /// Throws [AuthException] if deletion fails
  Future<void> deleteAccount();
  
  /// Refresh the current user's authentication token
  /// 
  /// Throws [AuthException] if refresh fails
  Future<void> refreshToken();
}