import '../entities/decision.dart';
import '../repositories/decision_repository.dart';

/// Use case for retrieving user decisions with filtering capabilities.
/// 
/// This use case handles the business logic for retrieving and filtering
/// user decisions based on various criteria.
class GetUserDecisionsUseCase {
  final DecisionRepository _repository;

  const GetUserDecisionsUseCase(this._repository);

  /// Retrieves all decisions for a user.
  /// 
  /// [userId] - The ID of the user whose decisions to retrieve
  /// 
  /// Returns a list of decisions owned by the user.
  /// Returns an empty list if the user has no decisions.
  /// 
  /// Throws [ArgumentError] if the user ID is empty.
  /// Throws [Exception] if the retrieval fails due to repository errors.
  Future<List<Decision>> execute(String userId) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError('User ID cannot be empty');
    }

    return await _repository.getUserDecisions(userId);
  }

  /// Retrieves decisions for a user with filtering options.
  /// 
  /// [userId] - The ID of the user whose decisions to retrieve
  /// [filter] - Optional filter criteria
  /// 
  /// Returns a filtered list of decisions.
  /// 
  /// Throws [ArgumentError] if the user ID is empty.
  /// Throws [Exception] if the retrieval fails due to repository errors.
  Future<List<Decision>> executeWithFilter({
    required String userId,
    DecisionFilter? filter,
  }) async {
    final decisions = await execute(userId);
    
    if (filter == null) {
      return decisions;
    }
    
    return _applyFilter(decisions, filter);
  }

  /// Retrieves decisions sorted by the specified criteria.
  /// 
  /// [userId] - The ID of the user whose decisions to retrieve
  /// [sortBy] - The sorting criteria
  /// [ascending] - Whether to sort in ascending order (default: true)
  /// 
  /// Returns a sorted list of decisions.
  /// 
  /// Throws [ArgumentError] if the user ID is empty.
  /// Throws [Exception] if the retrieval fails due to repository errors.
  Future<List<Decision>> executeWithSorting({
    required String userId,
    required DecisionSortBy sortBy,
    bool ascending = true,
  }) async {
    final decisions = await execute(userId);
    
    return _sortDecisions(decisions, sortBy, ascending);
  }

  /// Searches for decisions by title.
  /// 
  /// [userId] - The ID of the user whose decisions to search
  /// [searchTerm] - The search term to match against decision titles
  /// [caseSensitive] - Whether the search should be case sensitive (default: false)
  /// 
  /// Returns a list of decisions whose titles contain the search term.
  /// 
  /// Throws [ArgumentError] if the user ID or search term is empty.
  /// Throws [Exception] if the search fails due to repository errors.
  Future<List<Decision>> searchByTitle({
    required String userId,
    required String searchTerm,
    bool caseSensitive = false,
  }) async {
    if (searchTerm.trim().isEmpty) {
      throw ArgumentError('Search term cannot be empty');
    }

    final decisions = await execute(userId);
    final term = caseSensitive ? searchTerm : searchTerm.toLowerCase();
    
    return decisions.where((decision) {
      final title = caseSensitive ? decision.title : decision.title.toLowerCase();
      return title.contains(term);
    }).toList();
  }

  /// Gets recent decisions (created within the specified number of days).
  /// 
  /// [userId] - The ID of the user whose decisions to retrieve
  /// [days] - Number of days to look back (default: 7)
  /// 
  /// Returns a list of recent decisions.
  /// 
  /// Throws [ArgumentError] if the user ID is empty or days is negative.
  /// Throws [Exception] if the retrieval fails due to repository errors.
  Future<List<Decision>> getRecentDecisions({
    required String userId,
    int days = 7,
  }) async {
    if (days < 0) {
      throw ArgumentError('Days must be non-negative');
    }

    final decisions = await execute(userId);
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    
    return decisions.where((decision) => 
      decision.createdAt.isAfter(cutoffDate)
    ).toList();
  }

  /// Gets decisions that have been updated recently.
  /// 
  /// [userId] - The ID of the user whose decisions to retrieve
  /// [days] - Number of days to look back (default: 7)
  /// 
  /// Returns a list of recently updated decisions.
  /// 
  /// Throws [ArgumentError] if the user ID is empty or days is negative.
  /// Throws [Exception] if the retrieval fails due to repository errors.
  Future<List<Decision>> getRecentlyUpdatedDecisions({
    required String userId,
    int days = 7,
  }) async {
    if (days < 0) {
      throw ArgumentError('Days must be non-negative');
    }

    final decisions = await execute(userId);
    final cutoffDate = DateTime.now().subtract(Duration(days: days));
    
    return decisions.where((decision) => 
      decision.updatedAt.isAfter(cutoffDate)
    ).toList();
  }

  /// Applies filter criteria to a list of decisions.
  List<Decision> _applyFilter(List<Decision> decisions, DecisionFilter filter) {
    var filtered = decisions;
    
    // Filter by minimum options count
    if (filter.minOptionsCount != null) {
      filtered = filtered.where((d) => 
        d.options.length >= filter.minOptionsCount!
      ).toList();
    }
    
    // Filter by maximum options count
    if (filter.maxOptionsCount != null) {
      filtered = filtered.where((d) => 
        d.options.length <= filter.maxOptionsCount!
      ).toList();
    }
    
    // Filter by minimum factors count
    if (filter.minFactorsCount != null) {
      filtered = filtered.where((d) {
        final totalFactors = d.options.fold(0, (sum, option) => sum + option.factors.length);
        return totalFactors >= filter.minFactorsCount!;
      }).toList();
    }
    
    // Filter by date range
    if (filter.createdAfter != null) {
      filtered = filtered.where((d) => 
        d.createdAt.isAfter(filter.createdAfter!)
      ).toList();
    }
    
    if (filter.createdBefore != null) {
      filtered = filtered.where((d) => 
        d.createdAt.isBefore(filter.createdBefore!)
      ).toList();
    }
    
    // Filter by completion status (has options with factors)
    if (filter.hasFactors != null) {
      filtered = filtered.where((d) {
        final hasAnyFactors = d.options.any((option) => option.factors.isNotEmpty);
        return hasAnyFactors == filter.hasFactors!;
      }).toList();
    }
    
    return filtered;
  }

  /// Sorts decisions based on the specified criteria.
  List<Decision> _sortDecisions(List<Decision> decisions, DecisionSortBy sortBy, bool ascending) {
    final sorted = List<Decision>.from(decisions);
    
    switch (sortBy) {
      case DecisionSortBy.title:
        sorted.sort((a, b) => ascending 
          ? a.title.compareTo(b.title)
          : b.title.compareTo(a.title));
        break;
        
      case DecisionSortBy.createdAt:
        sorted.sort((a, b) => ascending 
          ? a.createdAt.compareTo(b.createdAt)
          : b.createdAt.compareTo(a.createdAt));
        break;
        
      case DecisionSortBy.updatedAt:
        sorted.sort((a, b) => ascending 
          ? a.updatedAt.compareTo(b.updatedAt)
          : b.updatedAt.compareTo(a.updatedAt));
        break;
        
      case DecisionSortBy.optionsCount:
        sorted.sort((a, b) => ascending 
          ? a.options.length.compareTo(b.options.length)
          : b.options.length.compareTo(a.options.length));
        break;
        
      case DecisionSortBy.factorsCount:
        sorted.sort((a, b) {
          final aFactors = a.options.fold(0, (sum, option) => sum + option.factors.length);
          final bFactors = b.options.fold(0, (sum, option) => sum + option.factors.length);
          return ascending 
            ? aFactors.compareTo(bFactors)
            : bFactors.compareTo(aFactors);
        });
        break;
    }
    
    return sorted;
  }
}

/// Filter criteria for decision queries.
class DecisionFilter {
  final int? minOptionsCount;
  final int? maxOptionsCount;
  final int? minFactorsCount;
  final DateTime? createdAfter;
  final DateTime? createdBefore;
  final bool? hasFactors;

  const DecisionFilter({
    this.minOptionsCount,
    this.maxOptionsCount,
    this.minFactorsCount,
    this.createdAfter,
    this.createdBefore,
    this.hasFactors,
  });
}

/// Sorting criteria for decisions.
enum DecisionSortBy {
  title,
  createdAt,
  updatedAt,
  optionsCount,
  factorsCount,
}