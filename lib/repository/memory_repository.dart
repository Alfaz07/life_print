import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/memory_model.dart';

class MemoryRepository {
  final _memories = FirebaseFirestore.instance.collection('memories');

  Future<void> addMemory(MemoryModel memory) async {
    await _memories.add(memory.toMap());
  }

  Stream<List<MemoryModel>> getMemories(String userId) {
    return _memories
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => MemoryModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  Future<void> updateMemory(String id, Map<String, dynamic> data) async {
    await _memories.doc(id).update(data);
  }

  Future<void> deleteMemory(String id) async {
    await _memories.doc(id).delete();
  }
}
