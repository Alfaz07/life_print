import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/family_member_model.dart';

class FamilyRepository {
  final _family = FirebaseFirestore.instance.collection('family');

  Future<void> addFamilyMember(FamilyMemberModel member) async {
    await _family.add(member.toMap());
  }

  Stream<List<FamilyMemberModel>> getFamilyMembers(String userId) {
    return _family
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => FamilyMemberModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Future<void> updateFamilyMember(String id, Map<String, dynamic> data) async {
    await _family.doc(id).update(data);
  }

  Future<void> deleteFamilyMember(String id) async {
    await _family.doc(id).delete();
  }
}
