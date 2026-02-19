// Feature: ai-decision-assistant, Property 4: Option Management
import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'dart:math';

void main() {
  group('Property 4: Option Management', () {
    final random = Random();

    /// Generates a valid option title
    String generateValidTitle() {
      final titles = [
        'Option A',
        'Choice 1',
        'Alternative Alpha',
        'Path Forward',
        'Solution Beta',
        'Approach Gamma',
        'Strategy Delta',
        'Method Epsilon',
      ];
      return titles[random.nextInt(titles.length)];
    }

    /// Generates a valid decision title
    String generateValidDecisionTitle() {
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

    /// Creates a valid factor
    Factor generateValidFactor() {
      return Factor(
        id: 'factor_${random.nextInt(10000)}',
        description: 'Test factor ${random.nextInt(1000)}',
        weight: 1 + random.nextInt(5),
        impact: random.nextBool() ? 1 : -1,
      );
    }

    test('Property: Options are created with unique identifiers', () {
      // Test with 100 iterations as specified in the design
      final createdIds = <String>{};

      for (int i = 0; i < 100; i++) {
        final optionId = 'option_$i';
        final title = generateValidTitle();

        final option = Option(
          id: optionId,
          title: title,
          factors: [],
        );

        // Property: Each option should have a unique ID
        expect(createdIds.contains(option.id), isFalse,
            reason: 'Option ID should be unique: ${option.id}');
        createdIds.add(option.id);

        // Property: Option should be initialized with empty factors list
        expect(option.factors, isEmpty,
            reason: 'New option should start with empty factors list');
        expect(option.title, equals(title),
            reason: 'Option title should be preserved');
        expect(option.id, equals(optionId),
            reason: 'Option ID should be preserved');
      }

      // Verify all IDs are unique
      expect(createdIds.length, equals(100),
          reason: 'All 100 options should have unique IDs');
    });

    test('Property: Multiple options can be added to decisions', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final userId = generateValidUserId();
        final decisionTitle = generateValidDecisionTitle();
        final now = DateTime.now();
        final optionCount = 2 + random.nextInt(8); // 2-9 options

        // Create multiple options
        final options = <Option>[];
        for (int j = 0; j < optionCount; j++) {
          final option = Option(
            id: 'option_${i}_$j',
            title: '${generateValidTitle()} $j',
            factors: [],
          );
          options.add(option);
        }

        final decision = Decision(
          id: 'decision_$i',
          title: decisionTitle,
          userId: userId,
          options: options,
          createdAt: now,
          updatedAt: now,
        );

        // Property: Decision should accept multiple options
        expect(decision.options.length, equals(optionCount),
            reason: 'Decision should contain all $optionCount options');

        // Property: Each option should maintain its identity
        for (int j = 0; j < optionCount; j++) {
          final option = decision.options[j];
          expect(option.id, equals('option_${i}_$j'),
              reason: 'Option ID should be preserved');
          expect(option.title, contains('$j'),
              reason: 'Option title should be preserved');
          expect(option.factors, isEmpty,
              reason: 'Option should start with empty factors');
        }

        // Property: All option IDs should be unique within the decision
        final optionIds = decision.options.map((o) => o.id).toSet();
        expect(optionIds.length, equals(optionCount),
            reason: 'All option IDs should be unique within decision');
      }
    });

    test('Property: Options are initialized with empty factors list', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final optionId = 'option_$i';
        final title = generateValidTitle();

        final option = Option(
          id: optionId,
          title: title,
          factors: [],
        );

        // Property: New options should have empty factors list
        expect(option.factors, isEmpty,
            reason: 'New option should have empty factors list');
        expect(option.factors.length, equals(0),
            reason: 'Factors list length should be 0');

        // Property: Calculated score should be 0 for empty factors
        expect(option.calculatedScore, equals(0),
            reason: 'Option with no factors should have score of 0');

        // Property: Pro and con factor counts should be 0
        expect(option.proFactorCount, equals(0),
            reason: 'Option with no factors should have 0 pro factors');
        expect(option.conFactorCount, equals(0),
            reason: 'Option with no factors should have 0 con factors');
      }
    });

    test('Property: Options can be added to decisions dynamically', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final userId = generateValidUserId();
        final decisionTitle = generateValidDecisionTitle();
        final now = DateTime.now();

        // Start with empty decision
        var decision = Decision(
          id: 'decision_$i',
          title: decisionTitle,
          userId: userId,
          options: [],
          createdAt: now,
          updatedAt: now,
        );

        expect(decision.options, isEmpty,
            reason: 'Decision should start with no options');

        final optionCount = 1 + random.nextInt(5); // 1-5 options
        final addedOptions = <Option>[];

        // Add options one by one
        for (int j = 0; j < optionCount; j++) {
          final option = Option(
            id: 'option_${i}_$j',
            title: '${generateValidTitle()} $j',
            factors: [],
          );
          addedOptions.add(option);

          decision = decision.addOption(option);

          // Property: Option count should increase
          expect(decision.options.length, equals(j + 1),
              reason: 'Option count should be ${j + 1} after adding option $j');

          // Property: Added option should be present
          expect(decision.options.contains(option), isTrue,
              reason: 'Added option should be present in decision');

          // Property: All previously added options should still be present
          for (final previousOption in addedOptions.take(j + 1)) {
            expect(decision.options.contains(previousOption), isTrue,
                reason: 'Previously added option should still be present');
          }
        }

        // Property: Final decision should contain all added options
        expect(decision.options.length, equals(optionCount),
            reason: 'Decision should contain all $optionCount added options');

        for (final addedOption in addedOptions) {
          expect(decision.options.contains(addedOption), isTrue,
              reason: 'All added options should be present in final decision');
        }
      }
    });

    test('Property: Option validation works correctly', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final validTitle = generateValidTitle();
        final validFactor = generateValidFactor();

        // Test valid option
        final validOption = Option(
          id: 'option_$i',
          title: validTitle,
          factors: [validFactor],
        );

        // Property: Valid options should pass validation
        expect(validOption.validate(), isNull,
            reason: 'Valid option should pass validation');
        expect(validOption.isValid, isTrue,
            reason: 'Valid option should be marked as valid');

        // Test invalid option (empty title)
        final invalidOption = Option(
          id: 'option_invalid_$i',
          title: '',
          factors: [validFactor],
        );

        // Property: Invalid options should fail validation
        expect(invalidOption.validate(), isNotNull,
            reason: 'Invalid option should fail validation');
        expect(invalidOption.isValid, isFalse,
            reason: 'Invalid option should be marked as invalid');
      }
    });

    test('Property: Option score calculation is correct', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final title = generateValidTitle();
        final factorCount = 1 + random.nextInt(10); // 1-10 factors
        final factors = <Factor>[];
        var expectedScore = 0;

        // Create factors and calculate expected score
        for (int j = 0; j < factorCount; j++) {
          final weight = 1 + random.nextInt(5);
          final impact = random.nextBool() ? 1 : -1;
          final factor = Factor(
            id: 'factor_${i}_$j',
            description: 'Factor $j',
            weight: weight,
            impact: impact,
          );
          factors.add(factor);
          expectedScore += weight * impact;
        }

        final option = Option(
          id: 'option_$i',
          title: title,
          factors: factors,
        );

        // Property: Calculated score should match expected score
        expect(option.calculatedScore, equals(expectedScore),
            reason: 'Calculated score should match sum of (weight * impact)');

        // Property: Pro and con factor counts should be correct
        final expectedProCount = factors.where((f) => f.impact == 1).length;
        final expectedConCount = factors.where((f) => f.impact == -1).length;

        expect(option.proFactorCount, equals(expectedProCount),
            reason: 'Pro factor count should be correct');
        expect(option.conFactorCount, equals(expectedConCount),
            reason: 'Con factor count should be correct');
        expect(option.proFactorCount + option.conFactorCount, equals(factorCount),
            reason: 'Pro + con factor counts should equal total factor count');
      }
    });

    test('Property: Option factor management works correctly', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final title = generateValidTitle();
        var option = Option(
          id: 'option_$i',
          title: title,
          factors: [],
        );

        expect(option.factors, isEmpty,
            reason: 'Option should start with empty factors');

        final factorCount = 1 + random.nextInt(5); // 1-5 factors
        final addedFactors = <Factor>[];

        // Add factors one by one
        for (int j = 0; j < factorCount; j++) {
          final factor = generateValidFactor();
          addedFactors.add(factor);

          option = option.addFactor(factor);

          // Property: Factor count should increase
          expect(option.factors.length, equals(j + 1),
              reason: 'Factor count should be ${j + 1} after adding factor $j');

          // Property: Added factor should be present
          expect(option.factors.contains(factor), isTrue,
              reason: 'Added factor should be present in option');
        }

        // Property: All factors should be present
        expect(option.factors.length, equals(factorCount),
            reason: 'Option should contain all $factorCount added factors');

        for (final addedFactor in addedFactors) {
          expect(option.factors.contains(addedFactor), isTrue,
              reason: 'All added factors should be present in option');
        }

        // Test factor removal
        if (addedFactors.isNotEmpty) {
          final factorToRemove = addedFactors.first;
          option = option.removeFactor(factorToRemove.id);

          // Property: Factor should be removed
          expect(option.factors.contains(factorToRemove), isFalse,
              reason: 'Removed factor should not be present in option');
          expect(option.factors.length, equals(factorCount - 1),
              reason: 'Factor count should decrease after removal');
        }
      }
    });
  });
}