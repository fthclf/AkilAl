// Feature: ai-decision-assistant, Property 3: Decision Retrieval Completeness
import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'package:akilal/domain/usecases/usecases.dart';
import 'package:akilal/domain/repositories/repositories.dart';
import 'dart:math';

/// Mock repository for testing decision retrieval
class MockDecisionRepository implements DecisionRepository {
  final Map<String, Decision> _decisions = {};
  int _idCounter = 1;

  /// Clears all stored decisions (for test isolation)
  void clear() {
    _decisions.clear();
    _idCounter = 1;
  }

  @override
  Future<Decision> createDecision(Decision decision) async {
    final id = 'decision_${_idCounter++}';
    final storedDecision = decision.copyWith(id: id);
    _decisions[id] = storedDecision;
    return storedDecision;
  }

  @override
  Future<List<Decision>> getUserDecisions(String userId) async {
    return _decisions.values.where((d) => d.userId == userId).toList();
  }

  @override
  Future<Decision> updateDecision(Decision decision) async {
    _decisions[decision.id] = decision;
    return decision;
  }

  @override
  Future<void> deleteDecision(String decisionId) async {
    _decisions.remove(decisionId);
  }

  @override
  Future<Decision> getDecision(String decisionId) async {
    final decision = _decisions[decisionId];
    if (decision == null) {
      throw StateError('Decision not found');
    }
    return decision;
  }

  @override
  Stream<Decision> watchDecision(String decisionId) {
    return Stream.value(_decisions[decisionId]!);
  }

  @override
  Future<bool> decisionExists(String decisionId) async {
    return _decisions.containsKey(decisionId);
  }
}

void main() {
  group('Property 3: Decision Retrieval Completeness', () {
    late MockDecisionRepository mockRepository;
    late GetUserDecisionsUseCase getUserDecisionsUseCase;
    final random = Random();

    setUp(() {
      mockRepository = MockDecisionRepository();
      getUserDecisionsUseCase = GetUserDecisionsUseCase(mockRepository);
    });

    /// Generates a valid decision title
    String generateValidTitle() {
      final titles = [
        'Choose a career path',
        'Select vacation destination',
        'Pick investment strategy',
        'Decide on housing option',
        'Choose university program',
        'Select business model',
        'Pick technology stack',
        'Choose marketing approach',
      ];
      return titles[random.nextInt(titles.length)];
    }

    /// Generates a valid user ID
    String generateValidUserId() {
      return 'user_${random.nextInt(10000)}';
    }

    /// Creates a decision with random data
    Future<Decision> createRandomDecision(String userId) async {
      final title = generateValidTitle();
      final now = DateTime.now();
      
      // Create random factors
      final factorCount = 1 + random.nextInt(5);
      final factors = List.generate(factorCount, (i) => Factor(
        id: 'factor_${userId}_$i',
        description: 'Factor $i for $title',
        weight: 1 + random.nextInt(5),
        impact: random.nextBool() ? 1 : -1,
      ));

      // Create random options
      final optionCount = 1 + random.nextInt(4);
      final options = List.generate(optionCount, (i) => Option(
        id: 'option_${userId}_$i',
        title: 'Option $i',
        factors: factors.take(1 + random.nextInt(factors.length)).toList(),
      ));

      final decision = Decision(
        id: '',
        title: title,
        userId: userId,
        options: options,
        createdAt: now,
        updatedAt: now,
      );

      return await mockRepository.createDecision(decision);
    }

    test('Property: All user decisions are retrieved with complete data', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        // Clear repository state for each iteration to ensure test isolation
        mockRepository.clear();
        
        final userId = generateValidUserId();
        final decisionCount = 1 + random.nextInt(10); // 1-10 decisions per user
        final createdDecisions = <Decision>[];

        // Create multiple decisions for the user
        for (int j = 0; j < decisionCount; j++) {
          final decision = await createRandomDecision(userId);
          createdDecisions.add(decision);
        }

        // Retrieve user decisions
        final retrievedDecisions = await getUserDecisionsUseCase.execute(userId);

        // Property: All created decisions should be retrieved
        expect(retrievedDecisions.length, equals(createdDecisions.length),
            reason: 'Should retrieve all $decisionCount decisions for user $userId');

        // Property: All decision data should be complete
        for (final createdDecision in createdDecisions) {
          final retrievedDecision = retrievedDecisions.firstWhere(
            (d) => d.id == createdDecision.id,
            orElse: () => throw StateError('Decision ${createdDecision.id} not found in retrieved list'),
          );

          // Verify complete data integrity
          expect(retrievedDecision.title, equals(createdDecision.title),
              reason: 'Decision title should be preserved');
          expect(retrievedDecision.userId, equals(createdDecision.userId),
              reason: 'User ID should be preserved');
          expect(retrievedDecision.options.length, equals(createdDecision.options.length),
              reason: 'Options count should be preserved');
          expect(retrievedDecision.createdAt, equals(createdDecision.createdAt),
              reason: 'Creation timestamp should be preserved');
          expect(retrievedDecision.updatedAt, equals(createdDecision.updatedAt),
              reason: 'Update timestamp should be preserved');

          // Verify options data
          for (int k = 0; k < createdDecision.options.length; k++) {
            final createdOption = createdDecision.options[k];
            final retrievedOption = retrievedDecision.options[k];

            expect(retrievedOption.id, equals(createdOption.id),
                reason: 'Option ID should be preserved');
            expect(retrievedOption.title, equals(createdOption.title),
                reason: 'Option title should be preserved');
            expect(retrievedOption.factors.length, equals(createdOption.factors.length),
                reason: 'Factor count should be preserved');

            // Verify factors data
            for (int l = 0; l < createdOption.factors.length; l++) {
              final createdFactor = createdOption.factors[l];
              final retrievedFactor = retrievedOption.factors[l];

              expect(retrievedFactor.id, equals(createdFactor.id),
                  reason: 'Factor ID should be preserved');
              expect(retrievedFactor.description, equals(createdFactor.description),
                  reason: 'Factor description should be preserved');
              expect(retrievedFactor.weight, equals(createdFactor.weight),
                  reason: 'Factor weight should be preserved');
              expect(retrievedFactor.impact, equals(createdFactor.impact),
                  reason: 'Factor impact should be preserved');
            }
          }
        }
      }
    });

    test('Property: User data isolation is maintained', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        // Clear repository state for each iteration to ensure test isolation
        mockRepository.clear();
        
        final user1Id = generateValidUserId();
        final user2Id = generateValidUserId();
        
        // Ensure different user IDs
        if (user1Id == user2Id) continue;

        // Create decisions for both users
        final user1DecisionCount = 1 + random.nextInt(5);
        final user2DecisionCount = 1 + random.nextInt(5);

        final user1Decisions = <Decision>[];
        final user2Decisions = <Decision>[];

        for (int j = 0; j < user1DecisionCount; j++) {
          final decision = await createRandomDecision(user1Id);
          user1Decisions.add(decision);
        }

        for (int j = 0; j < user2DecisionCount; j++) {
          final decision = await createRandomDecision(user2Id);
          user2Decisions.add(decision);
        }

        // Retrieve decisions for each user
        final retrievedUser1Decisions = await getUserDecisionsUseCase.execute(user1Id);
        final retrievedUser2Decisions = await getUserDecisionsUseCase.execute(user2Id);

        // Property: Each user should only see their own decisions
        expect(retrievedUser1Decisions.length, equals(user1DecisionCount),
            reason: 'User 1 should only see their own decisions');
        expect(retrievedUser2Decisions.length, equals(user2DecisionCount),
            reason: 'User 2 should only see their own decisions');

        // Property: No cross-user data leakage
        for (final decision in retrievedUser1Decisions) {
          expect(decision.userId, equals(user1Id),
              reason: 'User 1 should only see decisions with their user ID');
        }

        for (final decision in retrievedUser2Decisions) {
          expect(decision.userId, equals(user2Id),
              reason: 'User 2 should only see decisions with their user ID');
        }

        // Property: No decision should appear in both user lists
        final user1DecisionIds = retrievedUser1Decisions.map((d) => d.id).toSet();
        final user2DecisionIds = retrievedUser2Decisions.map((d) => d.id).toSet();
        
        expect(user1DecisionIds.intersection(user2DecisionIds).isEmpty, isTrue,
            reason: 'No decision should appear in both user lists');
      }
    });

    test('Property: Empty result for users with no decisions', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        // Clear repository state for each iteration to ensure test isolation
        mockRepository.clear();
        final userId = generateValidUserId();

        // Don't create any decisions for this user
        final retrievedDecisions = await getUserDecisionsUseCase.execute(userId);

        // Property: Users with no decisions should get empty list
        expect(retrievedDecisions, isEmpty,
            reason: 'User with no decisions should get empty list');
      }
    });

    test('Property: Calculated scores are preserved in retrieved decisions', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        // Clear repository state for each iteration to ensure test isolation
        mockRepository.clear();
        final userId = generateValidUserId();
        final decision = await createRandomDecision(userId);

        // Calculate expected scores
        final expectedScores = decision.options.map((option) => option.calculatedScore).toList();

        // Retrieve the decision
        final retrievedDecisions = await getUserDecisionsUseCase.execute(userId);
        final retrievedDecision = retrievedDecisions.first;

        // Property: Calculated scores should be preserved
        final retrievedScores = retrievedDecision.options.map((option) => option.calculatedScore).toList();
        
        expect(retrievedScores, equals(expectedScores),
            reason: 'Calculated scores should be preserved after retrieval');

        // Property: Score calculation should be consistent
        for (int j = 0; j < retrievedDecision.options.length; j++) {
          final option = retrievedDecision.options[j];
          final expectedScore = option.factors.fold(0, (sum, factor) => sum + (factor.weight * factor.impact));
          
          expect(option.calculatedScore, equals(expectedScore),
              reason: 'Retrieved option score should match calculated score');
        }
      }
    });

    test('Property: Decision ordering is consistent', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        // Clear repository state for each iteration to ensure test isolation
        mockRepository.clear();
        final userId = generateValidUserId();
        final decisionCount = 3 + random.nextInt(5); // 3-7 decisions
        final createdDecisions = <Decision>[];

        // Create decisions with slight time delays to ensure ordering
        for (int j = 0; j < decisionCount; j++) {
          final decision = await createRandomDecision(userId);
          createdDecisions.add(decision);
          // Small delay to ensure different timestamps
          await Future.delayed(Duration(milliseconds: 1));
        }

        // Retrieve decisions multiple times
        final retrieval1 = await getUserDecisionsUseCase.execute(userId);
        final retrieval2 = await getUserDecisionsUseCase.execute(userId);
        final retrieval3 = await getUserDecisionsUseCase.execute(userId);

        // Property: Decision ordering should be consistent across retrievals
        expect(retrieval1.map((d) => d.id).toList(), equals(retrieval2.map((d) => d.id).toList()),
            reason: 'Decision ordering should be consistent between retrievals');
        expect(retrieval2.map((d) => d.id).toList(), equals(retrieval3.map((d) => d.id).toList()),
            reason: 'Decision ordering should be consistent across multiple retrievals');
      }
    });
  });
}