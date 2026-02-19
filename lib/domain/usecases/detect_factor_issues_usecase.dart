import '../entities/decision.dart';
import '../entities/factor.dart';
import '../services/ai_service.dart';
import 'exceptions.dart';

/// Use case for detecting issues in decision factors using AI analysis.
/// 
/// This use case handles the business logic for identifying potential
/// problems in decision factors such as duplicates, contradictions,
/// and quality issues.
class DetectFactorIssuesUseCase {
  final AIService _aiService;

  const DetectFactorIssuesUseCase(this._aiService);

  /// Detects potential issues in decision factors using AI analysis.
  /// 
  /// [decision] - The complete decision to analyze for issues
  /// 
  /// Returns a comprehensive analysis of detected issues with suggestions.
  /// 
  /// Throws [ArgumentError] if the decision is invalid.
  /// Throws [AIServiceUnavailableException] if the AI service is not available.
  /// Throws [Exception] if the issue detection fails.
  Future<IssueAnalysis> execute(Decision decision) async {
    // Validate input
    final validationError = decision.validate();
    if (validationError != null) {
      throw ArgumentError('Invalid decision: $validationError');
    }

    // Check if decision has factors to analyze
    if (decision.options.every((option) => option.factors.isEmpty)) {
      return IssueAnalysis(
        aiIssues: [],
        ruleBasedIssues: [],
        suggestions: ['Add factors to your options to enable issue detection.'],
        hasIssues: false,
      );
    }

    // Check if AI service is available
    final isAvailable = await _aiService.isAvailable();
    if (!isAvailable) {
      throw AIServiceUnavailableException('AI service is currently unavailable');
    }

    try {
      // Get AI-detected issues
      final aiIssues = await _aiService.detectIssues(decision);
      
      // Get rule-based issues
      final ruleBasedIssues = _detectRuleBasedIssues(decision);
      
      // Generate suggestions
      final suggestions = _generateSuggestions(decision, aiIssues, ruleBasedIssues);
      
      return IssueAnalysis(
        aiIssues: aiIssues,
        ruleBasedIssues: ruleBasedIssues,
        suggestions: suggestions,
        hasIssues: aiIssues.isNotEmpty || ruleBasedIssues.isNotEmpty,
      );
    } catch (e) {
      if (e is ArgumentError || e is AIServiceUnavailableException) {
        rethrow;
      }
      throw Exception('Failed to detect factor issues: $e');
    }
  }

  /// Detects issues with retry logic for better reliability.
  /// 
  /// [decision] - The decision to analyze
  /// [maxRetries] - Maximum number of retry attempts (default: 2)
  /// 
  /// Returns the issue analysis.
  /// 
  /// Throws [ArgumentError] if the decision is invalid.
  /// Throws [AIServiceUnavailableException] if all retry attempts fail.
  Future<IssueAnalysis> executeWithRetry({
    required Decision decision,
    int maxRetries = 2,
  }) async {
    if (maxRetries < 0) {
      throw ArgumentError('Max retries must be non-negative');
    }

    Exception? lastException;
    
    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        return await execute(decision);
      } catch (e) {
        lastException = e is Exception ? e : Exception(e.toString());
        
        // Don't retry for validation errors
        if (e is ArgumentError) {
          rethrow;
        }
        
        // If this was the last attempt, rethrow the exception
        if (attempt == maxRetries) {
          break;
        }
        
        // Wait before retrying (exponential backoff)
        await Future.delayed(Duration(milliseconds: 500 * (attempt + 1)));
      }
    }
    
    throw lastException ?? Exception('Failed to detect issues after $maxRetries retries');
  }

  /// Detects only rule-based issues without AI analysis.
  /// 
  /// [decision] - The decision to analyze
  /// 
  /// Returns a list of rule-based issues found.
  /// 
  /// Throws [ArgumentError] if the decision is invalid.
  List<RuleBasedIssue> executeRuleBasedOnly(Decision decision) {
    final validationError = decision.validate();
    if (validationError != null) {
      throw ArgumentError('Invalid decision: $validationError');
    }

    return _detectRuleBasedIssues(decision);
  }

  /// Detects issues using predefined rules and heuristics.
  /// 
  /// [decision] - The decision to analyze
  /// 
  /// Returns a list of rule-based issues.
  List<RuleBasedIssue> _detectRuleBasedIssues(Decision decision) {
    final issues = <RuleBasedIssue>[];
    
    // Check for duplicate factors across options
    issues.addAll(_detectDuplicateFactors(decision));
    
    // Check for contradictory factors within options
    issues.addAll(_detectContradictoryFactors(decision));
    
    // Check for vague factor descriptions
    issues.addAll(_detectVagueFactors(decision));
    
    // Check for unbalanced factor weights
    issues.addAll(_detectUnbalancedWeights(decision));
    
    // Check for options without factors
    issues.addAll(_detectEmptyOptions(decision));
    
    // Check for very similar factor descriptions
    issues.addAll(_detectSimilarFactors(decision));
    
    return issues;
  }

  /// Detects duplicate factors across different options.
  List<RuleBasedIssue> _detectDuplicateFactors(Decision decision) {
    final issues = <RuleBasedIssue>[];
    final allFactors = <Factor>[];
    
    // Collect all factors with their option context
    for (final option in decision.options) {
      allFactors.addAll(option.factors);
    }
    
    // Check for exact duplicates
    for (int i = 0; i < allFactors.length; i++) {
      for (int j = i + 1; j < allFactors.length; j++) {
        final factor1 = allFactors[i];
        final factor2 = allFactors[j];
        
        if (_areFactorsSimilar(factor1.description, factor2.description, threshold: 0.9)) {
          issues.add(RuleBasedIssue(
            type: IssueType.duplicate,
            severity: IssueSeverity.medium,
            description: 'Duplicate or very similar factors found',
            details: 'Factor "${factor1.description}" appears to be very similar to "${factor2.description}"',
            suggestion: 'Consider consolidating these similar factors or making them more distinct',
          ));
        }
      }
    }
    
    return issues;
  }

  /// Detects contradictory factors within the same option.
  List<RuleBasedIssue> _detectContradictoryFactors(Decision decision) {
    final issues = <RuleBasedIssue>[];
    
    for (final option in decision.options) {
      final proFactors = option.proFactors;
      final conFactors = option.conFactors;
      
      // Check for contradictory pro/con pairs
      for (final proFactor in proFactors) {
        for (final conFactor in conFactors) {
          if (_areFactorsContradictory(proFactor.description, conFactor.description)) {
            issues.add(RuleBasedIssue(
              type: IssueType.contradiction,
              severity: IssueSeverity.high,
              description: 'Contradictory factors found in option "${option.title}"',
              details: 'Pro factor "${proFactor.description}" contradicts con factor "${conFactor.description}"',
              suggestion: 'Review these factors and resolve the contradiction or clarify the distinction',
            ));
          }
        }
      }
    }
    
    return issues;
  }

  /// Detects vague or unclear factor descriptions.
  List<RuleBasedIssue> _detectVagueFactors(Decision decision) {
    final issues = <RuleBasedIssue>[];
    final vagueKeywords = ['good', 'bad', 'nice', 'okay', 'fine', 'thing', 'stuff', 'it'];
    
    for (final option in decision.options) {
      for (final factor in option.factors) {
        final description = factor.description.toLowerCase();
        
        // Check for vague keywords
        if (vagueKeywords.any((keyword) => description.contains(keyword))) {
          issues.add(RuleBasedIssue(
            type: IssueType.vague,
            severity: IssueSeverity.low,
            description: 'Vague factor description in option "${option.title}"',
            details: 'Factor "${factor.description}" uses vague language',
            suggestion: 'Make the factor description more specific and concrete',
          ));
        }
        
        // Check for very short descriptions
        if (factor.description.trim().length < 10) {
          issues.add(RuleBasedIssue(
            type: IssueType.vague,
            severity: IssueSeverity.low,
            description: 'Very short factor description in option "${option.title}"',
            details: 'Factor "${factor.description}" is very brief',
            suggestion: 'Consider adding more detail to explain this factor better',
          ));
        }
      }
    }
    
    return issues;
  }

  /// Detects unbalanced weight distributions.
  List<RuleBasedIssue> _detectUnbalancedWeights(Decision decision) {
    final issues = <RuleBasedIssue>[];
    
    for (final option in decision.options) {
      if (option.factors.isEmpty) continue;
      
      final weights = option.factors.map((f) => f.weight).toList();
      final allSameWeight = weights.every((w) => w == weights.first);
      
      if (allSameWeight && weights.length > 2) {
        issues.add(RuleBasedIssue(
          type: IssueType.unbalanced,
          severity: IssueSeverity.low,
          description: 'All factors have the same weight in option "${option.title}"',
          details: 'All ${weights.length} factors have weight ${weights.first}',
          suggestion: 'Consider varying the weights to reflect different levels of importance',
        ));
      }
      
      // Check for too many high-weight factors
      final highWeightCount = weights.where((w) => w >= 4).length;
      if (highWeightCount > weights.length * 0.7 && weights.length > 3) {
        issues.add(RuleBasedIssue(
          type: IssueType.unbalanced,
          severity: IssueSeverity.low,
          description: 'Too many high-weight factors in option "${option.title}"',
          details: '$highWeightCount out of ${weights.length} factors have weight 4 or 5',
          suggestion: 'Consider if all these factors are truly high priority, or adjust some weights',
        ));
      }
    }
    
    return issues;
  }

  /// Detects options without any factors.
  List<RuleBasedIssue> _detectEmptyOptions(Decision decision) {
    final issues = <RuleBasedIssue>[];
    
    for (final option in decision.options) {
      if (option.factors.isEmpty) {
        issues.add(RuleBasedIssue(
          type: IssueType.incomplete,
          severity: IssueSeverity.medium,
          description: 'Option "${option.title}" has no factors',
          details: 'This option cannot be properly evaluated without factors',
          suggestion: 'Add factors (pros and cons) to enable scoring for this option',
        ));
      }
    }
    
    return issues;
  }

  /// Detects very similar factor descriptions.
  List<RuleBasedIssue> _detectSimilarFactors(Decision decision) {
    final issues = <RuleBasedIssue>[];
    
    for (final option in decision.options) {
      final factors = option.factors;
      
      for (int i = 0; i < factors.length; i++) {
        for (int j = i + 1; j < factors.length; j++) {
          final factor1 = factors[i];
          final factor2 = factors[j];
          
          if (_areFactorsSimilar(factor1.description, factor2.description, threshold: 0.8)) {
            issues.add(RuleBasedIssue(
              type: IssueType.similar,
              severity: IssueSeverity.low,
              description: 'Similar factors in option "${option.title}"',
              details: '"${factor1.description}" and "${factor2.description}" are very similar',
              suggestion: 'Consider combining these factors or making them more distinct',
            ));
          }
        }
      }
    }
    
    return issues;
  }

  /// Checks if two factor descriptions are similar based on word overlap.
  bool _areFactorsSimilar(String desc1, String desc2, {double threshold = 0.8}) {
    final words1 = desc1.toLowerCase().split(RegExp(r'\W+')).where((w) => w.isNotEmpty).toSet();
    final words2 = desc2.toLowerCase().split(RegExp(r'\W+')).where((w) => w.isNotEmpty).toSet();
    
    if (words1.isEmpty || words2.isEmpty) return false;
    
    final intersection = words1.intersection(words2);
    final union = words1.union(words2);
    
    return intersection.length / union.length >= threshold;
  }

  /// Checks if two factor descriptions are contradictory.
  bool _areFactorsContradictory(String desc1, String desc2) {
    final contradictoryPairs = [
      ['expensive', 'cheap'],
      ['fast', 'slow'],
      ['easy', 'difficult'],
      ['good', 'bad'],
      ['high', 'low'],
      ['increase', 'decrease'],
      ['save', 'cost'],
      ['benefit', 'drawback'],
    ];
    
    final desc1Lower = desc1.toLowerCase();
    final desc2Lower = desc2.toLowerCase();
    
    for (final pair in contradictoryPairs) {
      if ((desc1Lower.contains(pair[0]) && desc2Lower.contains(pair[1])) ||
          (desc1Lower.contains(pair[1]) && desc2Lower.contains(pair[0]))) {
        return true;
      }
    }
    
    return false;
  }

  /// Generates suggestions based on detected issues.
  List<String> _generateSuggestions(
    Decision decision,
    List<String> aiIssues,
    List<RuleBasedIssue> ruleBasedIssues,
  ) {
    final suggestions = <String>[];
    
    // Add AI suggestions (already formatted)
    suggestions.addAll(aiIssues);
    
    // Add rule-based suggestions
    for (final issue in ruleBasedIssues) {
      suggestions.add(issue.suggestion);
    }
    
    // Add general suggestions based on decision state
    if (decision.options.length == 1) {
      suggestions.add('Consider adding more options to compare different choices.');
    }
    
    final totalFactors = decision.options.fold(0, (sum, option) => sum + option.factors.length);
    if (totalFactors < 5) {
      suggestions.add('Consider adding more factors to get a more comprehensive analysis.');
    }
    
    return suggestions.toSet().toList(); // Remove duplicates
  }
}

/// Comprehensive analysis of issues found in decision factors.
class IssueAnalysis {
  final List<String> aiIssues;
  final List<RuleBasedIssue> ruleBasedIssues;
  final List<String> suggestions;
  final bool hasIssues;
  
  const IssueAnalysis({
    required this.aiIssues,
    required this.ruleBasedIssues,
    required this.suggestions,
    required this.hasIssues,
  });
  
  /// Gets all issues as a combined list of strings.
  List<String> get allIssues {
    final combined = <String>[];
    combined.addAll(aiIssues);
    combined.addAll(ruleBasedIssues.map((issue) => issue.description));
    return combined;
  }
  
  /// Gets the total number of issues found.
  int get totalIssueCount => aiIssues.length + ruleBasedIssues.length;
  
  /// Gets issues grouped by severity.
  Map<IssueSeverity, List<RuleBasedIssue>> get issuesBySeverity {
    final grouped = <IssueSeverity, List<RuleBasedIssue>>{};
    
    for (final severity in IssueSeverity.values) {
      grouped[severity] = ruleBasedIssues.where((issue) => issue.severity == severity).toList();
    }
    
    return grouped;
  }
}

/// A rule-based issue detected in decision factors.
class RuleBasedIssue {
  final IssueType type;
  final IssueSeverity severity;
  final String description;
  final String details;
  final String suggestion;
  
  const RuleBasedIssue({
    required this.type,
    required this.severity,
    required this.description,
    required this.details,
    required this.suggestion,
  });
}

/// Types of issues that can be detected.
enum IssueType {
  duplicate,
  contradiction,
  vague,
  unbalanced,
  incomplete,
  similar,
}

/// Severity levels for issues.
enum IssueSeverity {
  low,
  medium,
  high,
}