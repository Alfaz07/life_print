import 'package:cloud_firestore/cloud_firestore.dart';

class FamilyMemberModel {
  final String id;
  final String userId;
  final String name;
  final String? photoUrl;
  final String relation;
  final DateTime? birthDate;
  final DateTime? deathDate;
  final String? bio;
  final String? parentId;
  final String? spouseId;
  final Timestamp createdAt;

  FamilyMemberModel({
    required this.id,
    required this.userId,
    required this.name,
    this.photoUrl,
    required this.relation,
    this.birthDate,
    this.deathDate,
    this.bio,
    this.parentId,
    this.spouseId,
    required this.createdAt,
  });

  factory FamilyMemberModel.fromMap(Map<String, dynamic> map, String id) {
    return FamilyMemberModel(
      id: id,
      userId: map['userId'] ?? '',
      name: map['name'] ?? '',
      photoUrl: map['photoUrl'],
      relation: map['relation'] ?? '',
      birthDate: map['birthDate'] != null
          ? (map['birthDate'] as Timestamp).toDate()
          : null,
      deathDate: map['deathDate'] != null
          ? (map['deathDate'] as Timestamp).toDate()
          : null,
      bio: map['bio'],
      parentId: map['parentId'],
      spouseId: map['spouseId'],
      createdAt: map['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'photoUrl': photoUrl,
      'relation': relation,
      'birthDate': birthDate != null ? Timestamp.fromDate(birthDate!) : null,
      'deathDate': deathDate != null ? Timestamp.fromDate(deathDate!) : null,
      'bio': bio,
      'parentId': parentId,
      'spouseId': spouseId,
      'createdAt': createdAt,
    };
  }
}
