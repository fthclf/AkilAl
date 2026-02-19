import 'dart:math' as math;
import '../entities/decision.dart';
import '../entities/option.dart';
import '../entities/factor.dart';

/// Service responsible for calculating decision scores and providing recommendations.
/// 
/// This service implements the core scoring algorithm using the formula:
/// Total Score = Σ(weight × impact) for all factors in an option
/// 
/// The service also provides methods for finding the best option, detecting ties,
/// and analyzing decision outcomes.
class ScoringService {
  /// Calculates the total score for an option using the formula: sum(weight * impact)
  /// 
  /// [factors] - List of factors to calculate the score from
  /// 
  /// Returns the calculated score. Returns 0 if the factors list is empty.
  /// 
  /// The score can be positive (more pros than cons) or negative (more cons than pros).
  /// Each factor contributes (weight * impact) to the total score.
  int calculateOptionScore(List<Factor> factors) {
    if (factors.isEmpty) return 0;
    
    return factors.fold(0, (sum, factor) => sum + (factor.weight * factor.impact));
  }

  /// Finds the option with the highest calculated score.
  /// 
  /// [options] - List of options to evaluate
  /// 
  /// Returns the option with the highest score.
  /// If multiple options have the same highest score, returns the first one found.
  /// 
  /// Throws [ArgumentError] if the options list is empty.
  Option getBestOption(List<Option> options) {
    if (options.isEmpty) {
      throw ArgumentError('Cannot find best option from empty list');
    }
    
    return options.reduce((a, b) => 
      a.calculatedScore >= b.calculatedScore ? a : b
    );
  }

  /// Checks if there is a tie (multiple options with the same highest score).
  /// 
  /// [options] - List of options to check for ties
  /// 
  /// Returns true if multiple options share the highest score, false otherwise.
  /// Returns false if there are fewer than 2 options.
  bool hasTie(List<Option> options) {
    if (options.length < 2) return false;
    
    final maxScore = options.map((o) => o.calculatedScore).reduce(math.max);
    return options.where((o) => o.calculatedScore == maxScore).length > 1;
  }

  /// Gets all options that have the highest score.
  /// 
  /// [options] - List of options to analyze
  /// 
  /// Returns a list of options that share the highest score.
  /// Returns an empty list if the input list is empty.
  List<Option> getTopOptions(List<Option> options) {
    if (options.isEmpty) return [];
    
    final maxScore = options.map((o) => o.calculatedScore).reduce(math.max);
    return options.where((o) => o.calculatedScore == maxScore).toList();
  }

  /// Gets the highest score among all options.
  /// 
  /// [options] - List of options to evaluate
  /// 
  /// Returns the highest score found.
  /// Returns 0 if the options list is empty.
  int getHighestScore(List<Option> options) {
    if (options.isEmpty) return 0;
    
    return options.map((o) => o.calculatedScore).reduce(math.max);
  }

  /// Gets the lowest score among all options.
  /// 
  /// [options] - List of options to evaluate
  /// 
  /// Returns the lowest score found.
  /// Returns 0 if the options list is empty.
  int getLowestScore(List<Option> options) {
    if (options.isEmpty) return 0;
    
    return options.map((o) => o.calculatedScore).reduce(math.min);
  }

  /// Generates a textual recommendation based on the decision analysis.
  /// 
  /// [decision] - The decision to analyze and generate recommendations for
  /// 
  /// Returns a human-readable recommendation string explaining the best choice.
  /// Handles tie situations and provides appropriate messaging.
  String generateRecommendation(Decision decision) {
    if (decision.options.isEmpty) {
      return 'No options available to recommend.';
    }
    
    if (decision.options.length == 1) {
      final option = decision.options.first;
      return 'Only one option available: "${option.title}" with a score of ${option.calculatedScore}.';
    }
    
    if (hasTie(decision.options)) {
      final topOptions = getTopOptions(decision.options);
      final score = topOptions.first.calculatedScore;
      final optionNames = topOptions.map((o) => '"${o.title}"').join(', ');
      
      if (topOptions.length == decision.options.length) {
        return 'All options are tied with a score of $score: $optionNames.';
      } else {
        return 'Tie between ${topOptions.length} options with a score of $score: $optionNames.';
      }
    }
    
    final bestOption = getBestOption(decision.options);
    final worstOption = decision.options.reduce((a, b) => 
      a.calculatedScore < b.calculatedScore ? a : b
    );
    
    final scoreDifference = bestOption.calculatedScore - worstOption.calculatedScore;
    
    if (scoreDifference == 0) {
      return 'All options have the same score of ${bestOption.calculatedScore}.';
    }
    
    return 'Recommended option: "${bestOption.title}" with a score of ${bestOption.calculatedScore}. '
           'This is $scoreDifference points higher than the lowest-scoring option.';
  }

  /// Analyzes the score distribution across all options.
  /// 
  /// [options] - List of options to analyze
  /// 
  /// Returns a map containing statistical information about the scores:
  /// - 'highest': highest score
  /// - 'lowest': lowest score
  /// - 'average': average score (rounded to nearest integer)
  /// - 'range': difference between highest and lowest scores
  Map<String, int> analyzeScoreDistribution(List<Option> options) {
    if (options.isEmpty) {
      return {
        'highest': 0,
        'lowest': 0,
        'average': 0,
        'range': 0,
      };
    }
    
    final scores = options.map((o) => o.calculatedScore).toList();
    final highest = scores.reduce(math.max);
    final lowest = scores.reduce(math.min);
    final average = (scores.reduce((a, b) => a + b) / scores.length).round();
    final range = highest - lowest;
    
    return {
      'highest': highest,
      'lowest': lowest,
      'average': average,
      'range': range,
    };
  }

  /// Validates that all options in a decision have been properly scored.
  /// 
  /// [decision] - The decision to validate
  /// 
  /// Returns true if all options have valid factors and can be scored.
  /// Returns false if any option has invalid factors or cannot be scored.
  bool validateScoringReadiness(Decision decision) {
    if (decision.options.isEmpty) return false;
    
    for (final option in decision.options) {
      // Check if option is valid
      if (!option.isValid) return false;
      
      // Check if all factors are valid
      for (final factor in option.factors) {
        if (!factor.isValid) return false;
      }
    }
    
    return true;
  }
}