import '../entities/decision.dart';
import '../entities/option.dart';
import '../repositories/decision_repository.dart';

/// Use case for updating existing decisions with change detection.
/// 
/// This use case handles the business logic for updating decisions,
/// including validation, change detection, and persistence.
/// It ensures that only valid changes are applied and persisted.
class UpdateDecisionUseCase {
  final DecisionRepository _repository;

  const UpdateDecisionUseCase(this._repository);

  /// Updates an existing decision with validation and change detection.
  /// 
  /// [decision] - The decision to update with new values
  /// 
  /// Returns the updated decision with refreshed timestamp.
  /// 
  /// Throws [ArgumentError] if the decision is invalid.
  /// Throws [StateError] if the decision doesn't exist.
  /// Throws [Exception] if the update fails due to repository errors.
  Future<Decision> execute(Decision decision) async {
    // Validate the decision entity
    final validationError = decision.validate();
    if (validationError != null) {
      throw ArgumentError('Invalid decision: $validationError');
    }

    // Check if the decision exists
    final exists = await _repository.decisionExists(decision.id);
    if (!exists) {
      throw StateError('Decision with ID ${decision.id} does not exist');
    }

    // Get the current decision to detect changes
    final currentDecision = await _repository.getDecision(decision.id);
    
    // Check if there are actual changes
    if (_hasChanges(currentDecision, decision)) {
      // Update the timestamp and persist
      final updatedDecision = decision.copyWith(updatedAt: DateTime.now());
      return await _repository.updateDecision(updatedDecision);
    } else {
      // No changes detected, return the current decision
      return currentDecision;
    }
  }

  /// Updates only the title of a decision.
  /// 
  /// [decisionId] - The ID of the decision to update
  /// [newTitle] - The new title for the decision
  /// 
  /// Returns the updated decision.
  /// 
  /// Throws [ArgumentError] if the title is empty.
  /// Throws [StateError] if the decision doesn't exist.
  /// Throws [Exception] if the update fails due to repository errors.
  Future<Decision> updateTitle({
    required String decisionId,
    required String newTitle,
  }) async {
    if (newTitle.trim().isEmpty) {
      throw ArgumentError('Decision title cannot be empty');
    }

    final currentDecision = await _repository.getDecision(decisionId);
    final updatedDecision = currentDecision.updateTitle(newTitle.trim());
    
    return await execute(updatedDecision);
  }

  /// Adds an option to a decision.
  /// 
  /// [decisionId] - The ID of the decision to update
  /// [option] - The option to add
  /// 
  /// Returns the updated decision.
  /// 
  /// Throws [ArgumentError] if the option is invalid.
  /// Throws [StateError] if the decision doesn't exist.
  /// Throws [Exception] if the update fails due to repository errors.
  Future<Decision> addOption({
    required String decisionId,
    required Option option,
  }) async {
    final optionError = option.validate();
    if (optionError != null) {
      throw ArgumentError('Invalid option: $optionError');
    }

    final currentDecision = await _repository.getDecision(decisionId);
    final updatedDecision = currentDecision.addOption(option);
    
    return await execute(updatedDecision);
  }

  /// Removes an option from a decision.
  /// 
  /// [decisionId] - The ID of the decision to update
  /// [optionId] - The ID of the option to remove
  /// 
  /// Returns the updated decision.
  /// 
  /// Throws [StateError] if the decision doesn't exist.
  /// Throws [Exception] if the update fails due to repository errors.
  Future<Decision> removeOption({
    required String decisionId,
    required String optionId,
  }) async {
    final currentDecision = await _repository.getDecision(decisionId);
    final updatedDecision = currentDecision.removeOption(optionId);
    
    return await execute(updatedDecision);
  }

  /// Updates an option in a decision.
  /// 
  /// [decisionId] - The ID of the decision to update
  /// [optionId] - The ID of the option to update
  /// [updatedOption] - The updated option data
  /// 
  /// Returns the updated decision.
  /// 
  /// Throws [ArgumentError] if the option is invalid.
  /// Throws [StateError] if the decision doesn't exist.
  /// Throws [Exception] if the update fails due to repository errors.
  Future<Decision> updateOption({
    required String decisionId,
    required String optionId,
    required Option updatedOption,
  }) async {
    final optionError = updatedOption.validate();
    if (optionError != null) {
      throw ArgumentError('Invalid option: $optionError');
    }

    final currentDecision = await _repository.getDecision(decisionId);
    final updatedDecision = currentDecision.updateOption(optionId, updatedOption);
    
    return await execute(updatedDecision);
  }

  /// Detects if there are meaningful changes between two decisions.
  /// 
  /// [current] - The current decision
  /// [updated] - The updated decision
  /// 
  /// Returns true if there are changes that warrant an update.
  bool _hasChanges(Decision current, Decision updated) {
    // Check title changes
    if (current.title != updated.title) return true;
    
    // Check options count changes
    if (current.options.length != updated.options.length) return true;
    
    // Check individual options for changes
    for (int i = 0; i < current.options.length; i++) {
      final currentOption = current.options[i];
      final updatedOption = updated.options.firstWhere(
        (o) => o.id == currentOption.id,
        orElse: () => throw StateError('Option ${currentOption.id} not found in updated decision'),
      );
      
      if (_hasOptionChanges(currentOption, updatedOption)) {
        return true;
      }
    }
    
    return false;
  }

  /// Detects if there are meaningful changes between two options.
  /// 
  /// [current] - The current option
  /// [updated] - The updated option
  /// 
  /// Returns true if there are changes that warrant an update.
  bool _hasOptionChanges(Option current, Option updated) {
    // Check title changes
    if (current.title != updated.title) return true;
    
    // Check factors count changes
    if (current.factors.length != updated.factors.length) return true;
    
    // Check individual factors for changes
    for (int i = 0; i < current.factors.length; i++) {
      final currentFactor = current.factors[i];
      final updatedFactor = updated.factors.firstWhere(
        (f) => f.id == currentFactor.id,
        orElse: () => throw StateError('Factor ${currentFactor.id} not found in updated option'),
      );
      
      if (currentFactor.description != updatedFactor.description ||
          currentFactor.weight != updatedFactor.weight ||
          currentFactor.impact != updatedFactor.impact) {
        return true;
      }
    }
    
    return false;
  }
}