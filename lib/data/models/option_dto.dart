import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/option.dart';
import 'factor_dto.dart';

/// Data Transfer Object for Option entity to handle Firestore serialization.
/// 
/// This class handles the conversion between Option domain entities and
/// Firestore document data, including proper field mapping and nested factor handling.
class OptionDTO {
  final String id;
  final String title;
  final List<FactorDTO> factors;

  const OptionDTO({
    required this.id,
    required this.title,
    required this.factors,
  });

  /// Creates an OptionDTO from an Option domain entity
  factory OptionDTO.fromEntity(Option option) {
    return OptionDTO(
      id: option.id,
      title: option.title,
      factors: option.factors.map((factor) => FactorDTO.fromEntity(factor)).toList(),
    );
  }

  /// Creates an OptionDTO from Firestore document data
  factory OptionDTO.fromFirestore(Map<String, dynamic> data) {
    final factorsData = data['factors'] as List<dynamic>? ?? [];
    final factors = factorsData
        .cast<Map<String, dynamic>>()
        .map((factorData) => FactorDTO.fromFirestore(factorData))
        .toList();

    return OptionDTO(
      id: data['id'] as String,
      title: data['title'] as String,
      factors: factors,
    );
  }

  /// Converts this DTO to an Option domain entity
  Option toEntity() {
    return Option(
      id: id,
      title: title,
      factors: factors.map((factorDto) => factorDto.toEntity()).toList(),
    );
  }

  /// Converts this DTO to a Map for Firestore storage
  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'title': title,
      'factors': factors.map((factor) => factor.toFirestore()).toList(),
    };
  }

  /// Creates a copy of this DTO with the given fields replaced
  OptionDTO copyWith({
    String? id,
    String? title,
    List<FactorDTO>? factors,
  }) {
    return OptionDTO(
      id: id ?? this.id,
      title: title ?? this.title,
      factors: factors ?? this.factors,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OptionDTO &&
        other.id == id &&
        other.title == title &&
        _listEquals(other.factors, factors);
  }

  @override
  int get hashCode {
    return Object.hash(id, title, Object.hashAll(factors));
  }

  @override
  String toString() {
    return 'OptionDTO(id: $id, title: $title, factors: ${factors.length})';
  }

  /// Helper method to compare lists of FactorDTO
  bool _listEquals(List<FactorDTO> a, List<FactorDTO> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}