/// Firebase Authentication repository implementation
/// 
/// This class implements the AuthRepository interface using Firebase Auth
/// for user authentication, registration, and session management.
/// It handles Firebase-specific error codes and provides proper error handling.

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/repositories/repositories.dart';

/// Firebase implementation of the AuthRepository interface
class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _firebaseAuth;
  
  FirebaseAuthRepository({FirebaseAuth? firebaseAuth})
      : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;
  
  @override
  Stream<AuthUser?> get authStateChanges {
    return _firebaseAuth.authStateChanges().map(_mapFirebaseUser);
  }
  
  @override
  AuthUser? get currentUser {
    final user = _firebaseAuth.currentUser;
    return _mapFirebaseUser(user);
  }
  
  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Kayıt başarısız: Kullanıcı bilgisi alınamadı');
      }
      
      // Update display name if provided
      if (displayName != null && displayName.isNotEmpty) {
        await user.updateDisplayName(displayName);
        await user.reload();
      }
      
      return _mapFirebaseUser(_firebaseAuth.currentUser)!;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e), code: e.code);
    } catch (e) {
      throw AuthException('Kayıt başarısız: ${e.toString()}');
    }
  }
  
  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Giriş başarısız: Kullanıcı bilgisi alınamadı');
      }
      
      return _mapFirebaseUser(user)!;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e), code: e.code);
    } catch (e) {
      throw AuthException('Giriş başarısız: ${e.toString()}');
    }
  }
  
  @override
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e), code: e.code);
    } catch (e) {
      throw AuthException('Çıkış başarısız: ${e.toString()}');
    }
  }
  
  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e), code: e.code);
    } catch (e) {
      throw AuthException('Şifre sıfırlama başarısız: ${e.toString()}');
    }
  }
  
  @override
  Future<void> updateProfile({String? displayName}) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw const AuthException('Kimlik doğrulanmış kullanıcı bulunamadı');
      }
      
      if (displayName != null) {
        await user.updateDisplayName(displayName);
        await user.reload();
      }
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e), code: e.code);
    } catch (e) {
      throw AuthException('Profil güncelleme başarısız: ${e.toString()}');
    }
  }
  
  @override
  Future<void> deleteAccount() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw const AuthException('Kimlik doğrulanmış kullanıcı bulunamadı');
      }
      
      await user.delete();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e), code: e.code);
    } catch (e) {
      throw AuthException('Hesap silme başarısız: ${e.toString()}');
    }
  }
  
  @override
  Future<void> refreshToken() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw const AuthException('Kimlik doğrulanmış kullanıcı bulunamadı');
      }
      
      await user.getIdToken(true); // Force refresh
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e), code: e.code);
    } catch (e) {
      throw AuthException('Token yenileme başarısız: ${e.toString()}');
    }
  }
  
  /// Maps Firebase User to domain AuthUser
  AuthUser? _mapFirebaseUser(User? firebaseUser) {
    if (firebaseUser == null) return null;
    
    return AuthUser(
      id: firebaseUser.uid,
      email: firebaseUser.email ?? '',
      displayName: firebaseUser.displayName,
      lastLoginAt: firebaseUser.metadata.lastSignInTime,
    );
  }
  
  /// Maps Firebase Auth error codes to user-friendly messages
  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'Bu e-posta adresiyle kayıtlı kullanıcı bulunamadı.';
      case 'wrong-password':
        return 'Hatalı şifre girdiniz.';
      case 'email-already-in-use':
        return 'Bu e-posta adresiyle zaten bir hesap mevcut.';
      case 'weak-password':
        return 'Girdiğiniz şifre çok zayıf.';
      case 'invalid-email':
        return 'E-posta adresi geçerli değil.';
      case 'user-disabled':
        return 'Bu kullanıcı hesabı devre dışı bırakılmış.';
      case 'too-many-requests':
        return 'Çok fazla istek gönderildi. Lütfen daha sonra tekrar deneyin.';
      case 'operation-not-allowed':
        return 'Bu işlem izin verilmiyor.';
      case 'requires-recent-login':
        return 'Bu işlem için yakın zamanda giriş yapmanız gerekiyor. Lütfen tekrar giriş yapın.';
      case 'network-request-failed':
        return 'Ağ hatası. Lütfen bağlantınızı kontrol edip tekrar deneyin.';
      default:
        return e.message ?? 'Bir kimlik doğrulama hatası oluştu.';
    }
  }
}