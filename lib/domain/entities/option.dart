import 'package:equatable/equatable.dart';
import 'factor.dart';

/// Represents an option (possible choice) within a decision.
/// 
/// An option contains a title and a list of factors that are used to calculate
/// the option's score using the formula: sum(weight * impact) for all factors.
class Option extends Equatable {
  /// Unique identifier for the option
  final String id;
  
  /// Title/name of the option
  final String title;
  
  /// List of factors (considerations) for this option
  final List<Factor> factors;

  const Option({
    required this.id,
    required this.title,
    required this.factors,
  });

  /// Creates a copy of this option with the given fields replaced with new values
  Option copyWith({
    String? id,
    String? title,
    List<Factor>? factors,
  }) {
    return Option(
      id: id ?? this.id,
      title: title ?? this.title,
      factors: factors ?? this.factors,
    );
  }

  /// Validates the option according to business rules
  /// 
  /// Returns null if valid, otherwise returns an error message
  String? validate() {
    if (title.trim().isEmpty) {
      return 'Option title cannot be empty';
    }
    
    // Validate all factors
    for (final factor in factors) {
      final factorError = factor.validate();
      if (factorError != null) {
        return 'Invalid factor: $factorError';
      }
    }
    
    return null;
  }

  /// Returns true if this option is valid according to business rules
  bool get isValid => validate() == null;

  /// Calculates the total score for this option using the formula: sum(weight * impact)
  int get calculatedScore {
    return factors.fold(0, (sum, factor) => sum + factor.scoreContribution);
  }

  /// Returns the number of pro factors (impact = +1)
  int get proFactorCount => factors.where((f) => f.impact == 1).length;

  /// Returns the number of con factors (impact = -1)
  int get conFactorCount => factors.where((f) => f.impact == -1).length;

  /// Returns all pro factors
  List<Factor> get proFactors => factors.where((f) => f.impact == 1).toList();

  /// Returns all con factors
  List<Factor> get conFactors => factors.where((f) => f.impact == -1).toList();

  /// Adds a factor to this option and returns a new Option instance
  Option addFactor(Factor factor) {
    return copyWith(factors: [...factors, factor]);
  }

  /// Removes a factor by ID and returns a new Option instance
  Option removeFactor(String factorId) {
    return copyWith(
      factors: factors.where((f) => f.id != factorId).toList(),
    );
  }

  /// Updates a factor by ID and returns a new Option instance
  Option updateFactor(String factorId, Factor updatedFactor) {
    return copyWith(
      factors: factors.map((f) => f.id == factorId ? updatedFactor : f).toList(),
    );
  }

  @override
  List<Object?> get props => [id, title, factors];

  /// Converts this option to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'factors': factors.map((factor) => factor.toJson()).toList(),
    };
  }

  /// Creates an Option from a JSON map
  factory Option.fromJson(Map<String, dynamic> json) {
    return Option(
      id: json['id'] as String,
      title: json['title'] as String,
      factors: (json['factors'] as List<dynamic>)
          .map((factorJson) => Factor.fromJson(factorJson as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  String toString() {
    return 'Option(id: $id, title: $title, factors: ${factors.length}, score: $calculatedScore)';
  }
}