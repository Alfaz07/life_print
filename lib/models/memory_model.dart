import 'package:cloud_firestore/cloud_firestore.dart';

class MemoryModel {
  final String id;
  final String userId;
  final String? familyMemberId;
  final String? text;
  final String? imageUrl;
  final String? voiceUrl;
  final DateTime? date;
  final Timestamp createdAt;

  MemoryModel({
    required this.id,
    required this.userId,
    this.familyMemberId,
    this.text,
    this.imageUrl,
    this.voiceUrl,
    this.date,
    required this.createdAt,
  });

  factory MemoryModel.fromMap(Map<String, dynamic> map, String id) {
    return MemoryModel(
      id: id,
      userId: map['userId'] ?? '',
      familyMemberId: map['familyMemberId'],
      text: map['text'],
      imageUrl: map['imageUrl'],
      voiceUrl: map['voiceUrl'],
      date: map['date'] != null ? (map['date'] as Timestamp).toDate() : null,
      createdAt: map['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'familyMemberId': familyMemberId,
      'text': text,
      'imageUrl': imageUrl,
      'voiceUrl': voiceUrl,
      'date': date != null ? Timestamp.fromDate(date!) : null,
      'createdAt': createdAt,
    };
  }
}
