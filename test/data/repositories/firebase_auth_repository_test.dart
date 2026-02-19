/// Unit tests for Firebase Authentication Repository
/// 
/// These tests verify the Firebase Auth repository implementation
/// handles authentication operations correctly and provides proper
/// error handling for various failure scenarios.

import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';

import '../../../lib/data/repositories/firebase_auth_repository.dart';
import '../../../lib/domain/repositories/auth_repository.dart';

// Generate mocks for Firebase Auth classes
@GenerateMocks([FirebaseAuth, User, UserCredential, UserMetadata])
import 'firebase_auth_repository_test.mocks.dart';

void main() {
  group('FirebaseAuthRepository', () {
    late MockFirebaseAuth mockFirebaseAuth;
    late MockUser mockUser;
    late MockUserCredential mockUserCredential;
    late MockUserMetadata mockUserMetadata;
    late FirebaseAuthRepository authRepository;

    setUp(() {
      mockFirebaseAuth = MockFirebaseAuth();
      mockUser = MockUser();
      mockUserCredential = MockUserCredential();
      mockUserMetadata = MockUserMetadata();
      authRepository = FirebaseAuthRepository(firebaseAuth: mockFirebaseAuth);
    });

    group('currentUser', () {
      test('returns null when no user is signed in', () {
        // Arrange
        when(mockFirebaseAuth.currentUser).thenReturn(null);

        // Act
        final result = authRepository.currentUser;

        // Assert
        expect(result, isNull);
      });

      test('returns AuthUser when user is signed in', () {
        // Arrange
        when(mockFirebaseAuth.currentUser).thenReturn(mockUser);
        when(mockUser.uid).thenReturn('test-uid');
        when(mockUser.email).thenReturn('test@example.com');
        when(mockUser.displayName).thenReturn('Test User');
        when(mockUser.metadata).thenReturn(mockUserMetadata);
        when(mockUserMetadata.lastSignInTime).thenReturn(DateTime(2024, 1, 1));

        // Act
        final result = authRepository.currentUser;

        // Assert
        expect(result, isNotNull);
        expect(result!.id, equals('test-uid'));
        expect(result.email, equals('test@example.com'));
        expect(result.displayName, equals('Test User'));
      });
    });

    group('signInWithEmailAndPassword', () {
      test('returns AuthUser on successful sign in', () async {
        // Arrange
        when(mockFirebaseAuth.signInWithEmailAndPassword(
          email: anyNamed('email'),
          password: anyNamed('password'),
        )).thenAnswer((_) async => mockUserCredential);
        when(mockUserCredential.user).thenReturn(mockUser);
        when(mockUser.uid).thenReturn('test-uid');
        when(mockUser.email).thenReturn('test@example.com');
        when(mockUser.displayName).thenReturn('Test User');
        when(mockUser.metadata).thenReturn(mockUserMetadata);
        when(mockUserMetadata.lastSignInTime).thenReturn(DateTime(2024, 1, 1));

        // Act
        final result = await authRepository.signInWithEmailAndPassword(
          email: 'test@example.com',
          password: 'password123',
        );

        // Assert
        expect(result.id, equals('test-uid'));
        expect(result.email, equals('test@example.com'));
        expect(result.displayName, equals('Test User'));
      });

      test('throws AuthException on Firebase auth error', () async {
        // Arrange
        when(mockFirebaseAuth.signInWithEmailAndPassword(
          email: anyNamed('email'),
          password: anyNamed('password'),
        )).thenThrow(FirebaseAuthException(
          code: 'user-not-found',
          message: 'No user found',
        ));

        // Act & Assert
        expect(
          () => authRepository.signInWithEmailAndPassword(
            email: 'test@example.com',
            password: 'password123',
          ),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('No user found with this email address'),
          )),
        );
      });
    });

    group('registerWithEmailAndPassword', () {
      test('returns AuthUser on successful registration', () async {
        // Arrange
        when(mockFirebaseAuth.createUserWithEmailAndPassword(
          email: anyNamed('email'),
          password: anyNamed('password'),
        )).thenAnswer((_) async => mockUserCredential);
        when(mockUserCredential.user).thenReturn(mockUser);
        when(mockFirebaseAuth.currentUser).thenReturn(mockUser);
        when(mockUser.uid).thenReturn('test-uid');
        when(mockUser.email).thenReturn('test@example.com');
        when(mockUser.displayName).thenReturn(null);
        when(mockUser.metadata).thenReturn(mockUserMetadata);
        when(mockUserMetadata.lastSignInTime).thenReturn(DateTime(2024, 1, 1));
        when(mockUser.updateDisplayName(any)).thenAnswer((_) async {});
        when(mockUser.reload()).thenAnswer((_) async {});

        // Act
        final result = await authRepository.registerWithEmailAndPassword(
          email: 'test@example.com',
          password: 'password123',
          displayName: 'Test User',
        );

        // Assert
        expect(result.id, equals('test-uid'));
        expect(result.email, equals('test@example.com'));
        verify(mockUser.updateDisplayName('Test User')).called(1);
        verify(mockUser.reload()).called(1);
      });

      test('throws AuthException on Firebase auth error', () async {
        // Arrange
        when(mockFirebaseAuth.createUserWithEmailAndPassword(
          email: anyNamed('email'),
          password: anyNamed('password'),
        )).thenThrow(FirebaseAuthException(
          code: 'email-already-in-use',
          message: 'Email already in use',
        ));

        // Act & Assert
        expect(
          () => authRepository.registerWithEmailAndPassword(
            email: 'test@example.com',
            password: 'password123',
          ),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('An account already exists with this email address'),
          )),
        );
      });
    });

    group('signOut', () {
      test('calls Firebase signOut successfully', () async {
        // Arrange
        when(mockFirebaseAuth.signOut()).thenAnswer((_) async {});

        // Act
        await authRepository.signOut();

        // Assert
        verify(mockFirebaseAuth.signOut()).called(1);
      });

      test('throws AuthException on Firebase error', () async {
        // Arrange
        when(mockFirebaseAuth.signOut()).thenThrow(FirebaseAuthException(
          code: 'network-request-failed',
          message: 'Network error',
        ));

        // Act & Assert
        expect(
          () => authRepository.signOut(),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Network error'),
          )),
        );
      });
    });
  });
}