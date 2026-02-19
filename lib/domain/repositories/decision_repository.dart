import '../entities/decision.dart';

/// Abstract repository interface for decision data operations.
/// 
/// This interface defines the contract for decision data persistence and retrieval.
/// Implementations should handle data storage, caching, and synchronization.
/// All methods should handle errors gracefully and provide meaningful error messages.
abstract class DecisionRepository {
  /// Retrieves all decisions for a specific user.
  /// 
  /// [userId] - The ID of the user whose decisions to retrieve
  /// 
  /// Returns a list of decisions owned by the user.
  /// Returns an empty list if the user has no decisions.
  /// 
  /// Throws [Exception] if the operation fails due to network, authentication,
  /// or other system errors.
  Future<List<Decision>> getUserDecisions(String userId);

  /// Creates a new decision and persists it to storage.
  /// 
  /// [decision] - The decision to create. Must be valid according to business rules.
  /// 
  /// Returns the created decision with any server-generated fields populated
  /// (such as timestamps or IDs if not provided).
  /// 
  /// Throws [ArgumentError] if the decision is invalid.
  /// Throws [Exception] if the operation fails due to network, authentication,
  /// or other system errors.
  Future<Decision> createDecision(Decision decision);

  /// Updates an existing decision in storage.
  /// 
  /// [decision] - The decision to update. Must exist and be valid.
  /// 
  /// Returns the updated decision with refreshed timestamps.
  /// 
  /// Throws [ArgumentError] if the decision is invalid.
  /// Throws [StateError] if the decision doesn't exist.
  /// Throws [Exception] if the operation fails due to network, authentication,
  /// or other system errors.
  Future<Decision> updateDecision(Decision decision);

  /// Deletes a decision from storage.
  /// 
  /// [decisionId] - The ID of the decision to delete
  /// 
  /// Completes successfully if the decision was deleted or didn't exist.
  /// 
  /// Throws [Exception] if the operation fails due to network, authentication,
  /// or other system errors.
  Future<void> deleteDecision(String decisionId);

  /// Retrieves a specific decision by ID.
  /// 
  /// [decisionId] - The ID of the decision to retrieve
  /// 
  /// Returns the decision if found.
  /// 
  /// Throws [StateError] if the decision doesn't exist.
  /// Throws [Exception] if the operation fails due to network, authentication,
  /// or other system errors.
  Future<Decision> getDecision(String decisionId);

  /// Provides a real-time stream of updates for a specific decision.
  /// 
  /// [decisionId] - The ID of the decision to watch
  /// 
  /// Returns a stream that emits the decision whenever it changes.
  /// The stream will emit an error if the decision is deleted or access is denied.
  /// 
  /// Throws [StateError] if the decision doesn't exist initially.
  /// The stream may emit errors for network, authentication, or other system issues.
  Stream<Decision> watchDecision(String decisionId);

  /// Checks if a decision exists and is accessible to the current user.
  /// 
  /// [decisionId] - The ID of the decision to check
  /// 
  /// Returns true if the decision exists and is accessible, false otherwise.
  /// 
  /// Throws [Exception] if the operation fails due to network, authentication,
  /// or other system errors.
  Future<bool> decisionExists(String decisionId);
}