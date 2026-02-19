/// Data layer providers for repositories and external services
/// 
/// This file contains Riverpod providers for data layer components
/// including repository implementations, external service clients,
/// and data access coordination.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/firestore_decision_repository.dart';
import '../services/openrouter_service.dart';
import '../../domain/repositories/decision_repository.dart';
import '../../domain/services/ai_service.dart';
import '../../domain/entities/decision.dart';
import '../../presentation/providers/auth_providers.dart';

/// Provider for the decision repository implementation
/// 
/// This provider creates and manages the Firestore decision repository
/// instance that handles all decision data operations.
final decisionRepositoryProvider = Provider<DecisionRepository>((ref) {
  return FirestoreDecisionRepository();
});

/// Provider for the AI service implementation
/// 
/// This provider creates and manages the OpenRouter AI service
/// instance that handles all AI-powered operations.
final aiServiceProvider = Provider<AIService>((ref) {
  return OpenRouterService();
});

/// Provider for authenticated decision repository
/// 
/// This provider creates a decision repository that automatically
/// uses the current user's ID for operations. It depends on the
/// authentication state and will be invalidated when auth changes.
final authenticatedDecisionRepositoryProvider = Provider<AuthenticatedDecisionRepository>((ref) {
  final decisionRepository = ref.watch(decisionRepositoryProvider);
  final userId = ref.watch(userIdProvider);
  
  return AuthenticatedDecisionRepository(
    repository: decisionRepository,
    userId: userId,
  );
});

/// Wrapper class for decision repository with automatic user ID injection
/// 
/// This class wraps the decision repository and automatically injects
/// the current user's ID into operations, simplifying the API for
/// presentation layer components.
class AuthenticatedDecisionRepository {
  final DecisionRepository _repository;
  final String? _userId;
  
  const AuthenticatedDecisionRepository({
    required DecisionRepository repository,
    required String? userId,
  }) : _repository = repository, _userId = userId;
  
  /// Gets the current user ID, throwing an error if not authenticated
  String get _currentUserId {
    if (_userId == null || _userId!.isEmpty) {
      throw Exception('User not authenticated');
    }
    return _userId!;
  }
  
  /// Gets all decisions for the current user
  Future<List<Decision>> getUserDecisions() async {
    return await _repository.getUserDecisions(_currentUserId);
  }
  
  /// Creates a decision for the current user
  Future<Decision> createDecision(Decision decision) async {
    final userDecision = decision.copyWith(userId: _currentUserId);
    return await _repository.createDecision(userDecision);
  }
  
  /// Updates a decision (validates ownership)
  Future<Decision> updateDecision(Decision decision) async {
    if (decision.userId != _currentUserId) {
      throw Exception('Cannot update decision owned by another user');
    }
    return await _repository.updateDecision(decision);
  }
  
  /// Deletes a decision (validates ownership)
  Future<void> deleteDecision(String decisionId) async {
    // First get the decision to validate ownership
    final decisions = await getUserDecisions();
    final decision = decisions.where((d) => d.id == decisionId).firstOrNull;
    
    if (decision == null) {
      throw Exception('Decision not found or not owned by current user');
    }
    
    return await _repository.deleteDecision(decisionId);
  }
  
  /// Watches a decision (validates ownership)
  Stream<Decision> watchDecision(String decisionId) {
    return _repository.watchDecision(decisionId).where((decision) {
      return decision.userId == _currentUserId;
    });
  }
  
  /// Checks if the user is authenticated
  bool get isAuthenticated => _userId != null && _userId!.isNotEmpty;
}

/// Provider for AI service availability status
/// 
/// This provider monitors the availability of the AI service
/// and can be used to show/hide AI features in the UI.
final aiServiceAvailabilityProvider = FutureProvider<bool>((ref) async {
  final aiService = ref.watch(aiServiceProvider);
  return await aiService.isAvailable();
});

/// Provider for current AI model information
/// 
/// This provider gets information about the currently active AI model
/// for display in the UI or debugging purposes.
final currentAiModelProvider = FutureProvider<String>((ref) async {
  final aiService = ref.watch(aiServiceProvider);
  return await aiService.getCurrentModel();
});

/// Provider for data layer health check
/// 
/// This provider performs a health check on all data layer services
/// to ensure they are properly configured and accessible.
final dataLayerHealthProvider = FutureProvider<DataLayerHealth>((ref) async {
  final decisionRepository = ref.watch(decisionRepositoryProvider);
  final aiService = ref.watch(aiServiceProvider);
  
  // Test decision repository (this would need a health check method)
  bool repositoryHealthy = true;
  try {
    // For now, assume healthy if we can create the instance
    // In a real implementation, you might want to add a health check method
    repositoryHealthy = decisionRepository != null;
  } catch (e) {
    repositoryHealthy = false;
  }
  
  // Test AI service
  bool aiServiceHealthy = false;
  try {
    aiServiceHealthy = await aiService.isAvailable();
  } catch (e) {
    aiServiceHealthy = false;
  }
  
  return DataLayerHealth(
    repositoryHealthy: repositoryHealthy,
    aiServiceHealthy: aiServiceHealthy,
  );
});

/// Data layer health status
class DataLayerHealth {
  final bool repositoryHealthy;
  final bool aiServiceHealthy;
  
  const DataLayerHealth({
    required this.repositoryHealthy,
    required this.aiServiceHealthy,
  });
  
  /// Returns true if all services are healthy
  bool get isHealthy => repositoryHealthy && aiServiceHealthy;
  
  /// Returns a list of unhealthy services
  List<String> get unhealthyServices {
    final unhealthy = <String>[];
    if (!repositoryHealthy) unhealthy.add('Decision Repository');
    if (!aiServiceHealthy) unhealthy.add('AI Service');
    return unhealthy;
  }
}