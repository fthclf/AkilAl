// Feature: ai-decision-assistant, Property 8: Recommendation Generation
import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'package:akilal/domain/services/services.dart';
import 'dart:math';

void main() {
  group('Property 8: Recommendation Generation', () {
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

    /// Creates an option with a specific score
    Option createOptionWithScore(String id, String title, int targetScore) {
      final factors = <Factor>[];
      var currentScore = 0;
      var factorId = 0;

      while (currentScore != targetScore) {
        final remaining = targetScore - currentScore;
        
        if (remaining > 0) {
          // Need positive contribution
          final weight = min(5, remaining);
          factors.add(Factor(
            id: '${id}_factor_${factorId++}',
            description: 'Positive factor',
            weight: weight,
            impact: 1,
          ));
          currentScore += weight;
        } else {
          // Need negative contribution
          final weight = min(5, -remaining);
          factors.add(Factor(
            id: '${id}_factor_${factorId++}',
            description: 'Negative factor',
            weight: weight,
            impact: -1,
          ));
          currentScore -= weight;
        }
      }

      return Option(
        id: id,
        title: title,
        factors: factors,
      );
    }

    /// Creates a decision with options having specific scores
    Decision createDecisionWithScores(List<int> scores) {
      final options = <Option>[];
      for (int i = 0; i < scores.length; i++) {
        final option = createOptionWithScore(
          'option_$i',
          'Option ${String.fromCharCode(65 + i)}', // A, B, C, etc.
          scores[i],
        );
        options.add(option);
      }

      return Decision(
        id: 'decision_test',
        title: 'Test Decision',
        userId: 'user_test',
        options: options,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }

    test('Property: Highest-scoring option is correctly identified', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final optionCount = 2 + random.nextInt(8); // 2-9 options
        final scores = <int>[];
        
        // Generate random scores
        for (int j = 0; j < optionCount; j++) {
          scores.add(random.nextInt(21) - 10); // -10 to +10
        }
        
        final decision = createDecisionWithScores(scores);
        final expectedMaxScore = scores.reduce(max);
        final expectedBestOptionIndex = scores.indexOf(expectedMaxScore);

        // Property: getBestOption should return the highest-scoring option
        final bestOption = scoringService.getBestOption(decision.options);
        expect(bestOption.calculatedScore, equals(expectedMaxScore),
            reason: 'Best option should have the highest score: $expectedMaxScore');
        expect(bestOption.id, equals('option_$expectedBestOptionIndex'),
            reason: 'Best option should be the one with highest score');

        // Property: Decision's bestOption should match service result
        expect(decision.bestOption, equals(bestOption),
            reason: 'Decision bestOption should match service getBestOption');
        expect(decision.highestScore, equals(expectedMaxScore),
            reason: 'Decision highestScore should match expected maximum');
      }
    });

    test('Property: Tie detection works correctly', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        // Test case with no tie
        final uniqueScores = [10, 5, 8, 3, 12];
        final noTieDecision = createDecisionWithScores(uniqueScores);
        
        // Property: No tie should be detected when all scores are different
        expect(scoringService.hasTie(noTieDecision.options), isFalse,
            reason: 'Should not detect tie when all scores are different');
        expect(noTieDecision.hasTie, isFalse,
            reason: 'Decision should not have tie when all scores are different');

        // Test case with tie
        final maxScore = 15;
        final tieScores = [maxScore, 8, maxScore, 3, 10];
        final tieDecision = createDecisionWithScores(tieScores);
        
        // Property: Tie should be detected when multiple options have highest score
        expect(scoringService.hasTie(tieDecision.options), isTrue,
            reason: 'Should detect tie when multiple options have highest score');
        expect(tieDecision.hasTie, isTrue,
            reason: 'Decision should have tie when multiple options have highest score');

        // Property: getTopOptions should return all options with highest score
        final topOptions = scoringService.getTopOptions(tieDecision.options);
        expect(topOptions.length, equals(2),
            reason: 'Should return 2 options with highest score in tie scenario');
        for (final option in topOptions) {
          expect(option.calculatedScore, equals(maxScore),
              reason: 'All top options should have the highest score');
        }

        // Test case where all options have same score
        final allSameScore = 7;
        final allSameScores = List.filled(4, allSameScore);
        final allSameDecision = createDecisionWithScores(allSameScores);
        
        // Property: Tie should be detected when all options have same score
        expect(scoringService.hasTie(allSameDecision.options), isTrue,
            reason: 'Should detect tie when all options have same score');
        expect(allSameDecision.hasTie, isTrue,
            reason: 'Decision should have tie when all options have same score');

        final allTopOptions = scoringService.getTopOptions(allSameDecision.options);
        expect(allTopOptions.length, equals(4),
            reason: 'All options should be top options when all have same score');
      }
    });

    test('Property: Recommendation text is appropriate for different scenarios', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        // Test single option scenario
        final singleOptionDecision = createDecisionWithScores([8]);
        final singleRecommendation = scoringService.generateRecommendation(singleOptionDecision);
        
        // Property: Single option recommendation should mention only option
        expect(singleRecommendation, contains('Only one option available'),
            reason: 'Single option recommendation should mention only option available');
        expect(singleRecommendation, contains('Option A'),
            reason: 'Single option recommendation should mention the option name');
        expect(singleRecommendation, contains('8'),
            reason: 'Single option recommendation should mention the score');

        // Test clear winner scenario
        final clearWinnerScores = [15, 5, 8];
        final clearWinnerDecision = createDecisionWithScores(clearWinnerScores);
        final clearWinnerRecommendation = scoringService.generateRecommendation(clearWinnerDecision);
        
        // Property: Clear winner recommendation should identify best option
        expect(clearWinnerRecommendation, contains('Recommended option'),
            reason: 'Clear winner recommendation should mention recommended option');
        expect(clearWinnerRecommendation, contains('Option A'),
            reason: 'Clear winner recommendation should mention the winning option');
        expect(clearWinnerRecommendation, contains('15'),
            reason: 'Clear winner recommendation should mention the winning score');

        // Test tie scenario
        final tieScores = [12, 8, 12];
        final tieDecision = createDecisionWithScores(tieScores);
        final tieRecommendation = scoringService.generateRecommendation(tieDecision);
        
        // Property: Tie recommendation should mention tie
        expect(tieRecommendation, contains('Tie'),
            reason: 'Tie recommendation should mention tie');
        expect(tieRecommendation, contains('12'),
            reason: 'Tie recommendation should mention the tied score');

        // Test all same score scenario
        final allSameScores = [10, 10, 10, 10];
        final allSameDecision = createDecisionWithScores(allSameScores);
        final allSameRecommendation = scoringService.generateRecommendation(allSameDecision);
        
        // Property: All same recommendation should mention all options tied
        expect(allSameRecommendation, contains('All options'),
            reason: 'All same recommendation should mention all options');
        expect(allSameRecommendation, contains('10'),
            reason: 'All same recommendation should mention the common score');
      }
    });

    test('Property: Score distribution analysis is accurate', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final optionCount = 3 + random.nextInt(7); // 3-9 options
        final scores = <int>[];
        
        // Generate random scores
        for (int j = 0; j < optionCount; j++) {
          scores.add(random.nextInt(31) - 15); // -15 to +15
        }
        
        final decision = createDecisionWithScores(scores);
        final distribution = scoringService.analyzeScoreDistribution(decision.options);
        
        // Calculate expected values
        final expectedHighest = scores.reduce(max);
        final expectedLowest = scores.reduce(min);
        final expectedAverage = (scores.reduce((a, b) => a + b) / scores.length).round();
        final expectedRange = expectedHighest - expectedLowest;

        // Property: Distribution analysis should be accurate
        expect(distribution['highest'], equals(expectedHighest),
            reason: 'Highest score should be correct');
        expect(distribution['lowest'], equals(expectedLowest),
            reason: 'Lowest score should be correct');
        expect(distribution['average'], equals(expectedAverage),
            reason: 'Average score should be correct');
        expect(distribution['range'], equals(expectedRange),
            reason: 'Score range should be correct');

        // Property: Decision properties should match distribution
        expect(decision.highestScore, equals(expectedHighest),
            reason: 'Decision highest score should match distribution');
        expect(decision.lowestScore, equals(expectedLowest),
            reason: 'Decision lowest score should match distribution');
      }
    });

    test('Property: Empty options list is handled correctly', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final emptyOptions = <Option>[];
        
        // Property: Empty options should be handled gracefully
        expect(() => scoringService.getBestOption(emptyOptions), throwsArgumentError,
            reason: 'getBestOption should throw ArgumentError for empty list');
        
        expect(scoringService.hasTie(emptyOptions), isFalse,
            reason: 'hasTie should return false for empty list');
        
        expect(scoringService.getTopOptions(emptyOptions), isEmpty,
            reason: 'getTopOptions should return empty list for empty input');
        
        expect(scoringService.getHighestScore(emptyOptions), equals(0),
            reason: 'getHighestScore should return 0 for empty list');
        
        expect(scoringService.getLowestScore(emptyOptions), equals(0),
            reason: 'getLowestScore should return 0 for empty list');

        final distribution = scoringService.analyzeScoreDistribution(emptyOptions);
        expect(distribution['highest'], equals(0),
            reason: 'Distribution highest should be 0 for empty list');
        expect(distribution['lowest'], equals(0),
            reason: 'Distribution lowest should be 0 for empty list');
        expect(distribution['average'], equals(0),
            reason: 'Distribution average should be 0 for empty list');
        expect(distribution['range'], equals(0),
            reason: 'Distribution range should be 0 for empty list');

        // Test empty decision
        final emptyDecision = Decision(
          id: 'empty_$i',
          title: 'Empty Decision',
          userId: 'user_test',
          options: emptyOptions,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        expect(emptyDecision.bestOption, isNull,
            reason: 'Empty decision should have null bestOption');
        expect(emptyDecision.highestScore, equals(0),
            reason: 'Empty decision should have 0 highest score');
        expect(emptyDecision.lowestScore, equals(0),
            reason: 'Empty decision should have 0 lowest score');
        expect(emptyDecision.hasTie, isFalse,
            reason: 'Empty decision should not have tie');
        expect(emptyDecision.topOptions, isEmpty,
            reason: 'Empty decision should have empty top options');

        final emptyRecommendation = scoringService.generateRecommendation(emptyDecision);
        expect(emptyRecommendation, contains('No options available'),
            reason: 'Empty decision recommendation should mention no options');
      }
    });

    test('Property: Single option list is handled correctly', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final score = random.nextInt(21) - 10; // -10 to +10
        final singleOptionDecision = createDecisionWithScores([score]);
        
        // Property: Single option should be identified as best
        final bestOption = scoringService.getBestOption(singleOptionDecision.options);
        expect(bestOption.calculatedScore, equals(score),
            reason: 'Single option should be the best option');
        
        // Property: Single option should not have tie
        expect(scoringService.hasTie(singleOptionDecision.options), isFalse,
            reason: 'Single option should not have tie');
        
        // Property: Single option should be the only top option
        final topOptions = scoringService.getTopOptions(singleOptionDecision.options);
        expect(topOptions.length, equals(1),
            reason: 'Single option should be the only top option');
        expect(topOptions.first, equals(bestOption),
            reason: 'Top option should be the same as best option');
        
        // Property: Highest and lowest scores should be the same
        expect(scoringService.getHighestScore(singleOptionDecision.options), equals(score),
            reason: 'Highest score should equal the single option score');
        expect(scoringService.getLowestScore(singleOptionDecision.options), equals(score),
            reason: 'Lowest score should equal the single option score');
        
        // Property: Score range should be 0
        final distribution = scoringService.analyzeScoreDistribution(singleOptionDecision.options);
        expect(distribution['range'], equals(0),
            reason: 'Score range should be 0 for single option');
        expect(distribution['highest'], equals(score),
            reason: 'Distribution highest should equal option score');
        expect(distribution['lowest'], equals(score),
            reason: 'Distribution lowest should equal option score');
        expect(distribution['average'], equals(score),
            reason: 'Distribution average should equal option score');
      }
    });
  });
}