import 'dart:convert';
import 'package:http/http.dart' as http;

class AIService {
  final String apiKey;
  AIService({required this.apiKey});

  Future<String> getChatbotResponse(
    String prompt, {
    List<Map<String, String>>? history,
  }) async {
    final url = Uri.parse('https://api.openai.com/v1/chat/completions');
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
    };
    final messages = <Map<String, String>>[
      if (history != null) ...history,
      {'role': 'user', 'content': prompt},
    ];
    final body = jsonEncode({
      'model': 'gpt-3.5-turbo',
      'messages': messages,
      'max_tokens': 150,
      'temperature': 0.7,
    });
    final response = await http.post(url, headers: headers, body: body);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'] as String;
    } else {
      throw Exception('Failed to get AI response: ${response.body}');
    }
  }

  Future<String> completePlain(
    String prompt, {
    String model = 'gpt-3.5-turbo',
    double temperature = 0.3,
    int maxTokens = 200,
  }) async {
    final url = Uri.parse('https://api.openai.com/v1/chat/completions');
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
    };
    final body = jsonEncode({
      'model': model,
      'messages': [
        {'role': 'user', 'content': prompt},
      ],
      'max_tokens': maxTokens,
      'temperature': temperature,
    });
    final response = await http.post(url, headers: headers, body: body);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['choices'][0]['message']['content'] as String;
    } else {
      throw Exception('Failed to complete: ${response.body}');
    }
  }

  Future<String> summarizeTexts(
    String instruction,
    List<String> texts, {
    String model = 'gpt-3.5-turbo',
  }) async {
    final joined = texts.join('\n- ');
    final prompt = '$instruction\n\nSource bullets:\n- $joined';
    return completePlain(
      prompt,
      model: model,
      temperature: 0.4,
      maxTokens: 400,
    );
  }
}
