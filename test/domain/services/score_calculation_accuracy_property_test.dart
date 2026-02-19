// Feature: ai-decision-assistant, Property 7: Score Calculation Accuracy
import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'package:akilal/domain/services/services.dart';
import 'dart:math';

void main() {
  group('Property 7: Score Calculation Accuracy', () {
    late ScoringService scoringService;
    final random = Random();

    setUp(() {
      scoringService = ScoringService();
    });

    /// Generates a valid factor
    Factor generateValidFactor() {
      return Factor(
        id: 'factor_${random.nextInt(10000)}',
        description: 'Test factor ${random.nextInt(1000)}',
        weight: 1 + random.nextInt(5), // 1-5
        impact: random.nextBool() ? 1 : -1, // +1 or -1
      );
    }

    /// Generates an option with random factors
    Option generateOptionWithFactors(int factorCount) {
      final factors = List.generate(factorCount, (i) => generateValidFactor());
      return Option(
        id: 'option_${random.nextInt(10000)}',
        title: 'Test option ${random.nextInt(1000)}',
        factors: factors,
      );
    }

    test('Property: Score calculation equals sum of (weight × impact)', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final factorCount = 1 + random.nextInt(10); // 1-10 factors
        final factors = <Factor>[];
        var expectedScore = 0;

        // Create factors and calculate expected score manually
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

        // Property: Calculated score should match manual calculation
        final calculatedScore = scoringService.calculateOptionScore(factors);
        expect(calculatedScore, equals(expectedScore),
            reason: 'Calculated score should equal sum of (weight × impact): expected $expectedScore, got $calculatedScore');

        // Property: Option's calculated score should match service calculation
        final option = Option(
          id: 'option_$i',
          title: 'Test option $i',
          factors: factors,
        );
        expect(option.calculatedScore, equals(calculatedScore),
            reason: 'Option calculated score should match service calculation');
        expect(option.calculatedScore, equals(expectedScore),
            reason: 'Option calculated score should equal expected score');
      }
    });

    test('Property: Score recalculation is immediate when factors change', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        // Start with an option with some factors
        final initialFactorCount = 1 + random.nextInt(5);
        var option = generateOptionWithFactors(initialFactorCount);
        final initialScore = option.calculatedScore;

        // Add a new factor
        final newFactor = generateValidFactor();
        option = option.addFactor(newFactor);

        // Property: Score should be recalculated immediately
        final expectedNewScore = initialScore + newFactor.scoreContribution;
        expect(option.calculatedScore, equals(expectedNewScore),
            reason: 'Score should be recalculated immediately after adding factor');

        // Remove a factor
        if (option.factors.isNotEmpty) {
          final factorToRemove = option.factors.first;
          final scoreBeforeRemoval = option.calculatedScore;
          option = option.removeFactor(factorToRemove.id);

          // Property: Score should be recalculated immediately after removal
          final expectedScoreAfterRemoval = scoreBeforeRemoval - factorToRemove.scoreContribution;
          expect(option.calculatedScore, equals(expectedScoreAfterRemoval),
              reason: 'Score should be recalculated immediately after removing factor');
        }

        // Update a factor
        if (option.factors.isNotEmpty) {
          final factorToUpdate = option.factors.first;
          final scoreBeforeUpdate = option.calculatedScore;
          final newWeight = 1 + random.nextInt(5);
          final newImpact = random.nextBool() ? 1 : -1;
          
          final updatedFactor = factorToUpdate.copyWith(
            weight: newWeight,
            impact: newImpact,
          );
          
          option = option.updateFactor(factorToUpdate.id, updatedFactor);

          // Property: Score should be recalculated immediately after update
          final expectedScoreAfterUpdate = scoreBeforeUpdate - factorToUpdate.scoreContribution + updatedFactor.scoreContribution;
          expect(option.calculatedScore, equals(expectedScoreAfterUpdate),
              reason: 'Score should be recalculated immediately after updating factor');
        }
      }
    });

    test('Property: Empty factors list results in zero score', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final emptyFactors = <Factor>[];
        
        // Property: Empty factors should result in score of 0
        final score = scoringService.calculateOptionScore(emptyFactors);
        expect(score, equals(0),
            reason: 'Empty factors list should result in score of 0');

        // Property: Option with empty factors should have score of 0
        final option = Option(
          id: 'option_$i',
          title: 'Empty option $i',
          factors: emptyFactors,
        );
        expect(option.calculatedScore, equals(0),
            reason: 'Option with empty factors should have score of 0');
      }
    });

    test('Property: Score calculation handles extreme values correctly', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        // Test maximum positive score scenario
        final maxPositiveFactors = List.generate(10, (j) => Factor(
          id: 'max_pos_factor_$j',
          description: 'Max positive factor $j',
          weight: 5, // Maximum weight
          impact: 1, // Positive impact
        ));
        
        final maxPositiveScore = scoringService.calculateOptionScore(maxPositiveFactors);
        expect(maxPositiveScore, equals(50), // 10 factors × 5 weight × 1 impact
            reason: 'Maximum positive score should be calculated correctly');

        // Test maximum negative score scenario
        final maxNegativeFactors = List.generate(10, (j) => Factor(
          id: 'max_neg_factor_$j',
          description: 'Max negative factor $j',
          weight: 5, // Maximum weight
          impact: -1, // Negative impact
        ));
        
        final maxNegativeScore = scoringService.calculateOptionScore(maxNegativeFactors);
        expect(maxNegativeScore, equals(-50), // 10 factors × 5 weight × -1 impact
            reason: 'Maximum negative score should be calculated correctly');

        // Test minimum weight scenario
        final minWeightFactors = List.generate(5, (j) => Factor(
          id: 'min_weight_factor_$j',
          description: 'Min weight factor $j',
          weight: 1, // Minimum weight
          impact: random.nextBool() ? 1 : -1,
        ));
        
        final minWeightScore = scoringService.calculateOptionScore(minWeightFactors);
        final expectedMinWeightScore = minWeightFactors.fold(0, (sum, f) => sum + (f.weight * f.impact));
        expect(minWeightScore, equals(expectedMinWeightScore),
            reason: 'Minimum weight score should be calculated correctly');

        // Test mixed extreme values
        final mixedFactors = [
          Factor(id: 'mixed_1', description: 'Mixed 1', weight: 5, impact: 1),   // +5
          Factor(id: 'mixed_2', description: 'Mixed 2', weight: 5, impact: -1),  // -5
          Factor(id: 'mixed_3', description: 'Mixed 3', weight: 1, impact: 1),   // +1
          Factor(id: 'mixed_4', description: 'Mixed 4', weight: 1, impact: -1),  // -1
        ];
        
        final mixedScore = scoringService.calculateOptionScore(mixedFactors);
        expect(mixedScore, equals(0), // +5 -5 +1 -1 = 0
            reason: 'Mixed extreme values should be calculated correctly');
      }
    });

    test('Property: Score calculation is consistent across multiple calls', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final factorCount = 1 + random.nextInt(10);
        final factors = List.generate(factorCount, (j) => generateValidFactor());

        // Calculate score multiple times
        final score1 = scoringService.calculateOptionScore(factors);
        final score2 = scoringService.calculateOptionScore(factors);
        final score3 = scoringService.calculateOptionScore(factors);

        // Property: Score calculation should be consistent
        expect(score1, equals(score2),
            reason: 'Score calculation should be consistent between calls');
        expect(score2, equals(score3),
            reason: 'Score calculation should be consistent across multiple calls');

        // Property: Option score should also be consistent
        final option = Option(
          id: 'option_$i',
          title: 'Test option $i',
          factors: factors,
        );
        
        expect(option.calculatedScore, equals(score1),
            reason: 'Option calculated score should match service calculation');
      }
    });

    test('Property: Individual factor contributions are correct', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final factorCount = 1 + random.nextInt(10);
        final factors = <Factor>[];
        var totalExpectedContribution = 0;

        // Create factors and track individual contributions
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

          // Property: Individual factor contribution should be weight × impact
          final expectedContribution = weight * impact;
          expect(factor.scoreContribution, equals(expectedContribution),
              reason: 'Factor score contribution should equal weight × impact');
          
          totalExpectedContribution += expectedContribution;
        }

        // Property: Sum of individual contributions should equal total score
        final totalScore = scoringService.calculateOptionScore(factors);
        expect(totalScore, equals(totalExpectedContribution),
            reason: 'Total score should equal sum of individual factor contributions');

        // Property: Sum of factor contributions should match option score
        final option = Option(
          id: 'option_$i',
          title: 'Test option $i',
          factors: factors,
        );
        
        final sumOfContributions = factors.fold(0, (sum, factor) => sum + factor.scoreContribution);
        expect(option.calculatedScore, equals(sumOfContributions),
            reason: 'Option score should equal sum of factor contributions');
      }
    });

    test('Property: Score calculation handles large numbers of factors', () {
      // Test with large numbers of factors
      for (int i = 0; i < 10; i++) { // Fewer iterations for performance
        final factorCount = 100 + random.nextInt(900); // 100-999 factors
        final factors = List.generate(factorCount, (j) => generateValidFactor());

        // Calculate expected score manually
        var expectedScore = 0;
        for (final factor in factors) {
          expectedScore += factor.weight * factor.impact;
        }

        // Property: Large factor lists should be calculated correctly
        final calculatedScore = scoringService.calculateOptionScore(factors);
        expect(calculatedScore, equals(expectedScore),
            reason: 'Large factor list ($factorCount factors) should be calculated correctly');

        // Property: Option with large factor list should calculate correctly
        final option = Option(
          id: 'large_option_$i',
          title: 'Large option $i',
          factors: factors,
        );
        
        expect(option.calculatedScore, equals(expectedScore),
            reason: 'Option with large factor list should calculate correctly');
      }
    });
  });
}