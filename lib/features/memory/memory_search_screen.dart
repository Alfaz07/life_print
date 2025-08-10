import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../repository/memory_repository.dart';
import '../../models/memory_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/ai_service.dart';

class MemorySearchScreen extends StatefulWidget {
  const MemorySearchScreen({super.key});

  @override
  State<MemorySearchScreen> createState() => _MemorySearchScreenState();
}

class _MemorySearchScreenState extends State<MemorySearchScreen> {
  final TextEditingController _queryController = TextEditingController();
  String? _apiKey;
  List<MemoryModel> _all = [];
  List<MemoryModel> _results = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadApiKey();
    _loadMemories();
  }

  Future<void> _loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _apiKey = prefs.getString('openai_api_key'));
  }

  Future<void> _loadMemories() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final list = await MemoryRepository().getMemories(user.uid).first;
    setState(() => _all = list);
  }

  Future<void> _semanticSearch() async {
    final query = _queryController.text.trim();
    if (query.isEmpty || _apiKey == null || _apiKey!.isEmpty) return;
    setState(() => _loading = true);
    try {
      // Simple AI ranking: ask the model to pick top matches given titles/texts
      final ai = AIService(apiKey: _apiKey!);
      final candidates = _all
          .map((m) => (m.text ?? '').replaceAll('\n', ' '))
          .where((t) => t.isNotEmpty)
          .take(120)
          .toList();
      if (candidates.isEmpty) {
        setState(() {
          _results = [];
          _loading = false;
        });
        return;
      }
      final prompt =
          'Query: "$query". From the list below, pick the 10 most semantically relevant items to the query and return them exactly as a JSON array of indices (0-based). Do not include anything else.\nItems:\n${candidates.asMap().entries.map((e) => "${e.key}. ${e.value}").join("\n")}';
      final jsonIndices = await ai.completePlain(prompt, model: 'gpt-4o-mini');
      final indices = _safeParseIndices(jsonIndices, candidates.length);
      final selectedTexts = indices.map((i) => candidates[i]).toSet();
      final picked = _all
          .where(
            (m) => selectedTexts.contains((m.text ?? '').replaceAll('\n', ' ')),
          )
          .toList();
      setState(() {
        _results = picked;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Search failed: $e')));
    }
  }

  List<int> _safeParseIndices(String s, int max) {
    final regex = RegExp(r'\d+');
    final matches = regex
        .allMatches(s)
        .map((m) => int.tryParse(m.group(0) ?? ''))
        .whereType<int>();
    return matches.where((i) => i >= 0 && i < max).take(10).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Memory Search')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _queryController,
              decoration: const InputDecoration(
                hintText: 'e.g., birthday memories from 2019',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _semanticSearch(),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _loading ? null : _semanticSearch,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search),
                label: const Text('Search'),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _results.isEmpty
                  ? const Center(child: Text('No results'))
                  : ListView.separated(
                      itemCount: _results.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final m = _results[index];
                        final date = (m.date ?? m.createdAt.toDate())
                            .toLocal()
                            .toString()
                            .split(' ')
                            .first;
                        return ListTile(
                          title: Text(m.text ?? ''),
                          subtitle: Text(date),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
