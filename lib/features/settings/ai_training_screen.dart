import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../repository/memory_repository.dart';
import '../../models/memory_model.dart';

class AITrainingScreen extends StatefulWidget {
  const AITrainingScreen({super.key});
  @override
  State<AITrainingScreen> createState() => _AITrainingScreenState();
}

class _AITrainingScreenState extends State<AITrainingScreen> {
  final Set<String> _selected = {};

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('AI Training & Persona')),
      body: user == null
          ? const Center(child: Text('Sign in to train your AI persona'))
          : Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(
                    'Select memories to use for training your AI persona. The more you select, the more accurate your digital self will be!',
                    textAlign: TextAlign.center,
                  ),
                ),
                Expanded(
                  child: StreamBuilder<List<MemoryModel>>(
                    stream: MemoryRepository().getMemories(user.uid),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final memories = snapshot.data ?? [];
                      if (memories.isEmpty) {
                        return const Center(
                          child: Text('No memories to select.'),
                        );
                      }
                      return ListView.separated(
                        itemCount: memories.length,
                        separatorBuilder: (_, __) => const Divider(),
                        itemBuilder: (context, index) {
                          final m = memories[index];
                          return CheckboxListTile(
                            value: _selected.contains(m.id),
                            onChanged: (val) {
                              setState(() {
                                if (val == true) {
                                  _selected.add(m.id);
                                } else {
                                  _selected.remove(m.id);
                                }
                              });
                            },
                            title: Text(m.text ?? ''),
                            subtitle: m.date != null
                                ? Text('${m.date!.toLocal()}'.split(' ')[0])
                                : null,
                          );
                        },
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.school),
                    label: const Text('Train AI (Coming Soon)'),
                    onPressed: _selected.isEmpty
                        ? null
                        : () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'AI training feature coming soon!',
                                ),
                              ),
                            );
                          },
                  ),
                ),
              ],
            ),
    );
  }
}
