// Feature: ai-decision-assistant, Property 18: Login Data Retrieval
import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'package:akilal/domain/repositories/repositories.dart';
import 'dart:math';

/// Mock authentication repository for testing login data retrieval
class MockAuthRepository implements AuthRepository {
  AuthUser? _currentUser;
  final Map<String, AuthUser> _users = {};
  final Map<String, String> _passwords = {};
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
    _passwords[email] = password;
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
    
    if (_passwords[email] != password) {
      throw const AuthException('Invalid password');
    }
    
    // Update last login time
    final updatedUser = AuthUser(
      id: user.id,
      email: user.email,
      displayName: user.displayName,
      lastLoginAt: DateTime.now(),
    );
    
    _users[email] = updatedUser;
    _currentUser = updatedUser;
    _isAuthenticated = true;
    
    return updatedUser;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _isAuthenticated = false;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    if (!_users.containsKey(email)) {
      throw const AuthException('User not found');
    }
  }

  @override
  Future<void> updateProfile({String? displayName}) async {
    if (_currentUser == null) {
      throw const AuthException('No authenticated user');
    }
    
    final updatedUser = AuthUser(
      id: _currentUser!.id,
      email: _currentUser!.email,
      displayName: displayName ?? _currentUser!.displayName,
      lastLoginAt: _currentUser!.lastLoginAt,
    );
    
    _users[_currentUser!.email] = updatedUser;
    _currentUser = updatedUser;
  }

  @override
  Future<void> deleteAccount() async {
    if (_currentUser == null) {
      throw const AuthException('No authenticated user');
    }
    _users.remove(_currentUser!.email);
    _passwords.remove(_currentUser!.email);
    _currentUser = null;
    _isAuthenticated = false;
  }

  @override
  Future<void> refreshToken() async {
    if (_currentUser == null) {
      throw const AuthException('No authenticated user');
    }
    // Mock token refresh - update last login time
    final updatedUser = AuthUser(
      id: _currentUser!.id,
      email: _currentUser!.email,
      displayName: _currentUser!.displayName,
      lastLoginAt: DateTime.now(),
    );
    
    _users[_currentUser!.email] = updatedUser;
    _currentUser = updatedUser;
  }

  // Helper methods for testing
  void clear() {
    _users.clear();
    _passwords.clear();
    _currentUser = null;
    _isAuthenticated = false;
  }

  bool get isAuthenticated => _isAuthenticated;
  
  Map<String, AuthUser> get allUsers => Map.from(_users);
}

/// Mock decision repository that persists data across login sessions
class MockPersistentDecisionRepository implements DecisionRepository {
  final Map<String, Decision> _decisions = {};
  final MockAuthRepository _authRepository;
  int _idCounter = 1;

  MockPersistentDecisionRepository(this._authRepository);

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
    final now = DateTime.now();
    final storedDecision = decision.copyWith(
      id: id,
      createdAt: now,
      updatedAt: now,
    );
    _decisions[id] = storedDecision;
    return storedDecision;
  }

  @override
  Future<List<Decision>> getUserDecisions(String userId) async {
    _requireUserAccess(userId);
    
    // Return all decisions for the user, sorted by creation date
    final userDecisions = _decisions.values
        .where((d) => d.userId == userId)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    
    return userDecisions;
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
    
    final updatedDecision = decision.copyWith(updatedAt: DateTime.now());
    _decisions[decision.id] = updatedDecision;
    return updatedDecision;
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
    
    try {
      _requireUserAccess(decision.userId);
      return true;
    } catch (e) {
      return false;
    }
  }

  // Helper methods for testing
  void clear() {
    _decisions.clear();
    _idCounter = 1;
  }

  Map<String, Decision> getAllDecisions() => Map.from(_decisions);
  
  int get totalDecisionCount => _decisions.length;
}

void main() {
  group('Property 18: Login Data Retrieval', () {
    late MockAuthRepository authRepository;
    late MockPersistentDecisionRepository decisionRepository;
    final random = Random();

    setUp(() {
      authRepository = MockAuthRepository();
      decisionRepository = MockPersistentDecisionRepository(authRepository);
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
        'Choose restaurant for dinner',
        'Pick exercise routine',
        'Select learning platform',
        'Decide on budget allocation',
      ];
      return titles[random.nextInt(titles.length)];
    }

    /// Generates a unique email address
    String generateUniqueEmail(int index) {
      return 'user$index@example.com';
    }

    String _getRandomFactorDescription() {
      final descriptions = [
        'Cost consideration',
        'Time investment',
        'Quality factor',
        'Risk assessment',
        'Future potential',
        'Ease of implementation',
        'User satisfaction',
        'Maintenance requirements',
      ];
      return descriptions[random.nextInt(descriptions.length)];
    }

    String _getRandomOptionTitle() {
      final titles = [
        'Budget option',
        'Premium choice',
        'Standard solution',
        'Advanced approach',
        'Simple alternative',
        'Comprehensive package',
      ];
      return titles[random.nextInt(titles.length)];
    }

    /// Creates a complete decision with random data
    Decision createRandomDecision(String userId) {
      final now = DateTime.now();
      
      // Create factors with random weights and impacts
      final numFactors = 2 + random.nextInt(4); // 2-5 factors
      final factors = List.generate(numFactors, (i) => Factor(
        id: 'factor_${userId}_${random.nextInt(10000)}_$i',
        description: 'Factor $i: ${_getRandomFactorDescription()}',
        weight: 1 + random.nextInt(5), // 1-5
        impact: random.nextBool() ? 1 : -1, // +1 or -1
      ));

      // Create options with random factor assignments
      final numOptions = 2 + random.nextInt(3); // 2-4 options
      final options = List.generate(numOptions, (i) {
        // Each option gets a random subset of factors
        final optionFactors = factors.where((_) => random.nextBool()).toList();
        if (optionFactors.isEmpty) {
          optionFactors.add(factors.first); // Ensure at least one factor
        }
        
        return Option(
          id: 'option_${userId}_${random.nextInt(10000)}_$i',
          title: 'Option $i: ${_getRandomOptionTitle()}',
          factors: optionFactors,
        );
      });

      return Decision(
        id: '',
        title: '${generateValidTitle()} - ${random.nextInt(1000)}',
        userId: userId,
        options: options,
        createdAt: now.subtract(Duration(days: random.nextInt(30))),
        updatedAt: now,
      );
    }

    /// Validates that two decisions are identical in content
    void validateDecisionIntegrity(Decision original, Decision retrieved, String context) {
      expect(retrieved.id, equals(original.id), reason: '$context: Decision ID should match');
      expect(retrieved.title, equals(original.title), reason: '$context: Decision title should match');
      expect(retrieved.userId, equals(original.userId), reason: '$context: User ID should match');
      expect(retrieved.createdAt, equals(original.createdAt), reason: '$context: Creation date should match');
      expect(retrieved.options.length, equals(original.options.length), reason: '$context: Option count should match');
      
      for (int i = 0; i < original.options.length; i++) {
        final originalOption = original.options[i];
        final retrievedOption = retrieved.options[i];
        
        expect(retrievedOption.id, equals(originalOption.id), reason: '$context: Option $i ID should match');
        expect(retrievedOption.title, equals(originalOption.title), reason: '$context: Option $i title should match');
        expect(retrievedOption.factors.length, equals(originalOption.factors.length), reason: '$context: Option $i factor count should match');
        
        for (int j = 0; j < originalOption.factors.length; j++) {
          final originalFactor = originalOption.factors[j];
          final retrievedFactor = retrievedOption.factors[j];
          
          expect(retrievedFactor.id, equals(originalFactor.id), reason: '$context: Factor $j ID should match');
          expect(retrievedFactor.description, equals(originalFactor.description), reason: '$context: Factor $j description should match');
          expect(retrievedFactor.weight, equals(originalFactor.weight), reason: '$context: Factor $j weight should match');
          expect(retrievedFactor.impact, equals(originalFactor.impact), reason: '$context: Factor $j impact should match');
        }
      }
    }

    test('Property: Login retrieves all previously created decisions with complete data integrity', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        authRepository.clear();
        decisionRepository.clear();
        
        final userEmail = generateUniqueEmail(i);
        final password = 'password123';
        
        // Register user and create initial decisions
        final user = await authRepository.registerWithEmailAndPassword(
          email: userEmail,
          password: password,
          displayName: 'Test User $i',
        );
        
        // Create random number of decisions (1-5)
        final numDecisions = 1 + random.nextInt(5);
        final originalDecisions = <Decision>[];
        
        for (int j = 0; j < numDecisions; j++) {
          final decision = createRandomDecision(user.id);
          final createdDecision = await decisionRepository.createDecision(decision);
          originalDecisions.add(createdDecision);
          
          // Add some delay to ensure different timestamps
          await Future.delayed(const Duration(milliseconds: 1));
        }
        
        // Sign out the user
        await authRepository.signOut();
        expect(authRepository.currentUser, isNull, reason: 'User should be signed out');
        
        // Verify that data access is blocked when not authenticated
        expect(
          () => decisionRepository.getUserDecisions(user.id),
          throwsA(isA<AuthException>()),
          reason: 'Should not be able to access decisions when not authenticated',
        );
        
        // Sign back in
        final signedInUser = await authRepository.signInWithEmailAndPassword(
          email: userEmail,
          password: password,
        );
        
        expect(signedInUser.id, equals(user.id), reason: 'Signed in user should have same ID');
        expect(signedInUser.email, equals(user.email), reason: 'Signed in user should have same email');
        expect(authRepository.currentUser, isNotNull, reason: 'User should be authenticated after sign in');
        
        // Property: All previously created decisions should be retrievable
        final retrievedDecisions = await decisionRepository.getUserDecisions(user.id);
        expect(retrievedDecisions.length, equals(originalDecisions.length),
            reason: 'Should retrieve all previously created decisions');
        
        // Property: Retrieved decisions should have complete data integrity
        for (int j = 0; j < originalDecisions.length; j++) {
          final originalDecision = originalDecisions[j];
          final retrievedDecision = retrievedDecisions.firstWhere(
            (d) => d.id == originalDecision.id,
            orElse: () => throw StateError('Decision ${originalDecision.id} not found in retrieved list'),
          );
          
          validateDecisionIntegrity(originalDecision, retrievedDecision, 'Iteration $i, Decision $j');
        }
        
        // Property: Decision order should be preserved (by creation date)
        for (int j = 1; j < retrievedDecisions.length; j++) {
          expect(
            retrievedDecisions[j].createdAt.isAfter(retrievedDecisions[j - 1].createdAt) ||
            retrievedDecisions[j].createdAt.isAtSameMomentAs(retrievedDecisions[j - 1].createdAt),
            isTrue,
            reason: 'Decisions should be ordered by creation date',
          );
        }
        
        // Property: Individual decision retrieval should also work
        for (final originalDecision in originalDecisions) {
          final individualDecision = await decisionRepository.getDecision(originalDecision.id);
          validateDecisionIntegrity(originalDecision, individualDecision, 'Individual retrieval for ${originalDecision.id}');
        }
        
        // Property: Decision existence checks should work correctly
        for (final originalDecision in originalDecisions) {
          final exists = await decisionRepository.decisionExists(originalDecision.id);
          expect(exists, isTrue, reason: 'Decision ${originalDecision.id} should exist');
        }
        
        // Property: Watch functionality should work for existing decisions
        for (final originalDecision in originalDecisions) {
          final watchStream = decisionRepository.watchDecision(originalDecision.id);
          final watchedDecision = await watchStream.first;
          validateDecisionIntegrity(originalDecision, watchedDecision, 'Watch stream for ${originalDecision.id}');
        }
      }
    });

    test('Property: Login data retrieval works across multiple login sessions', () async {
      // Test with 50 iterations (fewer due to complexity)
      for (int i = 0; i < 50; i++) {
        authRepository.clear();
        decisionRepository.clear();
        
        final userEmail = generateUniqueEmail(i);
        final password = 'password123';
        
        // Register user
        final user = await authRepository.registerWithEmailAndPassword(
          email: userEmail,
          password: password,
          displayName: 'Multi-session User $i',
        );
        
        final allCreatedDecisions = <Decision>[];
        
        // Simulate multiple login sessions with decision creation
        final numSessions = 2 + random.nextInt(3); // 2-4 sessions
        
        for (int session = 0; session < numSessions; session++) {
          // If not first session, sign out and sign back in
          if (session > 0) {
            await authRepository.signOut();
            await authRepository.signInWithEmailAndPassword(
              email: userEmail,
              password: password,
            );
          }
          
          // Create decisions in this session
          final decisionsInSession = 1 + random.nextInt(3); // 1-3 decisions per session
          
          for (int j = 0; j < decisionsInSession; j++) {
            final decision = createRandomDecision(user.id);
            final createdDecision = await decisionRepository.createDecision(decision);
            allCreatedDecisions.add(createdDecision);
            
            await Future.delayed(const Duration(milliseconds: 1));
          }
          
          // Property: Should be able to retrieve all decisions created so far
          final currentDecisions = await decisionRepository.getUserDecisions(user.id);
          expect(currentDecisions.length, equals(allCreatedDecisions.length),
              reason: 'Session $session should see all decisions created so far');
          
          // Verify data integrity for all decisions
          for (final originalDecision in allCreatedDecisions) {
            final retrievedDecision = currentDecisions.firstWhere(
              (d) => d.id == originalDecision.id,
              orElse: () => throw StateError('Decision ${originalDecision.id} not found'),
            );
            validateDecisionIntegrity(originalDecision, retrievedDecision, 'Session $session, Decision ${originalDecision.id}');
          }
        }
        
        // Final sign out and sign in to test complete data persistence
        await authRepository.signOut();
        await authRepository.signInWithEmailAndPassword(
          email: userEmail,
          password: password,
        );
        
        // Property: Final login should retrieve all decisions from all sessions
        final finalDecisions = await decisionRepository.getUserDecisions(user.id);
        expect(finalDecisions.length, equals(allCreatedDecisions.length),
            reason: 'Final login should retrieve all decisions from all sessions');
        
        for (final originalDecision in allCreatedDecisions) {
          final retrievedDecision = finalDecisions.firstWhere(
            (d) => d.id == originalDecision.id,
            orElse: () => throw StateError('Decision ${originalDecision.id} not found in final retrieval'),
          );
          validateDecisionIntegrity(originalDecision, retrievedDecision, 'Final retrieval for ${originalDecision.id}');
        }
      }
    });

    test('Property: Login data retrieval maintains data integrity after updates', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        authRepository.clear();
        decisionRepository.clear();
        
        final userEmail = generateUniqueEmail(i);
        final password = 'password123';
        
        // Register user and create initial decision
        final user = await authRepository.registerWithEmailAndPassword(
          email: userEmail,
          password: password,
          displayName: 'Update Test User $i',
        );
        
        final originalDecision = createRandomDecision(user.id);
        final createdDecision = await decisionRepository.createDecision(originalDecision);
        
        // Update the decision multiple times
        final numUpdates = 1 + random.nextInt(3); // 1-3 updates
        Decision currentDecision = createdDecision;
        
        for (int update = 0; update < numUpdates; update++) {
          // Modify the decision
          final updatedTitle = '${currentDecision.title} - Updated $update';
          final updatedDecision = currentDecision.copyWith(title: updatedTitle);
          
          currentDecision = await decisionRepository.updateDecision(updatedDecision);
          
          await Future.delayed(const Duration(milliseconds: 1));
        }
        
        // Sign out and sign back in
        await authRepository.signOut();
        await authRepository.signInWithEmailAndPassword(
          email: userEmail,
          password: password,
        );
        
        // Property: Login should retrieve the most recent version of updated decisions
        final retrievedDecisions = await decisionRepository.getUserDecisions(user.id);
        expect(retrievedDecisions.length, equals(1), reason: 'Should retrieve exactly one decision');
        
        final retrievedDecision = retrievedDecisions.first;
        expect(retrievedDecision.id, equals(currentDecision.id), reason: 'Decision ID should match');
        expect(retrievedDecision.title, equals(currentDecision.title), reason: 'Should retrieve updated title');
        expect(retrievedDecision.updatedAt, equals(currentDecision.updatedAt), reason: 'Should have latest update timestamp');
        
        // Property: Original creation timestamp should be preserved
        expect(retrievedDecision.createdAt, equals(createdDecision.createdAt), reason: 'Creation timestamp should be preserved');
        
        // Property: All other data should remain intact
        expect(retrievedDecision.userId, equals(currentDecision.userId), reason: 'User ID should be preserved');
        expect(retrievedDecision.options.length, equals(currentDecision.options.length), reason: 'Options should be preserved');
        
        for (int j = 0; j < currentDecision.options.length; j++) {
          final originalOption = currentDecision.options[j];
          final retrievedOption = retrievedDecision.options[j];
          
          expect(retrievedOption.id, equals(originalOption.id), reason: 'Option ID should be preserved');
          expect(retrievedOption.title, equals(originalOption.title), reason: 'Option title should be preserved');
          expect(retrievedOption.factors.length, equals(originalOption.factors.length), reason: 'Factor count should be preserved');
        }
      }
    });

    test('Property: Login data retrieval handles empty decision lists correctly', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        authRepository.clear();
        decisionRepository.clear();
        
        final userEmail = generateUniqueEmail(i);
        final password = 'password123';
        
        // Register user without creating any decisions
        final user = await authRepository.registerWithEmailAndPassword(
          email: userEmail,
          password: password,
          displayName: 'Empty List User $i',
        );
        
        // Verify empty list initially
        final initialDecisions = await decisionRepository.getUserDecisions(user.id);
        expect(initialDecisions, isEmpty, reason: 'New user should have empty decision list');
        
        // Sign out and sign back in
        await authRepository.signOut();
        await authRepository.signInWithEmailAndPassword(
          email: userEmail,
          password: password,
        );
        
        // Property: Login should still return empty list for users with no decisions
        final retrievedDecisions = await decisionRepository.getUserDecisions(user.id);
        expect(retrievedDecisions, isEmpty, reason: 'User with no decisions should still have empty list after login');
        expect(retrievedDecisions, isA<List<Decision>>(), reason: 'Should return a valid List<Decision> even when empty');
        
        // Property: Other operations should work correctly with empty state
        expect(
          () => decisionRepository.getDecision('nonexistent_id'),
          throwsA(isA<StateError>()),
          reason: 'Getting nonexistent decision should throw StateError',
        );
        
        final exists = await decisionRepository.decisionExists('nonexistent_id');
        expect(exists, isFalse, reason: 'Nonexistent decision should not exist');
        
        // Create a decision after login to verify system still works
        final decision = createRandomDecision(user.id);
        final createdDecision = await decisionRepository.createDecision(decision);
        
        final updatedDecisions = await decisionRepository.getUserDecisions(user.id);
        expect(updatedDecisions.length, equals(1), reason: 'Should have one decision after creation');
        expect(updatedDecisions.first.id, equals(createdDecision.id), reason: 'Should retrieve the created decision');
      }
    });

    test('Property: Login data retrieval is consistent across concurrent operations', () async {
      // Test with 50 iterations (fewer due to complexity)
      for (int i = 0; i < 50; i++) {
        authRepository.clear();
        decisionRepository.clear();
        
        final userEmail = generateUniqueEmail(i);
        final password = 'password123';
        
        // Register user
        final user = await authRepository.registerWithEmailAndPassword(
          email: userEmail,
          password: password,
          displayName: 'Concurrent Test User $i',
        );
        
        // Create initial decisions
        final numInitialDecisions = 2 + random.nextInt(3); // 2-4 decisions
        final initialDecisions = <Decision>[];
        
        for (int j = 0; j < numInitialDecisions; j++) {
          final decision = createRandomDecision(user.id);
          final createdDecision = await decisionRepository.createDecision(decision);
          initialDecisions.add(createdDecision);
        }
        
        // Sign out
        await authRepository.signOut();
        
        // Simulate concurrent login and data retrieval operations
        final futures = <Future>[];
        final results = <List<Decision>>[];
        
        // Create multiple concurrent login and retrieval operations
        for (int concurrent = 0; concurrent < 3; concurrent++) {
          futures.add(
            authRepository.signInWithEmailAndPassword(
              email: userEmail,
              password: password,
            ).then((_) async {
              final decisions = await decisionRepository.getUserDecisions(user.id);
              results.add(decisions);
              await authRepository.signOut();
            }),
          );
        }
        
        // Wait for all concurrent operations to complete
        await Future.wait(futures);
        
        // Property: All concurrent retrievals should return the same data
        expect(results.length, equals(3), reason: 'Should have results from all concurrent operations');
        
        for (int r = 0; r < results.length; r++) {
          final result = results[r];
          expect(result.length, equals(initialDecisions.length),
              reason: 'Concurrent operation $r should retrieve all decisions');
          
          for (final originalDecision in initialDecisions) {
            final retrievedDecision = result.firstWhere(
              (d) => d.id == originalDecision.id,
              orElse: () => throw StateError('Decision ${originalDecision.id} not found in concurrent result $r'),
            );
            validateDecisionIntegrity(originalDecision, retrievedDecision, 'Concurrent operation $r');
          }
        }
        
        // Property: All results should be identical
        for (int r = 1; r < results.length; r++) {
          expect(results[r].length, equals(results[0].length),
              reason: 'All concurrent results should have same length');
          
          for (int d = 0; d < results[0].length; d++) {
            expect(results[r][d].id, equals(results[0][d].id),
                reason: 'Decision IDs should match across concurrent results');
            expect(results[r][d].title, equals(results[0][d].title),
                reason: 'Decision titles should match across concurrent results');
          }
        }
      }
    });
  });
}