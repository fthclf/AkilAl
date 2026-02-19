import '../repositories/decision_repository.dart';
import 'exceptions.dart';

/// Use case for deleting decisions with proper cleanup.
/// 
/// This use case handles the business logic for deleting decisions,
/// including validation and cleanup operations.
/// It ensures that decisions are properly removed from storage.
class DeleteDecisionUseCase {
  final DecisionRepository _repository;

  const DeleteDecisionUseCase(this._repository);

  /// Deletes a decision by ID with proper cleanup.
  /// 
  /// [decisionId] - The ID of the decision to delete
  /// [userId] - The ID of the user requesting the deletion (for authorization)
  /// 
  /// Completes successfully if the decision was deleted or didn't exist.
  /// 
  /// Throws [ArgumentError] if the decision ID or user ID is empty.
  /// Throws [UnauthorizedError] if the user doesn't own the decision.
  /// Throws [Exception] if the deletion fails due to repository errors.
  Future<void> execute({
    required String decisionId,
    required String userId,
  }) async {
    // Validate input parameters
    if (decisionId.trim().isEmpty) {
      throw ArgumentError('Decision ID cannot be empty');
    }
    
    if (userId.trim().isEmpty) {
      throw ArgumentError('User ID cannot be empty');
    }

    // Check if the decision exists and verify ownership
    final exists = await _repository.decisionExists(decisionId);
    if (exists) {
      final decision = await _repository.getDecision(decisionId);
      
      // Verify that the user owns this decision
      if (decision.userId != userId) {
        throw UnauthorizedError('User $userId is not authorized to delete decision $decisionId');
      }
    }

    // Delete the decision (repository handles non-existent decisions gracefully)
    await _repository.deleteDecision(decisionId);
  }

  /// Deletes multiple decisions by their IDs.
  /// 
  /// [decisionIds] - List of decision IDs to delete
  /// [userId] - The ID of the user requesting the deletion
  /// 
  /// Returns a list of decision IDs that were successfully deleted.
  /// Failed deletions are logged but don't stop the process.
  /// 
  /// Throws [ArgumentError] if the user ID is empty or decision IDs list is empty.
  Future<List<String>> executeMultiple({
    required List<String> decisionIds,
    required String userId,
  }) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError('User ID cannot be empty');
    }
    
    if (decisionIds.isEmpty) {
      throw ArgumentError('Decision IDs list cannot be empty');
    }

    final deletedIds = <String>[];
    
    for (final decisionId in decisionIds) {
      try {
        await execute(decisionId: decisionId, userId: userId);
        deletedIds.add(decisionId);
      } catch (e) {
        // Log the error but continue with other deletions
        // In a real app, you'd use a proper logging framework
        // ignore: avoid_print
        print('Failed to delete decision $decisionId: $e');
      }
    }
    
    return deletedIds;
  }

  /// Deletes all decisions for a user (used for account cleanup).
  /// 
  /// [userId] - The ID of the user whose decisions to delete
  /// 
  /// Returns the number of decisions that were deleted.
  /// 
  /// Throws [ArgumentError] if the user ID is empty.
  /// Throws [Exception] if the operation fails due to repository errors.
  Future<int> deleteAllUserDecisions(String userId) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError('User ID cannot be empty');
    }

    // Get all user decisions
    final decisions = await _repository.getUserDecisions(userId);
    
    if (decisions.isEmpty) {
      return 0;
    }

    // Delete each decision
    int deletedCount = 0;
    for (final decision in decisions) {
      try {
        await _repository.deleteDecision(decision.id);
        deletedCount++;
      } catch (e) {
        // Log the error but continue with other deletions
        // ignore: avoid_print
        print('Failed to delete decision ${decision.id}: $e');
      }
    }
    
    return deletedCount;
  }
}