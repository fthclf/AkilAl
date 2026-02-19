// Feature: ai-decision-assistant, Property 5: Data Persistence Consistency
import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'package:akilal/domain/repositories/repositories.dart';
import 'dart:math';

/// Mock repository for testing data persistence consistency
class MockDecisionRepository implements DecisionRepository {
  final Map<String, Decision> _decisions = {};
  int _idCounter = 1;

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
    if (!_decisions.containsKey(decision.id)) {
      throw StateError('Decision not found for update');
    }
    _decisions[decision.id] = decision;
    return decision;
  }

  @override
  Future<void> deleteDecision(String decisionId) async {
    if (!_decisions.containsKey(decisionId)) {
      throw StateError('Decision not found for deletion');
    }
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
    final decision = _decisions[decisionId];
    if (decision == null) {
      return Stream.error(StateError('Decision not found'));
    }
    return Stream.value(decision);
  }

  @override
  Future<bool> decisionExists(String decisionId) async {
    return _decisions.containsKey(decisionId);
  }

  // Helper method to clear data between tests
  void clear() {
    _decisions.clear();
    _idCounter = 1;
  }
}

void main() {
  group('Property 5: Data Persistence Consistency', () {
    late MockDecisionRepository repository;
    final random = Random();

    setUp(() {
      repository = MockDecisionRepository();
    });

    /// Generates a valid decision title
    String generateValidTitle() {
      final titles = [
        'Choose a career path',
        'Select vacation destination',
        'Pick investment strategy',
        'Decide on housing option',
      ];
      return titles[random.nextInt(titles.length)];
    }

    /// Generates a valid user ID
    String generateValidUserId() {
      return 'user_${random.nextInt(10000)}';
    }

    /// Creates a complete decision with options and factors
    Decision createCompleteDecision(String userId) {
      final now = DateTime.now();
      
      // Create factors
      final factors = List.generate(2 + random.nextInt(3), (i) => Factor(
        id: 'factor_${userId}_$i',
        description: 'Factor $i description',
        weight: 1 + random.nextInt(5),
        impact: random.nextBool() ? 1 : -1,
      ));

      // Create options
      final options = List.generate(2 + random.nextInt(3), (i) => Option(
        id: 'option_${userId}_$i',
        title: 'Option $i',
        factors: factors.take(1 + random.nextInt(factors.length)).toList(),
      ));

      return Decision(
        id: '',
        title: generateValidTitle(),
        userId: userId,
        options: options,
        createdAt: now,
        updatedAt: now,
      );
    }

    test('Property: Decision changes are immediately persisted and retrievable', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        repository.clear(); // Clear data between iterations
        
        final userId = generateValidUserId();
        final originalDecision = createCompleteDecision(userId);

        // Create decision
        final createdDecision = await repository.createDecision(originalDecision);
        
        // Property: Created decision should be immediately retrievable
        final retrievedAfterCreate = await repository.getDecision(createdDecision.id);
        expect(retrievedAfterCreate, equals(createdDecision),
            reason: 'Decision should be immediately retrievable after creation');

        // Modify the decision (add option)
        final newOption = Option(
          id: 'new_option_$i',
          title: 'New Option $i',
          factors: [Factor(
            id: 'new_factor_$i',
            description: 'New factor description',
            weight: 3,
            impact: 1,
          )],
        );

        final updatedDecision = createdDecision.addOption(newOption).copyWith(
          updatedAt: DateTime.now(),
        );

        // Update decision
        final persistedUpdate = await repository.updateDecision(updatedDecision);
        
        // Property: Updated decision should be immediately retrievable
        final retrievedAfterUpdate = await repository.getDecision(createdDecision.id);
        expect(retrievedAfterUpdate, equals(persistedUpdate),
            reason: 'Updated decision should be immediately retrievable');
        expect(retrievedAfterUpdate.options.length, equals(createdDecision.options.length + 1),
            reason: 'Updated decision should contain the new option');
        expect(retrievedAfterUpdate.options.any((o) => o.id == newOption.id), isTrue,
            reason: 'Updated decision should contain the added option');

        // Modify option within decision
        final optionToModify = retrievedAfterUpdate.options.first;
        final newFactor = Factor(
          id: 'additional_factor_$i',
          description: 'Additional factor',
          weight: 4,
          impact: -1,
        );
        
        final modifiedOption = optionToModify.addFactor(newFactor);
        final decisionWithModifiedOption = retrievedAfterUpdate.updateOption(
          optionToModify.id,
          modifiedOption,
        );

        // Update with modified option
        final persistedOptionUpdate = await repository.updateDecision(decisionWithModifiedOption);
        
        // Property: Option modifications should be immediately retrievable
        final retrievedAfterOptionUpdate = await repository.getDecision(createdDecision.id);
        expect(retrievedAfterOptionUpdate, equals(persistedOptionUpdate),
            reason: 'Decision with modified option should be immediately retrievable');
        
        final retrievedModifiedOption = retrievedAfterOptionUpdate.options
            .firstWhere((o) => o.id == optionToModify.id);
        expect(retrievedModifiedOption.factors.length, equals(optionToModify.factors.length + 1),
            reason: 'Modified option should contain the new factor');
        expect(retrievedModifiedOption.factors.any((f) => f.id == newFactor.id), isTrue,
            reason: 'Modified option should contain the added factor');
      }
    });

    test('Property: Factor changes are immediately persisted and retrievable', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        repository.clear(); // Clear data between iterations
        
        final userId = generateValidUserId();
        final originalDecision = createCompleteDecision(userId);

        // Create decision
        final createdDecision = await repository.createDecision(originalDecision);
        
        if (createdDecision.options.isNotEmpty && createdDecision.options.first.factors.isNotEmpty) {
          final optionToModify = createdDecision.options.first;
          final factorToModify = optionToModify.factors.first;
          
          // Modify factor properties
          final newWeight = 1 + random.nextInt(5);
          final newImpact = random.nextBool() ? 1 : -1;
          final newDescription = 'Modified factor description $i';
          
          final modifiedFactor = factorToModify.copyWith(
            weight: newWeight,
            impact: newImpact,
            description: newDescription,
          );
          
          final modifiedOption = optionToModify.updateFactor(factorToModify.id, modifiedFactor);
          final modifiedDecision = createdDecision.updateOption(optionToModify.id, modifiedOption);
          
          // Update decision with modified factor
          await repository.updateDecision(modifiedDecision);
          
          // Property: Factor modifications should be immediately retrievable
          final retrievedDecision = await repository.getDecision(createdDecision.id);
          final retrievedOption = retrievedDecision.options
              .firstWhere((o) => o.id == optionToModify.id);
          final retrievedFactor = retrievedOption.factors
              .firstWhere((f) => f.id == factorToModify.id);
          
          expect(retrievedFactor.weight, equals(newWeight),
              reason: 'Modified factor weight should be immediately retrievable');
          expect(retrievedFactor.impact, equals(newImpact),
              reason: 'Modified factor impact should be immediately retrievable');
          expect(retrievedFactor.description, equals(newDescription),
              reason: 'Modified factor description should be immediately retrievable');
          
          // Property: Score should be recalculated and persisted
          final expectedScore = retrievedOption.factors.fold(0, (sum, f) => sum + (f.weight * f.impact));
          expect(retrievedOption.calculatedScore, equals(expectedScore),
              reason: 'Option score should be recalculated after factor modification');
        }
      }
    });

    test('Property: Option changes are immediately persisted and retrievable', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        repository.clear(); // Clear data between iterations
        
        final userId = generateValidUserId();
        final originalDecision = createCompleteDecision(userId);

        // Create decision
        final createdDecision = await repository.createDecision(originalDecision);
        
        if (createdDecision.options.isNotEmpty) {
          final optionToModify = createdDecision.options.first;
          
          // Modify option title
          final newTitle = 'Modified Option Title $i';
          final modifiedOption = optionToModify.copyWith(title: newTitle);
          final modifiedDecision = createdDecision.updateOption(optionToModify.id, modifiedOption);
          
          // Update decision with modified option
          await repository.updateDecision(modifiedDecision);
          
          // Property: Option modifications should be immediately retrievable
          final retrievedDecision = await repository.getDecision(createdDecision.id);
          final retrievedOption = retrievedDecision.options
              .firstWhere((o) => o.id == optionToModify.id);
          
          expect(retrievedOption.title, equals(newTitle),
              reason: 'Modified option title should be immediately retrievable');
          expect(retrievedOption.factors.length, equals(optionToModify.factors.length),
              reason: 'Option factors should be preserved during title modification');
        }

        // Test option removal
        if (createdDecision.options.length > 1) {
          final optionToRemove = createdDecision.options.last;
          final decisionWithRemovedOption = createdDecision.removeOption(optionToRemove.id);
          
          // Update decision with removed option
          await repository.updateDecision(decisionWithRemovedOption);
          
          // Property: Option removal should be immediately retrievable
          final retrievedAfterRemoval = await repository.getDecision(createdDecision.id);
          expect(retrievedAfterRemoval.options.length, equals(createdDecision.options.length - 1),
              reason: 'Option count should decrease after removal');
          expect(retrievedAfterRemoval.options.any((o) => o.id == optionToRemove.id), isFalse,
              reason: 'Removed option should not be retrievable');
        }
      }
    });

    test('Property: Multiple concurrent modifications are handled consistently', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        repository.clear(); // Clear data between iterations
        
        final userId = generateValidUserId();
        final originalDecision = createCompleteDecision(userId);

        // Create decision
        final createdDecision = await repository.createDecision(originalDecision);
        
        // Perform multiple modifications in sequence
        var currentDecision = createdDecision;
        final modifications = <String>[];
        
        // Modification 1: Update title
        final newTitle = 'Updated Title $i';
        currentDecision = currentDecision.updateTitle(newTitle);
        await repository.updateDecision(currentDecision);
        modifications.add('title_update');
        
        // Verify title update
        var retrieved = await repository.getDecision(createdDecision.id);
        expect(retrieved.title, equals(newTitle),
            reason: 'Title update should be immediately retrievable');
        
        // Modification 2: Add option
        final newOption = Option(
          id: 'concurrent_option_$i',
          title: 'Concurrent Option',
          factors: [Factor(
            id: 'concurrent_factor_$i',
            description: 'Concurrent factor',
            weight: 2,
            impact: 1,
          )],
        );
        currentDecision = currentDecision.addOption(newOption);
        await repository.updateDecision(currentDecision);
        modifications.add('option_add');
        
        // Verify option addition
        retrieved = await repository.getDecision(createdDecision.id);
        expect(retrieved.options.any((o) => o.id == newOption.id), isTrue,
            reason: 'Added option should be immediately retrievable');
        
        // Modification 3: Modify existing option
        if (retrieved.options.isNotEmpty) {
          final optionToModify = retrieved.options.first;
          final additionalFactor = Factor(
            id: 'additional_concurrent_factor_$i',
            description: 'Additional concurrent factor',
            weight: 3,
            impact: -1,
          );
          
          final modifiedOption = optionToModify.addFactor(additionalFactor);
          currentDecision = retrieved.updateOption(optionToModify.id, modifiedOption);
          await repository.updateDecision(currentDecision);
          modifications.add('option_modify');
          
          // Verify option modification
          retrieved = await repository.getDecision(createdDecision.id);
          final finalOption = retrieved.options.firstWhere((o) => o.id == optionToModify.id);
          expect(finalOption.factors.any((f) => f.id == additionalFactor.id), isTrue,
              reason: 'Modified option should contain additional factor');
        }
        
        // Property: All modifications should be consistently retrievable
        final finalRetrieved = await repository.getDecision(createdDecision.id);
        expect(finalRetrieved.title, equals(newTitle),
            reason: 'Final retrieved decision should have updated title');
        expect(finalRetrieved.options.any((o) => o.id == newOption.id), isTrue,
            reason: 'Final retrieved decision should have added option');
        
        // Property: Decision should be valid after all modifications
        expect(finalRetrieved.validate(), isNull,
            reason: 'Decision should remain valid after all modifications');
        expect(finalRetrieved.isValid, isTrue,
            reason: 'Decision should be marked as valid after all modifications');
      }
    });

    test('Property: Data integrity is maintained across operations', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        repository.clear(); // Clear data between iterations
        
        final userId = generateValidUserId();
        final originalDecision = createCompleteDecision(userId);

        // Create decision
        final createdDecision = await repository.createDecision(originalDecision);
        
        // Store original data for comparison
        final originalOptionCount = createdDecision.options.length;
        final originalFactorCounts = createdDecision.options.map((o) => o.factors.length).toList();
        final originalScores = createdDecision.options.map((o) => o.calculatedScore).toList();
        
        // Perform a series of operations
        var currentDecision = createdDecision;
        
        // Add and remove option
        final tempOption = Option(
          id: 'temp_option_$i',
          title: 'Temporary Option',
          factors: [],
        );
        
        currentDecision = currentDecision.addOption(tempOption);
        await repository.updateDecision(currentDecision);
        
        // Verify addition
        var retrieved = await repository.getDecision(createdDecision.id);
        expect(retrieved.options.length, equals(originalOptionCount + 1),
            reason: 'Option count should increase after addition');
        
        // Remove the temporary option
        currentDecision = retrieved.removeOption(tempOption.id);
        await repository.updateDecision(currentDecision);
        
        // Verify removal and data integrity
        retrieved = await repository.getDecision(createdDecision.id);
        expect(retrieved.options.length, equals(originalOptionCount),
            reason: 'Option count should return to original after removal');
        
        // Property: Original options should be unchanged
        for (int j = 0; j < originalOptionCount; j++) {
          final originalOption = createdDecision.options[j];
          final retrievedOption = retrieved.options.firstWhere((o) => o.id == originalOption.id);
          
          expect(retrievedOption.title, equals(originalOption.title),
              reason: 'Original option title should be unchanged');
          expect(retrievedOption.factors.length, equals(originalFactorCounts[j]),
              reason: 'Original option factor count should be unchanged');
          expect(retrievedOption.calculatedScore, equals(originalScores[j]),
              reason: 'Original option score should be unchanged');
        }
        
        // Property: Decision metadata should be preserved
        expect(retrieved.id, equals(createdDecision.id),
            reason: 'Decision ID should be preserved');
        expect(retrieved.userId, equals(createdDecision.userId),
            reason: 'User ID should be preserved');
        expect(retrieved.createdAt, equals(createdDecision.createdAt),
            reason: 'Creation timestamp should be preserved');
      }
    });
  });
}