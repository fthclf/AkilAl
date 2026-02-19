import 'package:equatable/equatable.dart';
import 'option.dart';

/// Represents a decision with multiple options that can be evaluated and compared.
/// 
/// A decision contains a title, user ID, list of options, and timestamps.
/// The decision serves as the root entity for the decision-making process.
class Decision extends Equatable {
  /// Unique identifier for the decision
  final String id;
  
  /// Title/name of the decision
  final String title;
  
  /// ID of the user who owns this decision
  final String userId;
  
  /// List of options (possible choices) for this decision
  final List<Option> options;
  
  /// When this decision was created
  final DateTime createdAt;
  
  /// When this decision was last updated
  final DateTime updatedAt;

  const Decision({
    required this.id,
    required this.title,
    required this.userId,
    required this.options,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a copy of this decision with the given fields replaced with new values
  Decision copyWith({
    String? id,
    String? title,
    String? userId,
    List<Option>? options,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Decision(
      id: id ?? this.id,
      title: title ?? this.title,
      userId: userId ?? this.userId,
      options: options ?? this.options,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Validates the decision according to business rules
  /// 
  /// Returns null if valid, otherwise returns an error message
  String? validate() {
    if (title.trim().isEmpty) {
      return 'Decision title cannot be empty';
    }
    
    if (userId.trim().isEmpty) {
      return 'Decision must have a valid user ID';
    }
    
    // Validate all options
    for (final option in options) {
      final optionError = option.validate();
      if (optionError != null) {
        return 'Invalid option: $optionError';
      }
    }
    
    return null;
  }

  /// Returns true if this decision is valid according to business rules
  bool get isValid => validate() == null;

  /// Returns the option with the highest calculated score
  /// Returns null if there are no options
  Option? get bestOption {
    if (options.isEmpty) return null;
    
    return options.reduce((a, b) => 
      a.calculatedScore >= b.calculatedScore ? a : b
    );
  }

  /// Returns the highest score among all options
  /// Returns 0 if there are no options
  int get highestScore {
    if (options.isEmpty) return 0;
    return options.map((o) => o.calculatedScore).reduce((a, b) => a > b ? a : b);
  }

  /// Returns the lowest score among all options
  /// Returns 0 if there are no options
  int get lowestScore {
    if (options.isEmpty) return 0;
    return options.map((o) => o.calculatedScore).reduce((a, b) => a < b ? a : b);
  }

  /// Returns true if multiple options share the highest score (tie situation)
  bool get hasTie {
    if (options.length < 2) return false;
    final maxScore = highestScore;
    return options.where((o) => o.calculatedScore == maxScore).length > 1;
  }

  /// Returns all options that have the highest score
  List<Option> get topOptions {
    if (options.isEmpty) return [];
    final maxScore = highestScore;
    return options.where((o) => o.calculatedScore == maxScore).toList();
  }

  /// Adds an option to this decision and returns a new Decision instance
  Decision addOption(Option option) {
    return copyWith(
      options: [...options, option],
      updatedAt: DateTime.now(),
    );
  }

  /// Removes an option by ID and returns a new Decision instance
  Decision removeOption(String optionId) {
    return copyWith(
      options: options.where((o) => o.id != optionId).toList(),
      updatedAt: DateTime.now(),
    );
  }

  /// Updates an option by ID and returns a new Decision instance
  Decision updateOption(String optionId, Option updatedOption) {
    return copyWith(
      options: options.map((o) => o.id == optionId ? updatedOption : o).toList(),
      updatedAt: DateTime.now(),
    );
  }

  /// Updates the decision title and returns a new Decision instance
  Decision updateTitle(String newTitle) {
    return copyWith(
      title: newTitle,
      updatedAt: DateTime.now(),
    );
  }

  /// Returns a summary of the decision for display purposes
  String get summary {
    final optionCount = options.length;
    final factorCount = options.fold(0, (sum, option) => sum + option.factors.length);
    return '$optionCount options, $factorCount total factors';
  }

  /// Converts this decision to a JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'userId': userId,
      'options': options.map((option) => option.toJson()).toList(),
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
    };
  }

  /// Creates a Decision from a JSON map
  factory Decision.fromJson(Map<String, dynamic> json) {
    return Decision(
      id: json['id'] as String,
      title: json['title'] as String,
      userId: json['userId'] as String,
      options: (json['options'] as List<dynamic>)
          .map((optionJson) => Option.fromJson(optionJson as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(json['updatedAt'] as int),
    );
  }

  @override
  List<Object?> get props => [id, title, userId, options, createdAt, updatedAt];

  @override
  String toString() {
    return 'Decision(id: $id, title: $title, userId: $userId, options: ${options.length}, createdAt: $createdAt, updatedAt: $updatedAt)';
  }
}