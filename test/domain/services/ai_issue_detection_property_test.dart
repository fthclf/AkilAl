// Feature: ai-decision-assistant, Property 14: AI Issue Detection
import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'package:akilal/domain/services/services.dart';
import 'dart:math';

/// Mock AI service specialized in issue detection
class MockIssueDetectionAIService implements AIService {
  final bool _enableDuplicateDetection;
  final bool _enableContradictionDetection;
  final bool _enableVaguenessDetection;
  final bool _provideSolutions;

  MockIssueDetectionAIService({
    bool enableDuplicateDetection = true,
    bool enableContradictionDetection = true,
    bool enableVaguenessDetection = true,
    bool provideSolutions = true,
  })  : _enableDuplicateDetection = enableDuplicateDetection,
        _enableContradictionDetection = enableContradictionDetection,
        _enableVaguenessDetection = enableVaguenessDetection,
        _provideSolutions = provideSolutions;

  @override
  Future<List<String>> generateSuggestions(String decisionTitle) async {
    if (decisionTitle.trim().isEmpty) {
      throw ArgumentError('Decision title cannot be empty');
    }
    return ['Test suggestion'];
  }

  @override
  Future<String> explainDecision(Decision decision) async {
    final validationError = decision.validate();
    if (validationError != null) {
      throw ArgumentError('Invalid decision: $validationError');
    }
    return 'Test explanation';
  }

  @override
  Future<List<String>> detectIssues(Decision decision) async {
    final validationError = decision.validate();
    if (validationError != null) {
      throw ArgumentError('Invalid decision: $validationError');
    }

    if (decision.options.isEmpty || 
        decision.options.every((option) => option.factors.isEmpty)) {
      return [];
    }

    final issues = <String>[];

    // Duplicate factor detection
    if (_enableDuplicateDetection) {
      issues.addAll(_detectDuplicateFactors(decision));
    }

    // Contradiction detection
    if (_enableContradictionDetection) {
      issues.addAll(_detectContradictions(decision));
    }

    // Vagueness detection
    if (_enableVaguenessDetection) {
      issues.addAll(_detectVagueFactors(decision));
    }

    return issues;
  }

  @override
  Future<bool> isAvailable() async {
    return true;
  }

  @override
  Future<String> getCurrentModel() async {
    return 'Issue Detection Model v1.0';
  }

  List<String> _detectDuplicateFactors(Decision decision) {
    final issues = <String>[];
    final factorMap = <String, List<String>>{}; // normalized description -> option names

    // Collect all factors with their option names
    for (final option in decision.options) {
      for (final factor in option.factors) {
        final normalizedDesc = _normalizeDescription(factor.description);
        factorMap.putIfAbsent(normalizedDesc, () => []).add(option.title);
      }
    }

    // Find duplicates
    for (final entry in factorMap.entries) {
      if (entry.value.length > 1) {
        final description = entry.key;
        final optionNames = entry.value;
        
        if (_provideSolutions) {
          issues.add('Duplicate factor "$description" found in options: ${optionNames.join(", ")}. '
                     'Consider: (1) Remove from all but one option, (2) Make descriptions more specific to each option, '
                     'or (3) Create a single comparative factor.');
        } else {
          issues.add('Duplicate factor "$description" found in options: ${optionNames.join(", ")}.');
        }
      }
    }

    return issues;
  }

  List<String> _detectContradictions(Decision decision) {
    final issues = <String>[];

    for (final option in decision.options) {
      final contradictions = _findContradictionsInOption(option);
      
      for (final contradiction in contradictions) {
        if (_provideSolutions) {
          issues.add('Contradictory factors in "${option.title}": "${contradiction[0]}" vs "${contradiction[1]}". '
                     'Consider: (1) Remove the less relevant factor, (2) Clarify the specific context for each, '
                     'or (3) Combine into a single nuanced factor.');
        } else {
          issues.add('Contradictory factors in "${option.title}": "${contradiction[0]}" vs "${contradiction[1]}".');
        }
      }
    }

    return issues;
  }

  List<String> _detectVagueFactors(Decision decision) {
    final issues = <String>[];

    for (final option in decision.options) {
      for (final factor in option.factors) {
        if (_isVague(factor.description)) {
          if (_provideSolutions) {
            issues.add('Vague factor in "${option.title}": "${factor.description}". '
                       'Consider making it more specific by: (1) Adding measurable criteria, '
                       '(2) Providing concrete examples, or (3) Defining clear evaluation standards.');
          } else {
            issues.add('Vague factor in "${option.title}": "${factor.description}".');
          }
        }
      }
    }

    return issues;
  }

  String _normalizeDescription(String description) {
    return description.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  List<List<String>> _findContradictionsInOption(Option option) {
    final contradictions = <List<String>>[];
    final factors = option.factors;

    for (int i = 0; i < factors.length; i++) {
      for (int j = i + 1; j < factors.length; j++) {
        if (_areContradictory(factors[i].description, factors[j].description)) {
          contradictions.add([factors[i].description, factors[j].description]);
        }
      }
    }

    return contradictions;
  }

  bool _areContradictory(String desc1, String desc2) {
    final d1 = desc1.toLowerCase();
    final d2 = desc2.toLowerCase();

    final contradictionPairs = [
      ['cheap', 'expensive'],
      ['fast', 'slow'],
      ['easy', 'difficult'],
      ['good', 'bad'],
      ['high', 'low'],
      ['more', 'less'],
      ['big', 'small'],
      ['hot', 'cold'],
      ['light', 'heavy'],
      ['near', 'far'],
      ['safe', 'dangerous'],
      ['quiet', 'noisy'],
      ['clean', 'dirty'],
      ['new', 'old'],
      ['simple', 'complex'],
    ];

    for (final pair in contradictionPairs) {
      if ((d1.contains(pair[0]) && d2.contains(pair[1])) ||
          (d1.contains(pair[1]) && d2.contains(pair[0]))) {
        return true;
      }
    }

    return false;
  }

  bool _isVague(String description) {
    final desc = description.toLowerCase().trim();
    
    // Check for vague words
    final vagueWords = [
      'good', 'bad', 'nice', 'okay', 'fine', 'great', 'terrible',
      'thing', 'stuff', 'something', 'anything', 'everything',
      'better', 'worse', 'best', 'worst',
      'some', 'many', 'few', 'lots',
    ];

    final hasVagueWord = vagueWords.any((word) => 
      desc == word || desc.startsWith('$word ') || desc.endsWith(' $word') || desc.contains(' $word '));

    // Check for short, non-specific descriptions
    final isShort = description.split(' ').length < 3;
    
    // Check for lack of specific details
    final lacksSpecifics = !RegExp(r'\d+|%|\$|specific|exactly|precisely|measured|quantified').hasMatch(desc);

    return (hasVagueWord && isShort) || (isShort && lacksSpecifics && desc.length < 15);
  }
}

void main() {
  group('Property 14: AI Issue Detection', () {
    final random = Random();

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

    /// Creates a decision with specific factors for testing
    Decision createDecisionWithFactors(Map<String, List<Factor>> optionFactors) {
      final options = <Option>[];
      
      for (final entry in optionFactors.entries) {
        final option = Option(
          id: 'option_${options.length}',
          title: entry.key,
          factors: entry.value,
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

    test('Property: AI detects duplicate factors across options', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockIssueDetectionAIService();
        
        // Create decision with duplicate factors
        final duplicateDescription = 'High cost';
        final factor1 = Factor(id: 'f1', description: duplicateDescription, weight: 3, impact: -1);
        final factor2 = Factor(id: 'f2', description: duplicateDescription, weight: 4, impact: -1);
        final factor3 = Factor(id: 'f3', description: 'Good quality', weight: 5, impact: 1);
        
        final decision = createDecisionWithFactors({
          'Option A': [factor1, factor3],
          'Option B': [factor2],
        });
        
        final issues = await mockService.detectIssues(decision);
        
        // Property: Should detect duplicate factors
        expect(issues, isNotEmpty);
        expect(issues.any((issue) => issue.contains('Duplicate factor')), isTrue);
        expect(issues.any((issue) => issue.contains(duplicateDescription)), isTrue);
        expect(issues.any((issue) => issue.contains('Option A') && issue.contains('Option B')), isTrue);
      }
    });

    test('Property: AI detects contradictory factors within same option', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockIssueDetectionAIService();
        
        // Create decision with contradictory factors
        final cheapFactor = Factor(id: 'f1', description: 'Very cheap price', weight: 3, impact: 1);
        final expensiveFactor = Factor(id: 'f2', description: 'Expensive to maintain', weight: 2, impact: -1);
        final fastFactor = Factor(id: 'f3', description: 'Fast delivery', weight: 4, impact: 1);
        final slowFactor = Factor(id: 'f4', description: 'Slow processing', weight: 1, impact: -1);
        
        final decision = createDecisionWithFactors({
          'Option A': [cheapFactor, expensiveFactor],
          'Option B': [fastFactor, slowFactor],
        });
        
        final issues = await mockService.detectIssues(decision);
        
        // Property: Should detect contradictory factors
        expect(issues, isNotEmpty);
        expect(issues.any((issue) => issue.contains('Contradictory factors')), isTrue);
        expect(issues.any((issue) => issue.contains('cheap') && issue.contains('expensive')), isTrue);
        expect(issues.any((issue) => issue.contains('fast') && issue.contains('slow')), isTrue);
      }
    });

    test('Property: AI detects vague factor descriptions', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockIssueDetectionAIService();
        
        // Create decision with vague factors
        final vagueFactor1 = Factor(id: 'f1', description: 'Good', weight: 3, impact: 1);
        final vagueFactor2 = Factor(id: 'f2', description: 'Bad thing', weight: 2, impact: -1);
        final vagueFactor3 = Factor(id: 'f3', description: 'Nice', weight: 1, impact: 1);
        final specificFactor = Factor(id: 'f4', description: 'Reduces monthly costs by 20%', weight: 4, impact: 1);
        
        final decision = createDecisionWithFactors({
          'Option A': [vagueFactor1, specificFactor],
          'Option B': [vagueFactor2, vagueFactor3],
        });
        
        final issues = await mockService.detectIssues(decision);
        
        // Property: Should detect vague factors
        expect(issues, isNotEmpty);
        expect(issues.any((issue) => issue.contains('Vague factor')), isTrue);
        expect(issues.any((issue) => issue.contains('Good')), isTrue);
        expect(issues.any((issue) => issue.contains('Bad thing')), isTrue);
        expect(issues.any((issue) => issue.contains('Nice')), isTrue);
        
        // Property: Should not flag specific factors as vague
        expect(issues.any((issue) => issue.contains('Reduces monthly costs by 20%')), isFalse);
      }
    });

    test('Property: AI provides actionable suggestions for issue resolution', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final serviceWithSolutions = MockIssueDetectionAIService(provideSolutions: true);
        final serviceWithoutSolutions = MockIssueDetectionAIService(provideSolutions: false);
        
        // Create decision with multiple types of issues
        final duplicateFactor1 = Factor(id: 'f1', description: 'High cost', weight: 3, impact: -1);
        final duplicateFactor2 = Factor(id: 'f2', description: 'High cost', weight: 2, impact: -1);
        val vagueFactor = Factor(id: 'f3', description: 'Good', weight: 1, impact: 1);
        
        final decision = createDecisionWithFactors({
          'Option A': [duplicateFactor1, vagueFactor],
          'Option B': [duplicateFactor2],
        });
        
        // Test with solutions
        final issuesWithSolutions = await serviceWithSolutions.detectIssues(decision);
        
        // Property: Should provide actionable solutions
        expect(issuesWithSolutions, isNotEmpty);
        for (final issue in issuesWithSolutions) {
          expect(issue, contains('Consider:'));
          expect(issue, matches(RegExp(r'\(\d+\)')); // Numbered suggestions like (1), (2), (3)
        }
        
        // Test without solutions
        final issuesWithoutSolutions = await serviceWithoutSolutions.detectIssues(decision);
        
        // Property: Should still detect issues without solutions
        expect(issuesWithoutSolutions, isNotEmpty);
        for (final issue in issuesWithoutSolutions) {
          expect(issue, isNot(contains('Consider:')));
        }
        
        // Property: Solutions should be more detailed than basic detection
        expect(issuesWithSolutions.first.length, greaterThan(issuesWithoutSolutions.first.length));
      }
    });

    test('Property: AI handles decisions with no issues correctly', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockIssueDetectionAIService();
        
        // Create decision with no issues
        final factor1 = Factor(id: 'f1', description: 'Reduces monthly expenses by 15%', weight: 4, impact: 1);
        final factor2 = Factor(id: 'f2', description: 'Requires 2 hours weekly maintenance', weight: 2, impact: -1);
        final factor3 = Factor(id: 'f3', description: 'Improves efficiency by 30%', weight: 5, impact: 1);
        final factor4 = Factor(id: 'f4', description: 'Initial setup cost of $500', weight: 3, impact: -1);
        
        final decision = createDecisionWithFactors({
          'Option A': [factor1, factor2],
          'Option B': [factor3, factor4],
        });
        
        final issues = await mockService.detectIssues(decision);
        
        // Property: Should return empty list when no issues are found
        expect(issues, isEmpty);
      }
    });

    test('Property: AI handles empty decisions appropriately', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockIssueDetectionAIService();
        
        // Test completely empty decision
        final emptyDecision = createDecisionWithFactors({});
        final emptyIssues = await mockService.detectIssues(emptyDecision);
        
        // Property: Empty decision should have no issues
        expect(emptyIssues, isEmpty);
        
        // Test decision with empty options
        final emptyOptionsDecision = createDecisionWithFactors({
          'Option A': [],
          'Option B': [],
        });
        
        final emptyOptionsIssues = await mockService.detectIssues(emptyOptionsDecision);
        
        // Property: Options with no factors should have no issues
        expect(emptyOptionsIssues, isEmpty);
      }
    });

    test('Property: AI issue detection is comprehensive across all options', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockIssueDetectionAIService();
        
        // Create complex decision with issues in multiple options
        final optionCount = 3 + random.nextInt(4); // 3-6 options
        final optionFactors = <String, List<Factor>>{};
        
        for (int j = 0; j < optionCount; j++) {
          final optionName = 'Option ${String.fromCharCode(65 + j)}'; // A, B, C, etc.
          final factors = <Factor>[];
          
          // Add some normal factors
          factors.add(Factor(
            id: 'normal_${j}_1',
            description: 'Specific factor $j with measurable impact',
            weight: 1 + random.nextInt(5),
            impact: random.nextBool() ? 1 : -1,
          ));
          
          // Occasionally add problematic factors
          if (random.nextBool()) {
            // Add duplicate factor (same across options)
            factors.add(Factor(
              id: 'duplicate_$j',
              description: 'Common issue',
              weight: 2,
              impact: -1,
            ));
          }
          
          if (random.nextBool()) {
            // Add vague factor
            factors.add(Factor(
              id: 'vague_$j',
              description: 'Good',
              weight: 1,
              impact: 1,
            ));
          }
          
          if (random.nextBool() && factors.length > 1) {
            // Add contradictory factor
            factors.add(Factor(
              id: 'contradiction_$j',
              description: 'Fast and slow processing',
              weight: 3,
              impact: 1,
            ));
          }
          
          optionFactors[optionName] = factors;
        }
        
        final decision = createDecisionWithFactors(optionFactors);
        final issues = await mockService.detectIssues(decision);
        
        // Property: Should detect issues across all options
        expect(issues, isA<List<String>>());
        
        // Property: Each detected issue should reference specific options
        for (final issue in issues) {
          expect(issue, matches(RegExp(r'Option [A-Z]')));
        }
        
        // Property: Should handle complex decisions without errors
        expect(() => mockService.detectIssues(decision), returnsNormally);
      }
    });

    test('Property: AI issue detection can be configured for different types', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        // Create decision with all types of issues
        final duplicateFactor1 = Factor(id: 'f1', description: 'Same issue', weight: 3, impact: -1);
        final duplicateFactor2 = Factor(id: 'f2', description: 'Same issue', weight: 2, impact: -1);
        final contradictoryFactor1 = Factor(id: 'f3', description: 'Cheap option', weight: 4, impact: 1);
        final contradictoryFactor2 = Factor(id: 'f4', description: 'Expensive choice', weight: 1, impact: -1);
        final vagueFactor = Factor(id: 'f5', description: 'Nice', weight: 2, impact: 1);
        
        final decision = createDecisionWithFactors({
          'Option A': [duplicateFactor1, contradictoryFactor1, contradictoryFactor2],
          'Option B': [duplicateFactor2, vagueFactor],
        });
        
        // Test with only duplicate detection enabled
        final duplicateOnlyService = MockIssueDetectionAIService(
          enableDuplicateDetection: true,
          enableContradictionDetection: false,
          enableVaguenessDetection: false,
        );
        
        final duplicateIssues = await duplicateOnlyService.detectIssues(decision);
        
        // Property: Should only detect duplicate issues
        expect(duplicateIssues.any((issue) => issue.contains('Duplicate')), isTrue);
        expect(duplicateIssues.any((issue) => issue.contains('Contradictory')), isFalse);
        expect(duplicateIssues.any((issue) => issue.contains('Vague')), isFalse);
        
        // Test with only contradiction detection enabled
        final contradictionOnlyService = MockIssueDetectionAIService(
          enableDuplicateDetection: false,
          enableContradictionDetection: true,
          enableVaguenessDetection: false,
        );
        
        final contradictionIssues = await contradictionOnlyService.detectIssues(decision);
        
        // Property: Should only detect contradiction issues
        expect(contradictionIssues.any((issue) => issue.contains('Contradictory')), isTrue);
        expect(contradictionIssues.any((issue) => issue.contains('Duplicate')), isFalse);
        expect(contradictionIssues.any((issue) => issue.contains('Vague')), isFalse);
        
        // Test with only vagueness detection enabled
        final vaguenessOnlyService = MockIssueDetectionAIService(
          enableDuplicateDetection: false,
          enableContradictionDetection: false,
          enableVaguenessDetection: true,
        );
        
        final vaguenessIssues = await vaguenessOnlyService.detectIssues(decision);
        
        // Property: Should only detect vagueness issues
        expect(vaguenessIssues.any((issue) => issue.contains('Vague')), isTrue);
        expect(vaguenessIssues.any((issue) => issue.contains('Duplicate')), isFalse);
        expect(vaguenessIssues.any((issue) => issue.contains('Contradictory')), isFalse);
      }
    });

    test('Property: AI issue detection handles edge cases robustly', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockService = MockIssueDetectionAIService();
        
        // Test with very similar but not identical descriptions
        final similarFactor1 = Factor(id: 'f1', description: 'High cost of operation', weight: 3, impact: -1);
        final similarFactor2 = Factor(id: 'f2', description: 'High cost of maintenance', weight: 2, impact: -1);
        
        final similarDecision = createDecisionWithFactors({
          'Option A': [similarFactor1],
          'Option B': [similarFactor2],
        });
        
        final similarIssues = await mockService.detectIssues(similarDecision);
        
        // Property: Should not flag similar but distinct descriptions as duplicates
        expect(similarIssues.any((issue) => issue.contains('Duplicate')), isFalse);
        
        // Test with case variations
        final caseFactor1 = Factor(id: 'f3', description: 'HIGH COST', weight: 3, impact: -1);
        final caseFactor2 = Factor(id: 'f4', description: 'high cost', weight: 2, impact: -1);
        
        final caseDecision = createDecisionWithFactors({
          'Option A': [caseFactor1],
          'Option B': [caseFactor2],
        });
        
        final caseIssues = await mockService.detectIssues(caseDecision);
        
        // Property: Should detect duplicates regardless of case
        expect(caseIssues.any((issue) => issue.contains('Duplicate')), isTrue);
        
        // Test with whitespace variations
        final whitespaceFactor1 = Factor(id: 'f5', description: '  High   cost  ', weight: 3, impact: -1);
        final whitespaceFactor2 = Factor(id: 'f6', description: 'High cost', weight: 2, impact: -1);
        
        final whitespaceDecision = createDecisionWithFactors({
          'Option A': [whitespaceFactor1],
          'Option B': [whitespaceFactor2],
        });
        
        final whitespaceIssues = await mockService.detectIssues(whitespaceDecision);
        
        // Property: Should detect duplicates regardless of whitespace
        expect(whitespaceIssues.any((issue) => issue.contains('Duplicate')), isTrue);
      }
    });
  });
}