import '../entities/decision.dart';
import '../repositories/decision_repository.dart';

/// Use case for creating new decisions with validation.
/// 
/// This use case handles the business logic for creating decisions,
/// including validation, ID generation, and persistence.
/// It ensures that only valid decisions are created and stored.
class CreateDecisionUseCase {
  final DecisionRepository _repository;

  const CreateDecisionUseCase(this._repository);

  /// Creates a new decision with validation.
  /// 
  /// [title] - The title of the decision (must not be empty)
  /// [userId] - The ID of the user creating the decision
  /// 
  /// Returns the created decision with generated ID and timestamps.
  /// 
  /// Throws [ArgumentError] if the title is empty or userId is invalid.
  /// Throws [Exception] if the creation fails due to repository errors.
  Future<Decision> execute({
    required String title,
    required String userId,
  }) async {
    // Validate input parameters
    if (title.trim().isEmpty) {
      throw ArgumentError('Decision title cannot be empty');
    }
    
    if (userId.trim().isEmpty) {
      throw ArgumentError('User ID cannot be empty');
    }

    // Create decision with current timestamp
    final now = DateTime.now();
    final decision = Decision(
      id: '', // Repository will generate the ID
      title: title.trim(),
      userId: userId,
      options: [], // Start with empty options list
      createdAt: now,
      updatedAt: now,
    );

    // Validate the decision entity
    final validationError = decision.validate();
    if (validationError != null) {
      throw ArgumentError('Invalid decision: $validationError');
    }

    // Persist the decision
    return await _repository.createDecision(decision);
  }
}