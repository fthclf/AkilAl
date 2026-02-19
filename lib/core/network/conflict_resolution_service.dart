/// Conflict resolution service for handling concurrent edits in offline scenarios
/// 
/// This service provides strategies for resolving conflicts when the same decision
/// is modified both locally (while offline) and remotely (by other clients or sessions).
/// It implements various merge strategies and provides user-friendly conflict resolution.
library;

import '../../domain/entities/decision.dart';
import '../../domain/entities/option.dart';
import '../../domain/entities/factor.dart';

/// Service for resolving conflicts between local and remote decision changes
class ConflictResolutionService {
  /// Resolves conflicts between local and remote versions of a decision
  /// 
  /// [localDecision] - The locally modified version
  /// [remoteDecision] - The version from the server
  /// [strategy] - The strategy to use for conflict resolution
  /// 
  /// Returns a [ConflictResolution] containing the merged decision and conflict details
  ConflictResolution resolveDecisionConflict({
    required Decision localDecision,
    required Decision remoteDecision,
    ConflictResolutionStrategy strategy = ConflictResolutionStrategy.smartMerge,
  }) {
    // Validate that we're dealing with the same decision
    if (localDecision.id != remoteDecision.id) {
      throw ArgumentError('Cannot resolve conflicts between different decisions');
    }
    
    final conflicts = <ConflictDetail>[];
    Decision resolvedDecision = localDecision;
    
    // Resolve title conflicts
    if (localDecision.title != remoteDecision.title) {
      final titleResolution = _resolveTitleConflict(
        localDecision.title,
        remoteDecision.title,
        strategy,
      );
      conflicts.add(ConflictDetail(
        type: ConflictType.titleChange,
        localValue: localDecision.title,
        remoteValue: remoteDecision.title,
        resolvedValue: titleResolution,
        description: 'Decision title was changed both locally and remotely',
      ));
      resolvedDecision = resolvedDecision.copyWith(title: titleResolution);
    }
    
    // Resolve option conflicts
    final optionResolution = _resolveOptionConflicts(
      localDecision.options,
      remoteDecision.options,
      strategy,
    );
    conflicts.addAll(optionResolution.conflicts);
    resolvedDecision = resolvedDecision.copyWith(options: optionResolution.options);
    
    // Use the most recent timestamp
    final resolvedUpdatedAt = localDecision.updatedAt.isAfter(remoteDecision.updatedAt)
        ? localDecision.updatedAt
        : remoteDecision.updatedAt;
    resolvedDecision = resolvedDecision.copyWith(updatedAt: resolvedUpdatedAt);
    
    return ConflictResolution(
      resolvedDecision: resolvedDecision,
      conflicts: conflicts,
      strategy: strategy,
      hasConflicts: conflicts.isNotEmpty,
    );
  }
  
  /// Resolves title conflicts between local and remote versions
  String _resolveTitleConflict(
    String localTitle,
    String remoteTitle,
    ConflictResolutionStrategy strategy,
  ) {
    switch (strategy) {
      case ConflictResolutionStrategy.localWins:
        return localTitle;
      case ConflictResolutionStrategy.remoteWins:
        return remoteTitle;
      case ConflictResolutionStrategy.smartMerge:
        // For titles, prefer the longer, more descriptive version
        if (localTitle.length > remoteTitle.length) {
          return localTitle;
        } else if (remoteTitle.length > localTitle.length) {
          return remoteTitle;
        } else {
          // Same length, prefer local (user's current work)
          return localTitle;
        }
      case ConflictResolutionStrategy.userChoice:
        // This would require user input in a real implementation
        // For now, default to local
        return localTitle;
    }
  }
  
  /// Resolves conflicts between option lists
  OptionResolution _resolveOptionConflicts(
    List<Option> localOptions,
    List<Option> remoteOptions,
    ConflictResolutionStrategy strategy,
  ) {
    final conflicts = <ConflictDetail>[];
    final resolvedOptions = <Option>[];
    
    // Create maps for easier lookup
    final localOptionsMap = {for (final option in localOptions) option.id: option};
    final remoteOptionsMap = {for (final option in remoteOptions) option.id: option};
    
    // Get all unique option IDs
    final allOptionIds = {...localOptionsMap.keys, ...remoteOptionsMap.keys};
    
    for (final optionId in allOptionIds) {
      final localOption = localOptionsMap[optionId];
      final remoteOption = remoteOptionsMap[optionId];
      
      if (localOption != null && remoteOption != null) {
        // Option exists in both versions - check for conflicts
        if (localOption != remoteOption) {
          final optionResolution = _resolveOptionConflict(
            localOption,
            remoteOption,
            strategy,
          );
          conflicts.addAll(optionResolution.conflicts);
          resolvedOptions.add(optionResolution.option);
        } else {
          // No conflict, options are identical
          resolvedOptions.add(localOption);
        }
      } else if (localOption != null) {
        // Option only exists locally (added offline)
        conflicts.add(ConflictDetail(
          type: ConflictType.optionAdded,
          localValue: localOption.title,
          remoteValue: null,
          resolvedValue: localOption.title,
          description: 'Option "${localOption.title}" was added locally',
        ));
        resolvedOptions.add(localOption);
      } else if (remoteOption != null) {
        // Option only exists remotely (added by another client)
        conflicts.add(ConflictDetail(
          type: ConflictType.optionAdded,
          localValue: null,
          remoteValue: remoteOption.title,
          resolvedValue: remoteOption.title,
          description: 'Option "${remoteOption.title}" was added remotely',
        ));
        resolvedOptions.add(remoteOption);
      }
    }
    
    return OptionResolution(
      options: resolvedOptions,
      conflicts: conflicts,
    );
  }
  
  /// Resolves conflicts between two versions of the same option
  SingleOptionResolution _resolveOptionConflict(
    Option localOption,
    Option remoteOption,
    ConflictResolutionStrategy strategy,
  ) {
    final conflicts = <ConflictDetail>[];
    Option resolvedOption = localOption;
    
    // Resolve title conflicts
    if (localOption.title != remoteOption.title) {
      final titleResolution = _resolveTitleConflict(
        localOption.title,
        remoteOption.title,
        strategy,
      );
      conflicts.add(ConflictDetail(
        type: ConflictType.optionTitleChange,
        localValue: localOption.title,
        remoteValue: remoteOption.title,
        resolvedValue: titleResolution,
        description: 'Option title was changed both locally and remotely',
      ));
      resolvedOption = resolvedOption.copyWith(title: titleResolution);
    }
    
    // Resolve factor conflicts
    final factorResolution = _resolveFactorConflicts(
      localOption.factors,
      remoteOption.factors,
      strategy,
    );
    conflicts.addAll(factorResolution.conflicts);
    resolvedOption = resolvedOption.copyWith(factors: factorResolution.factors);
    
    return SingleOptionResolution(
      option: resolvedOption,
      conflicts: conflicts,
    );
  }
  
  /// Resolves conflicts between factor lists
  FactorResolution _resolveFactorConflicts(
    List<Factor> localFactors,
    List<Factor> remoteFactors,
    ConflictResolutionStrategy strategy,
  ) {
    final conflicts = <ConflictDetail>[];
    final resolvedFactors = <Factor>[];
    
    // Create maps for easier lookup
    final localFactorsMap = {for (final factor in localFactors) factor.id: factor};
    final remoteFactorsMap = {for (final factor in remoteFactors) factor.id: factor};
    
    // Get all unique factor IDs
    final allFactorIds = {...localFactorsMap.keys, ...remoteFactorsMap.keys};
    
    for (final factorId in allFactorIds) {
      final localFactor = localFactorsMap[factorId];
      final remoteFactor = remoteFactorsMap[factorId];
      
      if (localFactor != null && remoteFactor != null) {
        // Factor exists in both versions - check for conflicts
        if (localFactor != remoteFactor) {
          final resolvedFactor = _resolveFactorConflict(
            localFactor,
            remoteFactor,
            strategy,
          );
          conflicts.add(ConflictDetail(
            type: ConflictType.factorChange,
            localValue: _factorToString(localFactor),
            remoteValue: _factorToString(remoteFactor),
            resolvedValue: _factorToString(resolvedFactor),
            description: 'Factor "${localFactor.description}" was modified both locally and remotely',
          ));
          resolvedFactors.add(resolvedFactor);
        } else {
          // No conflict, factors are identical
          resolvedFactors.add(localFactor);
        }
      } else if (localFactor != null) {
        // Factor only exists locally (added offline)
        conflicts.add(ConflictDetail(
          type: ConflictType.factorAdded,
          localValue: _factorToString(localFactor),
          remoteValue: null,
          resolvedValue: _factorToString(localFactor),
          description: 'Factor "${localFactor.description}" was added locally',
        ));
        resolvedFactors.add(localFactor);
      } else if (remoteFactor != null) {
        // Factor only exists remotely (added by another client)
        conflicts.add(ConflictDetail(
          type: ConflictType.factorAdded,
          localValue: null,
          remoteValue: _factorToString(remoteFactor),
          resolvedValue: _factorToString(remoteFactor),
          description: 'Factor "${remoteFactor.description}" was added remotely',
        ));
        resolvedFactors.add(remoteFactor);
      }
    }
    
    return FactorResolution(
      factors: resolvedFactors,
      conflicts: conflicts,
    );
  }
  
  /// Resolves conflicts between two versions of the same factor
  Factor _resolveFactorConflict(
    Factor localFactor,
    Factor remoteFactor,
    ConflictResolutionStrategy strategy,
  ) {
    switch (strategy) {
      case ConflictResolutionStrategy.localWins:
        return localFactor;
      case ConflictResolutionStrategy.remoteWins:
        return remoteFactor;
      case ConflictResolutionStrategy.smartMerge:
        // Smart merge: prefer the version with higher weight or more detailed description
        if (localFactor.weight != remoteFactor.weight) {
          // Prefer higher weight (more important)
          return localFactor.weight > remoteFactor.weight ? localFactor : remoteFactor;
        } else if (localFactor.description.length != remoteFactor.description.length) {
          // Prefer longer, more detailed description
          return localFactor.description.length > remoteFactor.description.length 
              ? localFactor : remoteFactor;
        } else {
          // Same weight and description length, prefer local (user's current work)
          return localFactor;
        }
      case ConflictResolutionStrategy.userChoice:
        // This would require user input in a real implementation
        // For now, default to local
        return localFactor;
    }
  }
  
  /// Converts a factor to a string representation for conflict reporting
  String _factorToString(Factor factor) {
    final impactStr = factor.impact == 1 ? 'Pro' : 'Con';
    return '${factor.description} (Weight: ${factor.weight}, Impact: $impactStr)';
  }
  
  /// Checks if two decisions have conflicts that require resolution
  bool hasConflicts(Decision localDecision, Decision remoteDecision) {
    if (localDecision.id != remoteDecision.id) {
      return false; // Different decisions, no conflict
    }
    
    // Check for title conflicts
    if (localDecision.title != remoteDecision.title) {
      return true;
    }
    
    // Check for option conflicts
    if (localDecision.options.length != remoteDecision.options.length) {
      return true;
    }
    
    // Check each option for conflicts
    final localOptionsMap = {for (final option in localDecision.options) option.id: option};
    final remoteOptionsMap = {for (final option in remoteDecision.options) option.id: option};
    
    for (final optionId in localOptionsMap.keys) {
      final localOption = localOptionsMap[optionId];
      final remoteOption = remoteOptionsMap[optionId];
      
      if (remoteOption == null || localOption != remoteOption) {
        return true;
      }
    }
    
    return false;
  }
}

/// Strategies for resolving conflicts
enum ConflictResolutionStrategy {
  /// Always prefer the local version
  localWins,
  
  /// Always prefer the remote version
  remoteWins,
  
  /// Intelligently merge changes based on content analysis
  smartMerge,
  
  /// Require user input to resolve conflicts
  userChoice,
}

/// Types of conflicts that can occur
enum ConflictType {
  titleChange,
  optionAdded,
  optionRemoved,
  optionTitleChange,
  factorAdded,
  factorRemoved,
  factorChange,
}

/// Details about a specific conflict
class ConflictDetail {
  final ConflictType type;
  final String? localValue;
  final String? remoteValue;
  final String resolvedValue;
  final String description;
  
  const ConflictDetail({
    required this.type,
    required this.localValue,
    required this.remoteValue,
    required this.resolvedValue,
    required this.description,
  });
  
  @override
  String toString() {
    return 'ConflictDetail(type: $type, description: $description, '
           'local: $localValue, remote: $remoteValue, resolved: $resolvedValue)';
  }
}

/// Result of conflict resolution
class ConflictResolution {
  final Decision resolvedDecision;
  final List<ConflictDetail> conflicts;
  final ConflictResolutionStrategy strategy;
  final bool hasConflicts;
  
  const ConflictResolution({
    required this.resolvedDecision,
    required this.conflicts,
    required this.strategy,
    required this.hasConflicts,
  });
  
  /// Gets a summary of the conflicts for user display
  String get conflictSummary {
    if (!hasConflicts) {
      return 'No conflicts detected';
    }
    
    final conflictCounts = <ConflictType, int>{};
    for (final conflict in conflicts) {
      conflictCounts[conflict.type] = (conflictCounts[conflict.type] ?? 0) + 1;
    }
    
    final summaryParts = <String>[];
    for (final entry in conflictCounts.entries) {
      final count = entry.value;
      final type = entry.key;
      final typeDescription = _getConflictTypeDescription(type, count);
      summaryParts.add('$count $typeDescription');
    }
    
    return summaryParts.join(', ');
  }
  
  String _getConflictTypeDescription(ConflictType type, int count) {
    final plural = count > 1;
    switch (type) {
      case ConflictType.titleChange:
        return plural ? 'title changes' : 'title change';
      case ConflictType.optionAdded:
        return plural ? 'options added' : 'option added';
      case ConflictType.optionRemoved:
        return plural ? 'options removed' : 'option removed';
      case ConflictType.optionTitleChange:
        return plural ? 'option title changes' : 'option title change';
      case ConflictType.factorAdded:
        return plural ? 'factors added' : 'factor added';
      case ConflictType.factorRemoved:
        return plural ? 'factors removed' : 'factor removed';
      case ConflictType.factorChange:
        return plural ? 'factor changes' : 'factor change';
    }
  }
}

/// Helper class for option resolution results
class OptionResolution {
  final List<Option> options;
  final List<ConflictDetail> conflicts;
  
  const OptionResolution({
    required this.options,
    required this.conflicts,
  });
}

/// Helper class for single option resolution results
class SingleOptionResolution {
  final Option option;
  final List<ConflictDetail> conflicts;
  
  const SingleOptionResolution({
    required this.option,
    required this.conflicts,
  });
}

/// Helper class for factor resolution results
class FactorResolution {
  final List<Factor> factors;
  final List<ConflictDetail> conflicts;
  
  const FactorResolution({
    required this.factors,
    required this.conflicts,
  });
}