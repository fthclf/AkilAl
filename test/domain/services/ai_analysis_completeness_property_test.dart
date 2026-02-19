// Feature: ai-decision-assistant, Property 12: AI Analysis Completeness
import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'package:akilal/domain/services/services.dart';
import 'dart:math';

/// Mock AI service that tracks analysis completeness
class MockAnalysisAIService implements AIService {
  final List<String> _processedTitles = [];
  final List<Decision> _processedDecisions = [];
  final Map<String, List<Option>> _analyzedOptions = {};
  final Map<String, List<Factor>> _analyzedFactors = {};

  @override
  Future<List<String>> generateSuggestions(String decisionTitle) async {
    if (decisionTitle.trim().isEmpty) {
      throw ArgumentError('Decision title cannot be empty');
    }
    
    // Track processed title
    _processedTitles.add(decisionTitle);
    
    // Generate suggestions based on title analysis
    final suggestions = <String>[];
    final words = decisionTitle.toLowerCase().split(' ');
    
    // Analyze title content to generate relevant suggestions
    for (final word in words) {
      if (word.contains('career')) {
        suggestions.addAll(['Higher salary potential', 'Job security concerns']);
      } else if (word.contains('vacation')) {
        suggestions.addAll(['Travel costs', 'Weather conditions']);
      } else if (word.contains('investment')) {
        suggestions.addAll(['Risk level', 'Expected returns']);
      } else if (word.contains('housing')) {
        suggestions.addAll(['Location benefits', 'Maintenance costs']);
      }
    }
    
    // Always provide at least some generic suggestions
    if (suggestions.isEmpty) {
      suggestions.addAll(['Cost considerations', 'Time requirements', 'Quality factors']);
    }
    
    return suggestions.take(10).toList(); // Limit to 10 suggestions
  }

  @override
  Future<String> explainDecision(Decision decision) async {
    final validationError = decision.validate();
    if (validationError != null) {
      throw ArgumentError('Invalid decision: $validationError');
    }
    
    // Track processed decision
    _processedDecisions.add(decision);
    _analyzedOptions[decision.id] = List.from(decision.options);
    
    // Analyze all factors from all options
    final allFactors = <Factor>[];
    for (final option in decision.options) {
      allFactors.addAll(option.factors);
    }
    _analyzedFactors[decision.id] = allFactors;
    
    if (decision.options.isEmpty) {
      return 'This decision has no options to analyze. Add some options with factors to get a comprehensive explanation.';
    }
    
    // Comprehensive analysis of all options and factors
    final buffer = StringBuffer();
    buffer.writeln('Analysis of "${decision.title}":');
    buffer.writeln();
    
    // Analyze each option
    for (final option in decision.options) {
      buffer.writeln('Option "${option.title}" (Score: ${option.calculatedScore}):');
      
      if (option.factors.isEmpty) {
        buffer.writeln('  - No factors defined for this option');
      } else {
        // Analyze all factors for this option
        final proFactors = option.factors.where((f) => f.impact > 0).toList();
        final conFactors = option.factors.where((f) => f.impact < 0).toList();
        
        if (proFactors.isNotEmpty) {
          buffer.writeln('  Positive factors (${proFactors.length}):');
          for (final factor in proFactors) {
            buffer.writeln('    - ${factor.description} (Weight: ${factor.weight}, Contribution: +${factor.weight})');
          }
        }
        
        if (conFactors.isNotEmpty) {
          buffer.writeln('  Negative factors (${conFactors.length}):');
          for (final factor in conFactors) {
            buffer.writeln('    - ${factor.description} (Weight: ${factor.weight}, Contribution: -${factor.weight})');
          }
        }
      }
      buffer.writeln();
    }
    
    // Overall analysis
    final bestOption = decision.bestOption;
    if (bestOption != null) {
      buffer.writeln('Recommendation: "${bestOption.title}" scores highest with ${bestOption.calculatedScore} points.');
      
      // Explain why this option is best
      if (bestOption.factors.isNotEmpty) {
        final strongestFactor = bestOption.factors.reduce((a, b) => 
          (a.weight * a.impact).abs() > (b.weight * b.impact).abs() ? a : b);
        buffer.writeln('Key factor: "${strongestFactor.description}" contributes ${strongestFactor.weight * strongestFactor.impact} points.');
      }
    }
    
    return buffer.toString();
  }

  @override
  Future<List<String>> detectIssues(Decision decision) async {
    final validationError = decision.validate();
    if (validationError != null) {
      throw ArgumentError('Invalid decision: $validationError');
    }
    
    // Track processed decision
    _processedDecisions.add(decision);
    
    if (decision.options.isEmpty || 
        decision.options.every((option) => option.factors.isEmpty)) {
      return [];
    }
    
    final issues = <String>[];
    final allFactors = <Factor>[];
    
    // Collect all factors from all options for comprehensive analysis
    for (final option in decision.options) {
      allFactors.addAll(option.factors);
    }
    
    _analyzedFactors[decision.id] = allFactors;
    
    // Analyze for duplicates across all options
    final factorDescriptions = <String>[];
    for (final factor in allFactors) {
      final description = factor.description.toLowerCase().trim();
      if (factorDescriptions.contains(description)) {
        issues.add('Duplicate factor detected: "${factor.description}" appears multiple times across options.');
      } else {
        factorDescriptions.add(description);
      }
    }
    
    // Analyze each option for internal contradictions
    for (final option in decision.options) {
      final proFactors = option.factors.where((f) => f.impact > 0).toList();
      final conFactors = option.factors.where((f) => f.impact < 0).toList();
      
      // Check for contradictory factors within the same option
      for (final proFactor in proFactors) {
        for (final conFactor in conFactors) {
          if (_areContradictory(proFactor.description, conFactor.description)) {
            issues.add('Contradictory factors in "${option.title}": "${proFactor.description}" vs "${conFactor.description}".');
          }
        }
      }
      
      // Check for vague descriptions
      for (final factor in option.factors) {
        if (_isVague(factor.description)) {
          issues.add('Vague factor description in "${option.title}": "${factor.description}" could be more specific.');
        }
      }
    }
    
    return issues;
  }

  @override
  Future<bool> isAvailable() async {
    return true;
  }

  @override
  Future<String> getCurrentModel() async {
    return 'Mock Analysis Model';
  }

  /// Helper method to check if two factor descriptions are contradictory
  bool _areContradictory(String desc1, String desc2) {
    final d1 = desc1.toLowerCase();
    final d2 = desc2.toLowerCase();
    
    // Simple contradiction detection
    final contradictions = [
      ['cheap', 'expensive'],
      ['fast', 'slow'],
      ['easy', 'difficult'],
      ['good', 'bad'],
      ['high', 'low'],
      ['more', 'less'],
    ];
    
    for (final pair in contradictions) {
      if ((d1.contains(pair[0]) && d2.contains(pair[1])) ||
          (d1.contains(pair[1]) && d2.contains(pair[0]))) {
        return true;
      }
    }
    
    return false;
  }

  /// Helper method to check if a description is vague
  bool _isVague(String description) {
    final vague = description.toLowerCase();
    final vagueWords = ['good', 'bad', 'nice', 'okay', 'fine', 'thing', 'stuff'];
    
    return vagueWords.any((word) => vague.contains(word)) && description.split(' ').length < 3;
  }

  /// Get processed titles for testing
  List<String> get processedTitles => List.from(_processedTitles);
  
  /// Get processed decisions for testing
  List<Decision> get processedDecisions => List.from(_processedDecisions);
  
  /// Get analyzed options for a decision
  List<Option>? getAnalyzedOptions(String decisionId) => _analyzedOptions[decisionId];
  
  /// Get analyzed factors for a decision
  List<Factor>? getAnalyzedFactors(String decisionId) => _analyzedFactors[decisionId];
}

void main() {
  group('Property 12: AI Analysis Completeness', () {
    final random = Random();

    /// Generates a valid decision title
    String generateValidDecisionTitle() {
      final titles = [
        'Choose a career path',
        'Select vacation destination',
        'Pick investment strategy',
        'Decide on housing option',
        'Choose university program',
      ];
      return titles[random.nextInt(titles.length)];
    }

    /// Generates a valid factor
    Factor generateValidFactor() {
      return Factor(
        id: 'factor_${random.nextInt(10000)}',
        description: 'Test factor ${random.nextInt(1000)}',
        weight: 1 + random.nextInt(5), // 1-5
        impact: random.nextBool() ? 1 : -1, // +1 or -1
      );
    }

    /// Creates a decision with specific options and factors
    Decision createDecisionWithFactors(List<List<Factor>> optionFactors) {
      final options = <Option>[];
      
      for (int i = 0; i < optionFactors.length; i++) {
        final option = Option(
          id: 'option_$i',
          title: 'Option ${String.fromCharCode(65 + i)}', // A, B, C, etc.
          factors: optionFactors[i],
        );
        options.add(option);
      }
      
      return Decision(
        id: 'decision_test',
        title: generateValidDecisionTitle(),
        userId: 'user_test',
        options: options,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }

    test('Property: AI processes all factors and scores from all options', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockAnalysisAIService();
        final optionCount = 2 + random.nextInt(6); // 2-7 options
        final allOptionFactors = <List<Factor>>[];
        final allFactors = <Factor>[];
        
        // Create options with varying numbers of factors
        for (int j = 0; j < optionCount; j++) {
          final factorCount = 1 + random.nextInt(5); // 1-5 factors per option
          final optionFactors = <Factor>[];
          
          for (int k = 0; k < factorCount; k++) {
            final factor = generateValidFactor();
            optionFactors.add(factor);
            allFactors.add(factor);
          }
          
          allOptionFactors.add(optionFactors);
        }
        
        final decision = createDecisionWithFactors(allOptionFactors);
        
        // Request AI analysis
        final explanation = await mockService.explainDecision(decision);
        
        // Property: AI should process the complete decision
        expect(mockService.processedDecisions, contains(decision));
        
        // Property: AI should analyze all options
        final analyzedOptions = mockService.getAnalyzedOptions(decision.id);
        expect(analyzedOptions, isNotNull);
        expect(analyzedOptions!.length, equals(optionCount));
        
        for (int j = 0; j < optionCount; j++) {
          expect(analyzedOptions[j].id, equals(decision.options[j].id));
          expect(analyzedOptions[j].title, equals(decision.options[j].title));
        }
        
        // Property: AI should analyze all factors
        final analyzedFactors = mockService.getAnalyzedFactors(decision.id);
        expect(analyzedFactors, isNotNull);
        expect(analyzedFactors!.length, equals(allFactors.length));
        
        // Property: Explanation should reference all options
        for (final option in decision.options) {
          expect(explanation, contains(option.title));
          expect(explanation, contains(option.calculatedScore.toString()));
        }
        
        // Property: Explanation should be comprehensive
        expect(explanation, contains(decision.title));
        expect(explanation, isNotEmpty);
        expect(explanation.length, greaterThan(50)); // Substantial explanation
      }
    });

    test('Property: AI analyzes factor contributions across all options', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockAnalysisAIService();
        
        // Create decision with known factors
        final option1Factors = [
          Factor(id: 'f1', description: 'High cost', weight: 4, impact: -1), // -4
          Factor(id: 'f2', description: 'Good quality', weight: 5, impact: 1), // +5
        ];
        
        final option2Factors = [
          Factor(id: 'f3', description: 'Low cost', weight: 3, impact: 1), // +3
          Factor(id: 'f4', description: 'Average quality', weight: 2, impact: 1), // +2
        ];
        
        final decision = createDecisionWithFactors([option1Factors, option2Factors]);
        
        // Request AI analysis
        final explanation = await mockService.explainDecision(decision);
        
        // Property: AI should analyze all factors from all options
        final analyzedFactors = mockService.getAnalyzedFactors(decision.id);
        expect(analyzedFactors, isNotNull);
        expect(analyzedFactors!.length, equals(4)); // All factors from both options
        
        // Property: Explanation should reference factor contributions
        expect(explanation, contains('High cost'));
        expect(explanation, contains('Good quality'));
        expect(explanation, contains('Low cost'));
        expect(explanation, contains('Average quality'));
        
        // Property: Explanation should include weight information
        expect(explanation, contains('Weight: 4'));
        expect(explanation, contains('Weight: 5'));
        expect(explanation, contains('Weight: 3'));
        expect(explanation, contains('Weight: 2'));
        
        // Property: Explanation should show score calculations
        expect(explanation, contains('Score: 1')); // Option A: -4 + 5 = 1
        expect(explanation, contains('Score: 5')); // Option B: 3 + 2 = 5
      }
    });

    test('Property: AI issue detection examines all factors comprehensively', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockAnalysisAIService();
        
        // Create decision with known issues
        final option1Factors = [
          Factor(id: 'f1', description: 'High cost', weight: 3, impact: -1),
          Factor(id: 'f2', description: 'Good quality', weight: 4, impact: 1),
        ];
        
        final option2Factors = [
          Factor(id: 'f3', description: 'High cost', weight: 2, impact: -1), // Duplicate
          Factor(id: 'f4', description: 'Cheap price', weight: 3, impact: 1), // Contradicts high cost
        ];
        
        final decision = createDecisionWithFactors([option1Factors, option2Factors]);
        
        // Request AI issue detection
        final issues = await mockService.detectIssues(decision);
        
        // Property: AI should analyze all factors for issues
        final analyzedFactors = mockService.getAnalyzedFactors(decision.id);
        expect(analyzedFactors, isNotNull);
        expect(analyzedFactors!.length, equals(4)); // All factors analyzed
        
        // Property: AI should detect duplicate factors
        expect(issues.any((issue) => issue.contains('Duplicate factor')), isTrue);
        expect(issues.any((issue) => issue.contains('High cost')), isTrue);
        
        // Property: Issues should be specific and actionable
        for (final issue in issues) {
          expect(issue, isNotEmpty);
          expect(issue.length, greaterThan(10)); // Substantial issue description
        }
      }
    });

    test('Property: AI suggestion generation analyzes complete decision context', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockAnalysisAIService();
        final decisionTitles = [
          'Choose a career path in technology',
          'Select vacation destination for family',
          'Pick investment strategy for retirement',
          'Decide on housing option in new city',
        ];
        
        for (final title in decisionTitles) {
          // Request AI suggestions
          final suggestions = await mockService.generateSuggestions(title);
          
          // Property: AI should process the complete title
          expect(mockService.processedTitles, contains(title));
          
          // Property: Suggestions should be relevant to the decision context
          expect(suggestions, isNotEmpty);
          expect(suggestions.length, greaterThan(0));
          
          // Property: Suggestions should be contextually appropriate
          if (title.contains('career')) {
            expect(suggestions.any((s) => s.toLowerCase().contains('salary') || 
                                         s.toLowerCase().contains('security')), isTrue);
          } else if (title.contains('vacation')) {
            expect(suggestions.any((s) => s.toLowerCase().contains('cost') || 
                                         s.toLowerCase().contains('weather')), isTrue);
          } else if (title.contains('investment')) {
            expect(suggestions.any((s) => s.toLowerCase().contains('risk') || 
                                         s.toLowerCase().contains('return')), isTrue);
          } else if (title.contains('housing')) {
            expect(suggestions.any((s) => s.toLowerCase().contains('location') || 
                                         s.toLowerCase().contains('cost')), isTrue);
          }
          
          // Property: All suggestions should be meaningful
          for (final suggestion in suggestions) {
            expect(suggestion, isNotEmpty);
            expect(suggestion.trim().length, greaterThan(5));
          }
        }
      }
    });

    test('Property: AI handles complex decisions with multiple options and factors', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockAnalysisAIService();
        final optionCount = 3 + random.nextInt(5); // 3-7 options
        final allOptionFactors = <List<Factor>>[];
        var totalFactorCount = 0;
        
        // Create complex decision with many factors
        for (int j = 0; j < optionCount; j++) {
          final factorCount = 2 + random.nextInt(6); // 2-7 factors per option
          final optionFactors = <Factor>[];
          
          for (int k = 0; k < factorCount; k++) {
            final factor = Factor(
              id: 'factor_${j}_$k',
              description: 'Factor $k for option $j',
              weight: 1 + random.nextInt(5),
              impact: random.nextBool() ? 1 : -1,
            );
            optionFactors.add(factor);
            totalFactorCount++;
          }
          
          allOptionFactors.add(optionFactors);
        }
        
        final decision = createDecisionWithFactors(allOptionFactors);
        
        // Request comprehensive AI analysis
        final explanation = await mockService.explainDecision(decision);
        final issues = await mockService.detectIssues(decision);
        
        // Property: AI should handle complex decisions without errors
        expect(mockService.processedDecisions, contains(decision));
        
        // Property: AI should analyze all options in complex decisions
        final analyzedOptions = mockService.getAnalyzedOptions(decision.id);
        expect(analyzedOptions, isNotNull);
        expect(analyzedOptions!.length, equals(optionCount));
        
        // Property: AI should analyze all factors in complex decisions
        final analyzedFactors = mockService.getAnalyzedFactors(decision.id);
        expect(analyzedFactors, isNotNull);
        expect(analyzedFactors!.length, equals(totalFactorCount));
        
        // Property: Explanation should be comprehensive for complex decisions
        expect(explanation, isNotEmpty);
        expect(explanation.length, greaterThan(100)); // Substantial explanation
        
        // Property: Explanation should reference all options
        for (int j = 0; j < optionCount; j++) {
          expect(explanation, contains('Option ${String.fromCharCode(65 + j)}'));
        }
        
        // Property: Issue detection should work on complex decisions
        expect(issues, isA<List<String>>());
      }
    });

    test('Property: AI maintains analysis consistency across multiple requests', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockAnalysisAIService();
        
        // Create consistent decision
        final factors = [
          Factor(id: 'f1', description: 'Cost factor', weight: 3, impact: -1),
          Factor(id: 'f2', description: 'Quality factor', weight: 4, impact: 1),
        ];
        
        final decision = createDecisionWithFactors([factors]);
        
        // Make multiple analysis requests
        final explanation1 = await mockService.explainDecision(decision);
        final explanation2 = await mockService.explainDecision(decision);
        final issues1 = await mockService.detectIssues(decision);
        final issues2 = await mockService.detectIssues(decision);
        
        // Property: AI should process the same decision consistently
        expect(mockService.processedDecisions.length, equals(4)); // 2 explain + 2 detect
        
        // Property: Analysis should be consistent across requests
        expect(explanation1, contains('Cost factor'));
        expect(explanation2, contains('Cost factor'));
        expect(explanation1, contains('Quality factor'));
        expect(explanation2, contains('Quality factor'));
        
        // Property: Issue detection should be consistent
        expect(issues1, isA<List<String>>());
        expect(issues2, isA<List<String>>());
        
        // Property: All factors should be analyzed in each request
        final analyzedFactors = mockService.getAnalyzedFactors(decision.id);
        expect(analyzedFactors, isNotNull);
        expect(analyzedFactors!.length, equals(2)); // Both factors analyzed
      }
    });

    test('Property: AI provides complete analysis even for edge cases', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockAnalysisAIService();
        
        // Test edge case: single option with single factor
        final singleFactor = [generateValidFactor()];
        final singleOptionDecision = createDecisionWithFactors([singleFactor]);
        
        final singleExplanation = await mockService.explainDecision(singleOptionDecision);
        
        // Property: AI should provide complete analysis for single option
        expect(singleExplanation, isNotEmpty);
        expect(singleExplanation, contains(singleOptionDecision.options.first.title));
        expect(singleExplanation, contains(singleFactor.first.description));
        
        // Test edge case: multiple options with no factors
        final emptyFactors1 = <Factor>[];
        final emptyFactors2 = <Factor>[];
        final emptyDecision = createDecisionWithFactors([emptyFactors1, emptyFactors2]);
        
        final emptyExplanation = await mockService.explainDecision(emptyDecision);
        final emptyIssues = await mockService.detectIssues(emptyDecision);
        
        // Property: AI should handle empty factors gracefully
        expect(emptyExplanation, contains('No factors defined'));
        expect(emptyIssues, isEmpty);
        
        // Test edge case: extreme factor values
        final extremeFactors = [
          Factor(id: 'extreme1', description: 'Maximum weight factor', weight: 5, impact: 1),
          Factor(id: 'extreme2', description: 'Minimum weight factor', weight: 1, impact: -1),
        ];
        
        final extremeDecision = createDecisionWithFactors([extremeFactors]);
        final extremeExplanation = await mockService.explainDecision(extremeDecision);
        
        // Property: AI should handle extreme values correctly
        expect(extremeExplanation, contains('Maximum weight factor'));
        expect(extremeExplanation, contains('Minimum weight factor'));
        expect(extremeExplanation, contains('Weight: 5'));
        expect(extremeExplanation, contains('Weight: 1'));
      }
    });
  });
}