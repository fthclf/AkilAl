import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/decision.dart';
import 'option_dto.dart';

/// Data Transfer Object for Decision entity to handle Firestore serialization.
/// 
/// This class handles the conversion between Decision domain entities and
/// Firestore document data, including proper timestamp handling and user ID association.
class DecisionDTO {
  final String? id;
  final String title;
  final String userId;
  final List<OptionDTO> options;
  final Timestamp createdAt;
  final Timestamp updatedAt;

  const DecisionDTO({
    this.id,
    required this.title,
    required this.userId,
    required this.options,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a DecisionDTO from a Decision domain entity
  factory DecisionDTO.fromEntity(Decision decision) {
    return DecisionDTO(
      id: decision.id.isEmpty ? null : decision.id,
      title: decision.title,
      userId: decision.userId,
      options: decision.options.map((option) => OptionDTO.fromEntity(option)).toList(),
      createdAt: Timestamp.fromDate(decision.createdAt),
      updatedAt: Timestamp.fromDate(decision.updatedAt),
    );
  }

  /// Creates a DecisionDTO from Firestore document snapshot
  factory DecisionDTO.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final optionsData = data['options'] as List<dynamic>? ?? [];
    final options = optionsData
        .cast<Map<String, dynamic>>()
        .map((optionData) => OptionDTO.fromFirestore(optionData))
        .toList();

    return DecisionDTO(
      id: doc.id,
      title: data['title'] as String,
      userId: data['userId'] as String,
      options: options,
      createdAt: data['createdAt'] as Timestamp,
      updatedAt: data['updatedAt'] as Timestamp,
    );
  }

  /// Creates a DecisionDTO from raw Firestore document data with explicit ID
  factory DecisionDTO.fromFirestoreData(String docId, Map<String, dynamic> data) {
    final optionsData = data['options'] as List<dynamic>? ?? [];
    final options = optionsData
        .cast<Map<String, dynamic>>()
        .map((optionData) => OptionDTO.fromFirestore(optionData))
        .toList();

    return DecisionDTO(
      id: docId,
      title: data['title'] as String,
      userId: data['userId'] as String,
      options: options,
      createdAt: data['createdAt'] as Timestamp,
      updatedAt: data['updatedAt'] as Timestamp,
    );
  }

  /// Converts this DTO to a Decision domain entity
  Decision toEntity() {
    return Decision(
      id: id ?? '',
      title: title,
      userId: userId,
      options: options.map((optionDto) => optionDto.toEntity()).toList(),
      createdAt: createdAt.toDate(),
      updatedAt: updatedAt.toDate(),
    );
  }

  /// Converts this DTO to a Map for Firestore storage
  /// Note: The document ID is handled separately by Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'userId': userId,
      'options': options.map((option) => option.toFirestore()).toList(),
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  /// Creates a copy of this DTO with the given fields replaced
  DecisionDTO copyWith({
    String? id,
    String? title,
    String? userId,
    List<OptionDTO>? options,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return DecisionDTO(
      id: id ?? this.id,
      title: title ?? this.title,
      userId: userId ?? this.userId,
      options: options ?? this.options,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Creates a new DecisionDTO with updated timestamp for modifications
  DecisionDTO withUpdatedTimestamp() {
    return copyWith(updatedAt: Timestamp.now());
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DecisionDTO &&
        other.id == id &&
        other.title == title &&
        other.userId == userId &&
        _listEquals(other.options, options) &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      title,
      userId,
      Object.hashAll(options),
      createdAt,
      updatedAt,
    );
  }

  @override
  String toString() {
    return 'DecisionDTO(id: $id, title: $title, userId: $userId, options: ${options.length}, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  /// Helper method to compare lists of OptionDTO
  bool _listEquals(List<OptionDTO> a, List<OptionDTO> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}