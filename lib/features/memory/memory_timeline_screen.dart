import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/memory_model.dart';
import '../../repository/memory_repository.dart';
import '../../core/services/ai_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryTimelineScreen extends StatefulWidget {
  const MemoryTimelineScreen({super.key});

  @override
  State<MemoryTimelineScreen> createState() => _MemoryTimelineScreenState();
}

class _MemoryTimelineScreenState extends State<MemoryTimelineScreen> {
  String? _apiKey;

  @override
  void initState() {
    super.initState();
    _loadApiKey();
  }

  Future<void> _loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _apiKey = prefs.getString('openai_api_key'));
  }

  Map<int, List<MemoryModel>> _groupByYear(List<MemoryModel> memories) {
    final Map<int, List<MemoryModel>> yearToMemories = {};
    for (final m in memories) {
      final year = (m.date ?? m.createdAt.toDate()).year;
      yearToMemories.putIfAbsent(year, () => []);
      yearToMemories[year]!.add(m);
    }
    // Sort memories in each year by date descending
    for (final entry in yearToMemories.entries) {
      entry.value.sort((a, b) {
        final da = a.date ?? a.createdAt.toDate();
        final db = b.date ?? b.createdAt.toDate();
        return db.compareTo(da);
      });
    }
    return yearToMemories;
  }

  Future<void> _summarizeYear(
    BuildContext context,
    int year,
    List<MemoryModel> memories,
  ) async {
    if (_apiKey == null || _apiKey!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add your OpenAI API key in AI Chatbot settings.'),
        ),
      );
      return;
    }
    final ai = AIService(apiKey: _apiKey!);
    final texts = memories
        .map((m) => m.text ?? '')
        .where((t) => t.trim().isNotEmpty)
        .take(60)
        .toList();
    if (texts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No textual memories to summarize.')),
      );
      return;
    }
    final summary = await ai.summarizeTexts(
      'Write a warm, concise summary for the year. 3-5 bullet points. Avoid private details.',
      texts,
      model: 'gpt-4o-mini',
    );
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Summary of $year'),
        content: SingleChildScrollView(child: Text(summary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Memory Timeline')),
      body: user == null
          ? const Center(child: Text('Sign in to view your timeline'))
          : StreamBuilder<List<MemoryModel>>(
              stream: MemoryRepository().getMemories(user.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final memories = snapshot.data ?? [];
                if (memories.isEmpty) {
                  return const Center(child: Text('No memories yet.'));
                }
                final grouped = _groupByYear(memories);
                final years = grouped.keys.toList()
                  ..sort((a, b) => b.compareTo(a));
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: years.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final year = years[index];
                    final items = grouped[year]!;
                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ExpansionTile(
                        title: Text(
                          '$year',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('${items.length} memories'),
                        trailing: IconButton(
                          tooltip: 'Generate Summary',
                          icon: const Icon(Icons.summarize),
                          onPressed: () => _summarizeYear(context, year, items),
                        ),
                        children: [
                          ...items.map((m) {
                            final date = (m.date ?? m.createdAt.toDate())
                                .toLocal()
                                .toString()
                                .split(' ')[0];
                            return ListTile(
                              title: Text(
                                (m.text ?? '').isEmpty
                                    ? '(photo/voice memory)'
                                    : m.text!,
                              ),
                              subtitle: Text(date),
                            );
                          }),
                          const SizedBox(height: 12),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
