import 'package:equatable/equatable.dart';

/// Represents a factor (consideration) for an option in a decision.
/// 
/// A factor has a description, weight (importance level 1-5), and impact (+1 for pro, -1 for con).
/// Factors are used to calculate option scores using the formula: sum(weight * impact).
class Factor extends Equatable {
  /// Unique identifier for the factor
  final String id;
  
  /// Description of the factor/consideration
  final String description;
  
  /// Weight indicating importance level (1-5, where 5 is most important)
  final int weight;
  
  /// Impact indicating whether this is a pro (+1) or con (-1)
  final int impact;

  const Factor({
    required this.id,
    required this.description,
    required this.weight,
    required this.impact,
  });

  /// Creates a copy of this factor with the given fields replaced with new values
  Factor copyWith({
    String? id,
    String? description,
    int? weight,
    int? impact,
  }) {
    return Factor(
      id: id ?? this.id,
      description: description ?? this.description,
      weight: weight ?? this.weight,
      impact: impact ?? this.impact,
    );
  }

  /// Validates the factor according to business rules
  /// 
  /// Returns null if valid, otherwise returns an error message
  String? validate() {
    if (description.trim().isEmpty) {
      return 'Factor description cannot be empty';
    }
    
    if (weight < 1 || weight > 5) {
      return 'Factor weight must be between 1 and 5 inclusive';
    }
    
    if (impact != 1 && impact != -1) {
      return 'Factor impact must be either +1 (pro) or -1 (con)';
    }
    
    return null;
  }

  /// Returns true if this factor is valid according to business rules
  bool get isValid => validate() == null;

  /// Calculates the contribution of this factor to an option's score
  int get scoreContribution => weight * impact;

  @override
  List<Object?> get props => [id, description, weight, impact];

  /// Converts this factor to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'description': description,
      'weight': weight,
      'impact': impact,
    };
  }

  /// Creates a Factor from a JSON map
  factory Factor.fromJson(Map<String, dynamic> json) {
    return Factor(
      id: json['id'] as String,
      description: json['description'] as String,
      weight: json['weight'] as int,
      impact: json['impact'] as int,
    );
  }

  @override
  String toString() {
    final impactStr = impact == 1 ? 'Pro' : 'Con';
    return 'Factor(id: $id, description: $description, weight: $weight, impact: $impactStr)';
  }
}