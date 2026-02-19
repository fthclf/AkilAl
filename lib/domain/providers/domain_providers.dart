/// Domain layer providers for business logic and services
/// 
/// This file contains Riverpod providers for domain layer components
/// including use cases, services, and business logic coordination.
/// These providers manage the core business logic of the application.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/scoring_service.dart';
import '../usecases/create_decision_usecase.dart';
import '../usecases/update_decision_usecase.dart';
import '../usecases/delete_decision_usecase.dart';
import '../usecases/get_user_decisions_usecase.dart';
import '../usecases/generate_ai_suggestions_usecase.dart';
import '../usecases/generate_ai_explanation_usecase.dart';
import '../usecases/detect_factor_issues_usecase.dart';
import '../../data/providers/data_providers.dart';

/// Provider for the scoring service
/// 
/// This provider creates and manages the scoring service instance
/// that handles decision score calculations and recommendations.
final scoringServiceProvider = Provider<ScoringService>((ref) {
  return ScoringService();
});

/// Provider for decision management use cases
/// 
/// This provider creates a container for all decision-related use cases
/// including create, update, delete, and retrieve operations.
final decisionUseCasesProvider = Provider<DecisionUseCases>((ref) {
  final decisionRepository = ref.watch(decisionRepositoryProvider);
  
  return DecisionUseCases(
    createDecision: CreateDecisionUseCase(decisionRepository),
    updateDecision: UpdateDecisionUseCase(decisionRepository),
    deleteDecision: DeleteDecisionUseCase(decisionRepository),
    getUserDecisions: GetUserDecisionsUseCase(decisionRepository),
  );
});

/// Provider for AI integration use cases
/// 
/// This provider creates a container for all AI-related use cases
/// including suggestion generation, explanation generation, and issue detection.
final aiUseCasesProvider = Provider<AIUseCases>((ref) {
  final aiService = ref.watch(aiServiceProvider);
  final scoringService = ref.watch(scoringServiceProvider);
  
  return AIUseCases(
    generateSuggestions: GenerateAISuggestionsUseCase(aiService),
    generateExplanation: GenerateAIExplanationUseCase(aiService, scoringService),
    detectIssues: DetectFactorIssuesUseCase(aiService),
  );
});

/// Container class for decision management use cases
/// 
/// This class groups related decision use cases together for easier
/// dependency injection and management.
class DecisionUseCases {
  final CreateDecisionUseCase createDecision;
  final UpdateDecisionUseCase updateDecision;
  final DeleteDecisionUseCase deleteDecision;
  final GetUserDecisionsUseCase getUserDecisions;
  
  const DecisionUseCases({
    required this.createDecision,
    required this.updateDecision,
    required this.deleteDecision,
    required this.getUserDecisions,
  });
}

/// Container class for AI integration use cases
/// 
/// This class groups related AI use cases together for easier
/// dependency injection and management.
class AIUseCases {
  final GenerateAISuggestionsUseCase generateSuggestions;
  final GenerateAIExplanationUseCase generateExplanation;
  final DetectFactorIssuesUseCase detectIssues;
  
  const AIUseCases({
    required this.generateSuggestions,
    required this.generateExplanation,
    required this.detectIssues,
  });
}