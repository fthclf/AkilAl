// Feature: ai-decision-assistant, Integration Test: Complete Decision Workflow
import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'package:akilal/domain/usecases/usecases.dart';
import 'package:akilal/domain/repositories/repositories.dart';
import 'package:akilal/domain/services/services.dart';
import 'dart:math';

/// Mock repository for integration testing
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

  void clear() {
    _decisions.clear();
    _idCounter = 1;
  }
}

/// Mock AI service for integration testing
class MockAIService implements AIService {
  @override
  Future<List<String>> generateSuggestions(String decisionTitle) async {
    // Simulate AI suggestions based on decision title
    return [
      'Consider the cost implications',
      'Evaluate long-term benefits',
      'Assess risk factors',
      'Review available resources',
      'Consider time constraints',
    ];
  }

  @override
  Future<String> explainDecision(Decision decision) async {
    if (decision.options.isEmpty) {
      return 'No options available to analyze.';
    }

    final bestOption = decision.bestOption;
    if (bestOption == null) {
      return 'Unable to determine best option.';
    }

    return 'Based on the analysis, "${bestOption.title}" scores highest with ${bestOption.calculatedScore} points. '
           'This option performs well due to its favorable factor combinations.';
  }

  @override
  Future<List<String>> detectIssues(Decision decision) async {
    final issues = <String>[];
    
    // Check for duplicate factors across options
    final allFactorDescriptions = <String>[];
    for (final option in decision.options) {
      for (final factor in option.factors) {
        if (allFactorDescriptions.contains(factor.description)) {
          issues.add('Duplicate factor detected: "${factor.description}"');
        } else {
          allFactorDescriptions.add(factor.description);
        }
      }
    }
    
    return issues;
  }

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<String> getCurrentModel() async => 'Mock AI Model';
}

void main() {
  group('Integration Test: Complete Decision Workflow', () {
    late MockDecisionRepository repository;
    late MockAIService aiService;
    late ScoringService scoringService;
    late CreateDecisionUseCase createDecisionUseCase;
    late UpdateDecisionUseCase updateDecisionUseCase;
    late GetUserDecisionsUseCase getUserDecisionsUseCase;
    late DeleteDecisionUseCase deleteDecisionUseCase;
    late GenerateAISuggestionsUseCase generateAISuggestionsUseCase;
    late GenerateAIExplanationUseCase generateAIExplanationUseCase;
    late DetectFactorIssuesUseCase detectFactorIssuesUseCase;
    
    final random = Random();

    setUp(() {
      repository = MockDecisionRepository();
      aiService = MockAIService();
      scoringService = ScoringService();
      createDecisionUseCase = CreateDecisionUseCase(repository);
      updateDecisionUseCase = UpdateDecisionUseCase(repository);
      getUserDecisionsUseCase = GetUserDecisionsUseCase(repository);
      deleteDecisionUseCase = DeleteDecisionUseCase(repository);
      generateAISuggestionsUseCase = GenerateAISuggestionsUseCase(aiService);
      generateAIExplanationUseCase = GenerateAIExplanationUseCase(aiService, scoringService);
      detectFactorIssuesUseCase = DetectFactorIssuesUseCase(aiService);
    });

    test('Complete decision creation and scoring workflow', () async {
      repository.clear();
      
      final userId = 'user_integration_test';
      final decisionTitle = 'Choose a programming language for new project';

      // Step 1: Create decision
      final createdDecision = await createDecisionUseCase.execute(
        title: decisionTitle,
        userId: userId,
      );

      expect(createdDecision.id, isNotEmpty);
      expect(createdDecision.title, equals(decisionTitle));
      expect(createdDecision.userId, equals(userId));
      expect(createdDecision.options, isEmpty);

      // Step 2: Get AI suggestions
      final suggestions = await generateAISuggestionsUseCase.execute(decisionTitle);
      expect(suggestions, isNotEmpty);
      expect(suggestions.length, equals(5));

      // Step 3: Add options to decision
      final option1 = Option(
        id: 'option_python',
        title: 'Python',
        factors: [],
      );

      final option2 = Option(
        id: 'option_javascript',
        title: 'JavaScript',
        factors: [],
      );

      var updatedDecision = createdDecision.addOption(option1).addOption(option2);
      updatedDecision = await updateDecisionUseCase.execute(updatedDecision);

      expect(updatedDecision.options.length, equals(2));

      // Step 4: Add factors to options based on AI suggestions
      final pythonFactors = [
        Factor(
          id: 'python_factor_1',
          description: 'Easy to learn and read',
          weight: 4,
          impact: 1,
        ),
        Factor(
          id: 'python_factor_2',
          description: 'Slower execution speed',
          weight: 3,
          impact: -1,
        ),
        Factor(
          id: 'python_factor_3',
          description: 'Great for data science',
          weight: 5,
          impact: 1,
        ),
      ];

      final jsFactors = [
        Factor(
          id: 'js_factor_1',
          description: 'Fast execution in browsers',
          weight: 4,
          impact: 1,
        ),
        Factor(
          id: 'js_factor_2',
          description: 'Complex asynchronous programming',
          weight: 3,
          impact: -1,
        ),
        Factor(
          id: 'js_factor_3',
          description: 'Large ecosystem of libraries',
          weight: 4,
          impact: 1,
        ),
      ];

      // Update Python option with factors
      var pythonOption = updatedDecision.options.firstWhere((o) => o.id == 'option_python');
      for (final factor in pythonFactors) {
        pythonOption = pythonOption.addFactor(factor);
      }
      updatedDecision = updatedDecision.updateOption('option_python', pythonOption);

      // Update JavaScript option with factors
      var jsOption = updatedDecision.options.firstWhere((o) => o.id == 'option_javascript');
      for (final factor in jsFactors) {
        jsOption = jsOption.addFactor(factor);
      }
      updatedDecision = updatedDecision.updateOption('option_javascript', jsOption);

      // Persist the updated decision
      updatedDecision = await updateDecisionUseCase.execute(updatedDecision);

      // Step 5: Verify score calculations
      final finalPythonOption = updatedDecision.options.firstWhere((o) => o.id == 'option_python');
      final finalJsOption = updatedDecision.options.firstWhere((o) => o.id == 'option_javascript');

      // Python score: (4*1) + (3*-1) + (5*1) = 4 - 3 + 5 = 6
      expect(finalPythonOption.calculatedScore, equals(6));
      
      // JavaScript score: (4*1) + (3*-1) + (4*1) = 4 - 3 + 4 = 5
      expect(finalJsOption.calculatedScore, equals(5));

      // Step 6: Get recommendation
      final bestOption = scoringService.getBestOption(updatedDecision.options);
      expect(bestOption.id, equals('option_python'));
      expect(bestOption.calculatedScore, equals(6));

      final recommendation = scoringService.generateRecommendation(updatedDecision);
      expect(recommendation, contains('Python'));
      expect(recommendation, contains('6'));

      // Step 7: Get AI explanation
      final explanation = await generateAIExplanationUseCase.execute(updatedDecision);
      expect(explanation, isNotEmpty);
      expect(explanation, contains('Python'));

      // Step 8: Detect issues
      final issueAnalysis = await detectFactorIssuesUseCase.execute(updatedDecision);
      expect(issueAnalysis.hasIssues, isFalse); // No duplicate factors in this test

      // Step 9: Verify decision can be retrieved
      final retrievedDecision = await repository.getDecision(updatedDecision.id);
      expect(retrievedDecision, equals(updatedDecision));

      // Step 10: Verify user decisions list
      final userDecisions = await getUserDecisionsUseCase.execute(userId);
      expect(userDecisions.length, equals(1));
      expect(userDecisions.first.id, equals(updatedDecision.id));
    });

    test('AI integration end-to-end workflow', () async {
      repository.clear();
      
      final userId = 'user_ai_integration';
      final decisionTitle = 'Select cloud provider for startup';

      // Create decision
      final decision = await createDecisionUseCase.execute(
        title: decisionTitle,
        userId: userId,
      );

      // Get AI suggestions
      final suggestions = await generateAISuggestionsUseCase.execute(decisionTitle);
      expect(suggestions, isNotEmpty);

      // Create options based on common cloud providers
      final awsOption = Option(
        id: 'option_aws',
        title: 'Amazon Web Services',
        factors: [
          Factor(id: 'aws_1', description: 'Comprehensive service offering', weight: 5, impact: 1),
          Factor(id: 'aws_2', description: 'Higher learning curve', weight: 3, impact: -1),
          Factor(id: 'aws_3', description: 'Excellent documentation', weight: 4, impact: 1),
        ],
      );

      final gcpOption = Option(
        id: 'option_gcp',
        title: 'Google Cloud Platform',
        factors: [
          Factor(id: 'gcp_1', description: 'Strong AI/ML capabilities', weight: 4, impact: 1),
          Factor(id: 'gcp_2', description: 'Smaller market share', weight: 2, impact: -1),
          Factor(id: 'gcp_3', description: 'Competitive pricing', weight: 4, impact: 1),
        ],
      );

      var updatedDecision = decision.addOption(awsOption).addOption(gcpOption);
      updatedDecision = await updateDecisionUseCase.execute(updatedDecision);

      // Calculate expected scores
      // AWS: (5*1) + (3*-1) + (4*1) = 5 - 3 + 4 = 6
      // GCP: (4*1) + (2*-1) + (4*1) = 4 - 2 + 4 = 6
      
      final awsScore = updatedDecision.options.firstWhere((o) => o.id == 'option_aws').calculatedScore;
      final gcpScore = updatedDecision.options.firstWhere((o) => o.id == 'option_gcp').calculatedScore;
      
      expect(awsScore, equals(6));
      expect(gcpScore, equals(6));

      // Should detect tie
      expect(scoringService.hasTie(updatedDecision.options), isTrue);

      // Get AI explanation for tie scenario
      final explanation = await generateAIExplanationUseCase.execute(updatedDecision);
      expect(explanation, isNotEmpty);

      // Generate recommendation for tie
      final recommendation = scoringService.generateRecommendation(updatedDecision);
      expect(recommendation, contains('tied'));
      expect(recommendation, contains('6'));

      // Test issue detection (add duplicate factor)
      final duplicateOption = awsOption.addFactor(Factor(
        id: 'duplicate_factor',
        description: 'Comprehensive service offering', // Duplicate description
        weight: 3,
        impact: 1,
      ));

      final decisionWithDuplicate = updatedDecision.updateOption('option_aws', duplicateOption);
      final issueAnalysis = await detectFactorIssuesUseCase.execute(decisionWithDuplicate);
      expect(issueAnalysis.hasIssues, isTrue);
      expect(issueAnalysis.allIssues.isNotEmpty, isTrue);
    });

    test('Authentication and data persistence flow', () async {
      repository.clear();
      
      final user1Id = 'user_1';
      final user2Id = 'user_2';

      // Create decisions for both users
      final user1Decision = await createDecisionUseCase.execute(
        title: 'User 1 Decision',
        userId: user1Id,
      );

      final user2Decision = await createDecisionUseCase.execute(
        title: 'User 2 Decision',
        userId: user2Id,
      );

      // Verify data isolation
      final user1Decisions = await getUserDecisionsUseCase.execute(user1Id);
      final user2Decisions = await getUserDecisionsUseCase.execute(user2Id);

      expect(user1Decisions.length, equals(1));
      expect(user2Decisions.length, equals(1));
      expect(user1Decisions.first.id, equals(user1Decision.id));
      expect(user2Decisions.first.id, equals(user2Decision.id));

      // Verify no cross-user access
      expect(user1Decisions.any((d) => d.userId == user2Id), isFalse);
      expect(user2Decisions.any((d) => d.userId == user1Id), isFalse);

      // Test decision deletion
      await deleteDecisionUseCase.execute(
        decisionId: user1Decision.id,
        userId: user1Id,
      );

      final user1DecisionsAfterDelete = await getUserDecisionsUseCase.execute(user1Id);
      final user2DecisionsAfterDelete = await getUserDecisionsUseCase.execute(user2Id);

      expect(user1DecisionsAfterDelete, isEmpty);
      expect(user2DecisionsAfterDelete.length, equals(1)); // User 2's decision should remain
    });

    test('Offline/online synchronization simulation', () async {
      repository.clear();
      
      final userId = 'user_sync_test';
      
      // Simulate offline decision creation (stored locally)
      final offlineDecision = Decision(
        id: 'offline_decision',
        title: 'Offline Decision',
        userId: userId,
        options: [
          Option(
            id: 'offline_option',
            title: 'Offline Option',
            factors: [
              Factor(
                id: 'offline_factor',
                description: 'Offline factor',
                weight: 3,
                impact: 1,
              ),
            ],
          ),
        ],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Simulate coming back online and syncing
      final syncedDecision = await repository.createDecision(offlineDecision);
      
      expect(syncedDecision.title, equals(offlineDecision.title));
      expect(syncedDecision.userId, equals(offlineDecision.userId));
      expect(syncedDecision.options.length, equals(1));
      expect(syncedDecision.options.first.factors.length, equals(1));

      // Verify decision is retrievable after sync
      final retrievedDecision = await repository.getDecision(syncedDecision.id);
      expect(retrievedDecision, equals(syncedDecision));

      // Simulate offline modifications
      final modifiedOffline = syncedDecision.addOption(Option(
        id: 'new_offline_option',
        title: 'New Offline Option',
        factors: [],
      ));

      // Sync modifications
      final syncedModifications = await updateDecisionUseCase.execute(modifiedOffline);
      
      expect(syncedModifications.options.length, equals(2));
      
      // Verify modifications are persisted
      final finalRetrieved = await repository.getDecision(syncedDecision.id);
      expect(finalRetrieved.options.length, equals(2));
      expect(finalRetrieved.options.any((o) => o.id == 'new_offline_option'), isTrue);
    });

    test('Large-scale decision workflow performance', () async {
      repository.clear();
      
      final userId = 'user_performance_test';
      final decisionTitle = 'Large Scale Decision';

      // Create decision with many options and factors
      final decision = await createDecisionUseCase.execute(
        title: decisionTitle,
        userId: userId,
      );

      var updatedDecision = decision;
      
      // Add 10 options with 10 factors each
      for (int i = 0; i < 10; i++) {
        final factors = <Factor>[];
        for (int j = 0; j < 10; j++) {
          factors.add(Factor(
            id: 'factor_${i}_$j',
            description: 'Factor $j for option $i',
            weight: 1 + random.nextInt(5),
            impact: random.nextBool() ? 1 : -1,
          ));
        }

        final option = Option(
          id: 'option_$i',
          title: 'Option $i',
          factors: factors,
        );

        updatedDecision = updatedDecision.addOption(option);
      }

      // Persist large decision
      final startTime = DateTime.now();
      updatedDecision = await updateDecisionUseCase.execute(updatedDecision);
      final endTime = DateTime.now();
      
      // Verify performance is reasonable (should complete within 1 second)
      final duration = endTime.difference(startTime);
      expect(duration.inMilliseconds, lessThan(1000));

      // Verify all data is correctly stored
      expect(updatedDecision.options.length, equals(10));
      for (int i = 0; i < 10; i++) {
        final option = updatedDecision.options[i];
        expect(option.factors.length, equals(10));
        expect(option.calculatedScore, isNotNull);
      }

      // Test scoring performance
      final scoringStartTime = DateTime.now();
      final bestOption = scoringService.getBestOption(updatedDecision.options);
      final recommendation = scoringService.generateRecommendation(updatedDecision);
      final scoringEndTime = DateTime.now();
      
      final scoringDuration = scoringEndTime.difference(scoringStartTime);
      expect(scoringDuration.inMilliseconds, lessThan(100)); // Should be very fast

      expect(bestOption, isNotNull);
      expect(recommendation, isNotEmpty);

      // Test retrieval performance
      final retrievalStartTime = DateTime.now();
      final retrievedDecision = await repository.getDecision(updatedDecision.id);
      final retrievalEndTime = DateTime.now();
      
      final retrievalDuration = retrievalEndTime.difference(retrievalStartTime);
      expect(retrievalDuration.inMilliseconds, lessThan(100));

      expect(retrievedDecision, equals(updatedDecision));
    });
  });
}