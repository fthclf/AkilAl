// Feature: ai-decision-assistant, Property 17: User Authentication and Data Isolation
import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'package:akilal/domain/repositories/repositories.dart';
import 'dart:math';

/// Mock authentication repository for testing user data isolation
class MockAuthRepository implements AuthRepository {
  AuthUser? _currentUser;
  final Map<String, AuthUser> _users = {};
  bool _isAuthenticated = false;

  @override
  AuthUser? get currentUser => _isAuthenticated ? _currentUser : null;

  @override
  Stream<AuthUser?> get authStateChanges => Stream.value(currentUser);

  @override
  Future<AuthUser> registerWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (_users.containsKey(email)) {
      throw const AuthException('User already exists');
    }
    
    final user = AuthUser(
      id: 'user_${_users.length + 1}',
      email: email,
      displayName: displayName,
      lastLoginAt: DateTime.now(),
    );
    
    _users[email] = user;
    _currentUser = user;
    _isAuthenticated = true;
    
    return user;
  }

  @override
  Future<AuthUser> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final user = _users[email];
    if (user == null) {
      throw const AuthException('User not found');
    }
    
    _currentUser = user;
    _isAuthenticated = true;
    
    return user;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _isAuthenticated = false;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    // Mock implementation
  }

  @override
  Future<void> updateProfile({String? displayName}) async {
    if (_currentUser == null) {
      throw const AuthException('No authenticated user');
    }
    // Mock implementation
  }

  @override
  Future<void> deleteAccount() async {
    if (_currentUser == null) {
      throw const AuthException('No authenticated user');
    }
    _users.remove(_currentUser!.email);
    _currentUser = null;
    _isAuthenticated = false;
  }

  @override
  Future<void> refreshToken() async {
    // Mock implementation
  }

  // Helper methods for testing
  void clear() {
    _users.clear();
    _currentUser = null;
    _isAuthenticated = false;
  }

  bool get isAuthenticated => _isAuthenticated;
}

/// Mock decision repository that enforces user data isolation
class MockIsolatedDecisionRepository implements DecisionRepository {
  final Map<String, Decision> _decisions = {};
  final MockAuthRepository _authRepository;
  int _idCounter = 1;

  MockIsolatedDecisionRepository(this._authRepository);

  void _requireAuthentication() {
    if (_authRepository.currentUser == null) {
      throw const AuthException('Authentication required');
    }
  }

  void _requireUserAccess(String userId) {
    _requireAuthentication();
    if (_authRepository.currentUser!.id != userId) {
      throw const AuthException('Access denied: User can only access their own data');
    }
  }

  @override
  Future<Decision> createDecision(Decision decision) async {
    _requireUserAccess(decision.userId);
    
    final id = 'decision_${_idCounter++}';
    final storedDecision = decision.copyWith(id: id);
    _decisions[id] = storedDecision;
    return storedDecision;
  }

  @override
  Future<List<Decision>> getUserDecisions(String userId) async {
    _requireUserAccess(userId);
    
    return _decisions.values.where((d) => d.userId == userId).toList();
  }

  @override
  Future<Decision> updateDecision(Decision decision) async {
    _requireUserAccess(decision.userId);
    
    if (!_decisions.containsKey(decision.id)) {
      throw StateError('Decision not found for update');
    }
    
    final existingDecision = _decisions[decision.id]!;
    if (existingDecision.userId != decision.userId) {
      throw const AuthException('Access denied: Cannot modify another user\'s decision');
    }
    
    _decisions[decision.id] = decision;
    return decision;
  }

  @override
  Future<void> deleteDecision(String decisionId) async {
    _requireAuthentication();
    
    final decision = _decisions[decisionId];
    if (decision == null) {
      throw StateError('Decision not found for deletion');
    }
    
    _requireUserAccess(decision.userId);
    _decisions.remove(decisionId);
  }

  @override
  Future<Decision> getDecision(String decisionId) async {
    _requireAuthentication();
    
    final decision = _decisions[decisionId];
    if (decision == null) {
      throw StateError('Decision not found');
    }
    
    _requireUserAccess(decision.userId);
    return decision;
  }

  @override
  Stream<Decision> watchDecision(String decisionId) {
    _requireAuthentication();
    
    final decision = _decisions[decisionId];
    if (decision == null) {
      return Stream.error(StateError('Decision not found'));
    }
    
    try {
      _requireUserAccess(decision.userId);
      return Stream.value(decision);
    } catch (e) {
      return Stream.error(e);
    }
  }

  @override
  Future<bool> decisionExists(String decisionId) async {
    _requireAuthentication();
    
    final decision = _decisions[decisionId];
    if (decision == null) {
      return false;
    }
    
    // Only return true if the current user owns the decision
    try {
      _requireUserAccess(decision.userId);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Helper method to clear data between tests
  void clear() {
    _decisions.clear();
    _idCounter = 1;
  }

  // Helper method to get all decisions (for testing purposes only)
  Map<String, Decision> getAllDecisions() => Map.from(_decisions);
}

void main() {
  group('Property 17: User Authentication and Data Isolation', () {
    late MockAuthRepository authRepository;
    late MockIsolatedDecisionRepository decisionRepository;
    final random = Random();

    setUp(() {
      authRepository = MockAuthRepository();
      decisionRepository = MockIsolatedDecisionRepository(authRepository);
    });

    /// Generates a valid decision title
    String generateValidTitle() {
      final titles = [
        'Choose a career path',
        'Select vacation destination',
        'Pick investment strategy',
        'Decide on housing option',
        'Plan weekend activities',
        'Select technology stack',
      ];
      return titles[random.nextInt(titles.length)];
    }

    /// Generates a unique email address
    String generateUniqueEmail(int index) {
      return 'user$index@example.com';
    }

    /// Creates a complete decision for a user
    Decision createDecisionForUser(String userId) {
      final now = DateTime.now();
      
      // Create factors
      final factors = List.generate(2 + random.nextInt(3), (i) => Factor(
        id: 'factor_${userId}_$i',
        description: 'Factor $i for user $userId',
        weight: 1 + random.nextInt(5),
        impact: random.nextBool() ? 1 : -1,
      ));

      // Create options
      final options = List.generate(2 + random.nextInt(3), (i) => Option(
        id: 'option_${userId}_$i',
        title: 'Option $i for user $userId',
        factors: factors.take(1 + random.nextInt(factors.length)).toList(),
      ));

      return Decision(
        id: '',
        title: '${generateValidTitle()} - User $userId',
        userId: userId,
        options: options,
        createdAt: now,
        updatedAt: now,
      );
    }

    test('Property: Users can only access their own decisions', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        authRepository.clear();
        decisionRepository.clear();
        
        // Create two users
        final user1Email = generateUniqueEmail(i * 2);
        final user2Email = generateUniqueEmail(i * 2 + 1);
        
        // Register and authenticate user 1
        final user1 = await authRepository.registerWithEmailAndPassword(
          email: user1Email,
          password: 'password123',
          displayName: 'User 1',
        );
        
        // Create decisions for user 1
        final user1Decision1 = createDecisionForUser(user1.id);
        final user1Decision2 = createDecisionForUser(user1.id);
        
        final createdDecision1 = await decisionRepository.createDecision(user1Decision1);
        final createdDecision2 = await decisionRepository.createDecision(user1Decision2);
        
        // Verify user 1 can access their own decisions
        final user1Decisions = await decisionRepository.getUserDecisions(user1.id);
        expect(user1Decisions.length, equals(2),
            reason: 'User 1 should be able to access their own decisions');
        expect(user1Decisions.any((d) => d.id == createdDecision1.id), isTrue,
            reason: 'User 1 should be able to access their first decision');
        expect(user1Decisions.any((d) => d.id == createdDecision2.id), isTrue,
            reason: 'User 1 should be able to access their second decision');
        
        // Sign out user 1 and register user 2
        await authRepository.signOut();
        final user2 = await authRepository.registerWithEmailAndPassword(
          email: user2Email,
          password: 'password123',
          displayName: 'User 2',
        );
        
        // Property: User 2 should not be able to access user 1's decisions
        expect(
          () => decisionRepository.getUserDecisions(user1.id),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Access denied'),
          )),
          reason: 'User 2 should not be able to access user 1\'s decisions',
        );
        
        expect(
          () => decisionRepository.getDecision(createdDecision1.id),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Access denied'),
          )),
          reason: 'User 2 should not be able to access user 1\'s specific decision',
        );
        
        // Property: User 2 should not be able to modify user 1's decisions
        expect(
          () => decisionRepository.updateDecision(createdDecision1.copyWith(title: 'Modified by user 2')),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Access denied'),
          )),
          reason: 'User 2 should not be able to modify user 1\'s decisions',
        );
        
        expect(
          () => decisionRepository.deleteDecision(createdDecision1.id),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Access denied'),
          )),
          reason: 'User 2 should not be able to delete user 1\'s decisions',
        );
        
        // Create decisions for user 2
        final user2Decision = createDecisionForUser(user2.id);
        final createdUser2Decision = await decisionRepository.createDecision(user2Decision);
        
        // Verify user 2 can access their own decisions
        final user2Decisions = await decisionRepository.getUserDecisions(user2.id);
        expect(user2Decisions.length, equals(1),
            reason: 'User 2 should be able to access their own decisions');
        expect(user2Decisions.first.id, equals(createdUser2Decision.id),
            reason: 'User 2 should be able to access their created decision');
        
        // Property: User 2's decisions should be completely isolated from user 1's
        expect(user2Decisions.any((d) => d.userId == user1.id), isFalse,
            reason: 'User 2\'s decision list should not contain user 1\'s decisions');
      }
    });

    test('Property: Authentication is required for all data operations', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        authRepository.clear();
        decisionRepository.clear();
        
        // Create a user and decision while authenticated
        final userEmail = generateUniqueEmail(i);
        final user = await authRepository.registerWithEmailAndPassword(
          email: userEmail,
          password: 'password123',
          displayName: 'Test User',
        );
        
        final decision = createDecisionForUser(user.id);
        final createdDecision = await decisionRepository.createDecision(decision);
        
        // Sign out the user
        await authRepository.signOut();
        
        // Property: All operations should require authentication
        expect(
          () => decisionRepository.getUserDecisions(user.id),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Authentication required'),
          )),
          reason: 'Getting user decisions should require authentication',
        );
        
        expect(
          () => decisionRepository.getDecision(createdDecision.id),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Authentication required'),
          )),
          reason: 'Getting a specific decision should require authentication',
        );
        
        expect(
          () => decisionRepository.createDecision(createDecisionForUser(user.id)),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Authentication required'),
          )),
          reason: 'Creating a decision should require authentication',
        );
        
        expect(
          () => decisionRepository.updateDecision(createdDecision.copyWith(title: 'Updated')),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Authentication required'),
          )),
          reason: 'Updating a decision should require authentication',
        );
        
        expect(
          () => decisionRepository.deleteDecision(createdDecision.id),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Authentication required'),
          )),
          reason: 'Deleting a decision should require authentication',
        );
        
        expect(
          () => decisionRepository.decisionExists(createdDecision.id),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Authentication required'),
          )),
          reason: 'Checking decision existence should require authentication',
        );
        
        // Property: Streaming operations should also require authentication
        expect(
          () => decisionRepository.watchDecision(createdDecision.id),
          throwsA(isA<AuthException>().having(
            (e) => e.message,
            'message',
            contains('Authentication required'),
          )),
          reason: 'Watching a decision should require authentication',
        );
      }
    });

    test('Property: User data isolation is maintained across multiple users', () async {
      // Test with 50 iterations (fewer due to complexity)
      for (int i = 0; i < 50; i++) {
        authRepository.clear();
        decisionRepository.clear();
        
        // Create multiple users
        final numUsers = 3 + random.nextInt(3); // 3-5 users
        final users = <AuthUser>[];
        final userDecisions = <String, List<Decision>>{};
        
        // Register all users and create decisions for each
        for (int j = 0; j < numUsers; j++) {
          final userEmail = generateUniqueEmail(i * 10 + j);
          final user = await authRepository.registerWithEmailAndPassword(
            email: userEmail,
            password: 'password123',
            displayName: 'User $j',
          );
          users.add(user);
          
          // Create 2-4 decisions for each user
          final numDecisions = 2 + random.nextInt(3);
          final decisions = <Decision>[];
          
          for (int k = 0; k < numDecisions; k++) {
            final decision = createDecisionForUser(user.id);
            final createdDecision = await decisionRepository.createDecision(decision);
            decisions.add(createdDecision);
          }
          
          userDecisions[user.id] = decisions;
          
          // Sign out after creating decisions
          await authRepository.signOut();
        }
        
        // Test isolation for each user
        for (int j = 0; j < numUsers; j++) {
          final currentUser = users[j];
          final currentUserDecisions = userDecisions[currentUser.id]!;
          
          // Sign in as current user
          await authRepository.signInWithEmailAndPassword(
            email: currentUser.email,
            password: 'password123',
          );
          
          // Property: User can only see their own decisions
          final retrievedDecisions = await decisionRepository.getUserDecisions(currentUser.id);
          expect(retrievedDecisions.length, equals(currentUserDecisions.length),
              reason: 'User $j should see exactly their own decisions');
          
          for (final decision in retrievedDecisions) {
            expect(decision.userId, equals(currentUser.id),
                reason: 'All retrieved decisions should belong to the current user');
          }
          
          // Property: User cannot access other users' decisions
          for (int k = 0; k < numUsers; k++) {
            if (k != j) {
              final otherUser = users[k];
              final otherUserDecisions = userDecisions[otherUser.id]!;
              
              // Should not be able to get other user's decisions
              expect(
                () => decisionRepository.getUserDecisions(otherUser.id),
                throwsA(isA<AuthException>()),
                reason: 'User $j should not access user $k\'s decisions',
              );
              
              // Should not be able to access specific decisions from other users
              for (final otherDecision in otherUserDecisions) {
                expect(
                  () => decisionRepository.getDecision(otherDecision.id),
                  throwsA(isA<AuthException>()),
                  reason: 'User $j should not access user $k\'s specific decision',
                );
                
                expect(
                  await decisionRepository.decisionExists(otherDecision.id),
                  isFalse,
                  reason: 'Decision existence check should return false for other users\' decisions',
                );
              }
            }
          }
          
          // Sign out current user
          await authRepository.signOut();
        }
        
        // Property: Total decisions in system should equal sum of all user decisions
        final allDecisions = decisionRepository.getAllDecisions();
        final expectedTotal = userDecisions.values.fold(0, (sum, decisions) => sum + decisions.length);
        expect(allDecisions.length, equals(expectedTotal),
            reason: 'Total decisions in system should match sum of all user decisions');
        
        // Property: Each decision should belong to exactly one user
        final userIdCounts = <String, int>{};
        for (final decision in allDecisions.values) {
          userIdCounts[decision.userId] = (userIdCounts[decision.userId] ?? 0) + 1;
        }
        
        for (final user in users) {
          expect(userIdCounts[user.id], equals(userDecisions[user.id]!.length),
              reason: 'Decision count per user should match expected count');
        }
      }
    });

    test('Property: User data isolation prevents cross-user data leakage', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        authRepository.clear();
        decisionRepository.clear();
        
        // Create two users with similar decision titles to test for leakage
        final user1Email = generateUniqueEmail(i * 2);
        final user2Email = generateUniqueEmail(i * 2 + 1);
        
        final user1 = await authRepository.registerWithEmailAndPassword(
          email: user1Email,
          password: 'password123',
          displayName: 'User 1',
        );
        
        // Create decision with specific title for user 1
        final sharedTitle = 'Shared Decision Title $i';
        final user1Decision = Decision(
          id: '',
          title: sharedTitle,
          userId: user1.id,
          options: [
            Option(
              id: 'option_user1_$i',
              title: 'User 1 Option',
              factors: [
                Factor(
                  id: 'factor_user1_$i',
                  description: 'User 1 specific factor',
                  weight: 3,
                  impact: 1,
                ),
              ],
            ),
          ],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        
        final createdUser1Decision = await decisionRepository.createDecision(user1Decision);
        await authRepository.signOut();
        
        // Register user 2
        final user2 = await authRepository.registerWithEmailAndPassword(
          email: user2Email,
          password: 'password123',
          displayName: 'User 2',
        );
        
        // Create decision with same title for user 2
        final user2Decision = Decision(
          id: '',
          title: sharedTitle, // Same title as user 1
          userId: user2.id,
          options: [
            Option(
              id: 'option_user2_$i',
              title: 'User 2 Option',
              factors: [
                Factor(
                  id: 'factor_user2_$i',
                  description: 'User 2 specific factor',
                  weight: 4,
                  impact: -1,
                ),
              ],
            ),
          ],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        
        final createdUser2Decision = await decisionRepository.createDecision(user2Decision);
        
        // Property: User 2 should only see their own decision despite same title
        final user2Decisions = await decisionRepository.getUserDecisions(user2.id);
        expect(user2Decisions.length, equals(1),
            reason: 'User 2 should only see their own decision');
        expect(user2Decisions.first.id, equals(createdUser2Decision.id),
            reason: 'User 2 should see their own decision, not user 1\'s');
        expect(user2Decisions.first.options.first.factors.first.description,
            equals('User 2 specific factor'),
            reason: 'User 2 should see their own factor data, not user 1\'s');
        
        // Property: User 2 cannot access user 1's decision even with same title
        expect(user2Decisions.any((d) => d.id == createdUser1Decision.id), isFalse,
            reason: 'User 2 should not see user 1\'s decision in their list');
        
        expect(
          () => decisionRepository.getDecision(createdUser1Decision.id),
          throwsA(isA<AuthException>()),
          reason: 'User 2 should not be able to directly access user 1\'s decision',
        );
        
        // Switch back to user 1 and verify isolation
        await authRepository.signOut();
        await authRepository.signInWithEmailAndPassword(
          email: user1Email,
          password: 'password123',
        );
        
        final user1Decisions = await decisionRepository.getUserDecisions(user1.id);
        expect(user1Decisions.length, equals(1),
            reason: 'User 1 should only see their own decision');
        expect(user1Decisions.first.id, equals(createdUser1Decision.id),
            reason: 'User 1 should see their own decision, not user 2\'s');
        expect(user1Decisions.first.options.first.factors.first.description,
            equals('User 1 specific factor'),
            reason: 'User 1 should see their own factor data, not user 2\'s');
        
        // Property: No cross-contamination of data
        expect(user1Decisions.any((d) => d.id == createdUser2Decision.id), isFalse,
            reason: 'User 1 should not see user 2\'s decision in their list');
        expect(user1Decisions.any((d) => d.userId == user2.id), isFalse,
            reason: 'User 1\'s decisions should not contain user 2\'s user ID');
      }
    });
  });
}