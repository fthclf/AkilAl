import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/factor.dart';

/// Data Transfer Object for Factor entity to handle Firestore serialization.
/// 
/// This class handles the conversion between Factor domain entities and
/// Firestore document data, including proper field mapping and validation.
class FactorDTO {
  final String id;
  final String description;
  final int weight;
  final int impact;

  const FactorDTO({
    required this.id,
    required this.description,
    required this.weight,
    required this.impact,
  });

  /// Creates a FactorDTO from a Factor domain entity
  factory FactorDTO.fromEntity(Factor factor) {
    return FactorDTO(
      id: factor.id,
      description: factor.description,
      weight: factor.weight,
      impact: factor.impact,
    );
  }

  /// Creates a FactorDTO from Firestore document data
  factory FactorDTO.fromFirestore(Map<String, dynamic> data) {
    return FactorDTO(
      id: data['id'] as String,
      description: data['description'] as String,
      weight: data['weight'] as int,
      impact: data['impact'] as int,
    );
  }

  /// Converts this DTO to a Factor domain entity
  Factor toEntity() {
    return Factor(
      id: id,
      description: description,
      weight: weight,
      impact: impact,
    );
  }

  /// Converts this DTO to a Map for Firestore storage
  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'description': description,
      'weight': weight,
      'impact': impact,
    };
  }

  /// Creates a copy of this DTO with the given fields replaced
  FactorDTO copyWith({
    String? id,
    String? description,
    int? weight,
    int? impact,
  }) {
    return FactorDTO(
      id: id ?? this.id,
      description: description ?? this.description,
      weight: weight ?? this.weight,
      impact: impact ?? this.impact,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FactorDTO &&
        other.id == id &&
        other.description == description &&
        other.weight == weight &&
        other.impact == impact;
  }

  @override
  int get hashCode {
    return Object.hash(id, description, weight, impact);
  }

  @override
  String toString() {
    return 'FactorDTO(id: $id, description: $description, weight: $weight, impact: $impact)';
  }
}