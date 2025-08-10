import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../../models/memory_model.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _inputController = TextEditingController();
  final List<_ChatMessage> _messages = <_ChatMessage>[];
  final FlutterTts _tts = FlutterTts();
  String? _apiKey;
  bool _isSending = false;
  String _model = 'gpt-4o-mini';
  List<MemoryModel> _personaMemories = <MemoryModel>[];

  @override
  void initState() {
    super.initState();
    _loadApiKey();
    _loadPersonaMemories();
  }

  Future<void> _loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _apiKey = prefs.getString('openai_api_key'));
  }

  Future<void> _saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('openai_api_key', key);
    setState(() => _apiKey = key);
  }

  Future<void> _loadPersonaMemories() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final snapshot = await FirebaseFirestore.instance
        .collection('memories')
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    final memories = snapshot.docs
        .map((d) => MemoryModel.fromMap(d.data(), d.id))
        .where((m) => (m.text ?? '').trim().isNotEmpty)
        .toList();
    setState(() => _personaMemories = memories);
  }

  Future<void> _speak(String text) async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.45);
    await _tts.speak(text);
  }

  String _buildSystemPrompt() {
    final user = FirebaseAuth.instance.currentUser;
    final personaIntro =
        'You are a helpful, warm, and concise assistant that emulates the user\'s personality. Use the user\'s memories to keep responses consistent with their life context. Keep answers short and empathetic.';
    final memoryContext = _personaMemories
        .take(30)
        .map((m) {
          final date = m.date != null
              ? m.date!.toLocal().toIso8601String().split('T').first
              : '';
          return '- [$date] ${m.text?.replaceAll('\n', ' ') ?? ''}';
        })
        .join('\n');
    return [
      personaIntro,
      if (user != null)
        'User: ${user.displayName ?? user.email ?? 'Anonymous'}',
      if (memoryContext.isNotEmpty) 'Recent user memories:\n$memoryContext',
      'Only use the memories as soft context. If unsure, ask a clarifying question.',
    ].join('\n\n');
  }

  Future<void> _sendMessage() async {
    final content = _inputController.text.trim();
    if (content.isEmpty || _apiKey == null || _apiKey!.isEmpty) return;
    setState(() {
      _messages.add(_ChatMessage(role: 'user', content: content));
      _inputController.clear();
      _isSending = true;
    });

    try {
      final systemPrompt = _buildSystemPrompt();
      final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': _model,
          'temperature': 0.7,
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            ..._messages
                .map((m) => {'role': m.role, 'content': m.content})
                .toList(),
          ],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final reply =
            (data['choices'][0]['message']['content'] as String?) ??
            'Sorry, I could not generate a response.';
        setState(() {
          _messages.add(_ChatMessage(role: 'assistant', content: reply));
          _isSending = false;
        });
        // Speak out the reply (device TTS; not voice-cloning)
        await _speak(reply);
      } else {
        setState(() => _isSending = false);
        _showSnack('Error: ${response.statusCode} ${response.reasonPhrase}');
      }
    } catch (e) {
      setState(() => _isSending = false);
      _showSnack('Request failed: $e');
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _openSettingsSheet() {
    final keyController = TextEditingController(text: _apiKey ?? '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            left: 16,
            right: 16,
            top: 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'AI Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: keyController,
                decoration: const InputDecoration(
                  labelText: 'OpenAI API Key',
                  hintText: 'sk-... (stored locally on device)',
                ),
                obscureText: true,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _model,
                decoration: const InputDecoration(labelText: 'Model'),
                items: const [
                  DropdownMenuItem(
                    value: 'gpt-4o-mini',
                    child: Text('gpt-4o-mini'),
                  ),
                  DropdownMenuItem(value: 'gpt-4o', child: Text('gpt-4o')),
                  DropdownMenuItem(
                    value: 'gpt-3.5-turbo',
                    child: Text('gpt-3.5-turbo'),
                  ), // fallback
                ],
                onChanged: (val) => setState(() => _model = val ?? _model),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    _saveApiKey(keyController.text.trim());
                    Navigator.pop(context);
                  },
                  child: const Text('Save'),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Chatbot'),
        actions: [
          IconButton(
            tooltip: 'AI Settings',
            onPressed: _openSettingsSheet,
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Theme.of(context).colorScheme.primary.withOpacity(0.05),
              Theme.of(context).colorScheme.secondary.withOpacity(0.06),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            if (_apiKey == null || _apiKey!.isEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Add your OpenAI API key in settings to enable AI responses. Your key is stored locally on this device.',
                ),
              ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  final isUser = msg.role == 'user';
                  return Align(
                    alignment: isUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isUser
                              ? [
                                  Theme.of(
                                    context,
                                  ).colorScheme.primary.withOpacity(0.22),
                                  Theme.of(
                                    context,
                                  ).colorScheme.primary.withOpacity(0.14),
                                ]
                              : [
                                  Theme.of(context).cardColor.withOpacity(0.95),
                                  Theme.of(context).cardColor.withOpacity(0.85),
                                ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.08),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.10),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Text(
                        msg.content,
                        style: TextStyle(
                          color: isUser
                              ? Colors.white
                              : Theme.of(context).textTheme.bodyMedium?.color,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Theme.of(context).cardColor.withOpacity(0.9),
                      ),
                      minLines: 1,
                      maxLines: 4,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _isSending ? null : _sendMessage,
                    icon: _isSending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  final String role; // 'user' | 'assistant'
  final String content;
  _ChatMessage({required this.role, required this.content});
}
