import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// getAIResponse will try to call OpenAI if an API key is provided via
/// --dart-define=OPENAI_API_KEY=your_key. If not provided, it falls back to
/// a lightweight mock implementation. This keeps the app runnable without
/// shipping secrets.
Future<String> getAIResponse(String prompt) async {
  // Read API key supplied at compile/run time via dart-define
  const openAiKey = String.fromEnvironment('OPENAI_API_KEY', defaultValue: '');

  // If no key, use mock response for offline/dev convenience.
  if (openAiKey.isEmpty) {
    await Future.delayed(const Duration(milliseconds: 700));
    final lower = prompt.toLowerCase();
    if (lower.contains('hello') || lower.contains('hi')) {
      return 'Hello! I\'m your AI companion. How can I help today?';
    }
    if (lower.endsWith('?')) {
      return 'That\'s an interesting question. Here\'s a brief answer: ... (mocked)';
    }
    return 'AI: I received your message "${prompt.trim()}"';
  }

  // Real OpenAI call (chat completions). Adjust model and payload as needed.
  final url = Uri.parse('https://api.openai.com/v1/chat/completions');
  final headers = {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $openAiKey',
  };

  final body = json.encode({
    'model': 'gpt-3.5-turbo',
    'messages': [
      {'role': 'system', 'content': 'You are a helpful assistant.'},
      {'role': 'user', 'content': prompt}
    ],
    'max_tokens': 250,
    'temperature': 0.7,
  });

  try {
    final resp = await http.post(url, headers: headers, body: body).timeout(const Duration(seconds: 15));
    if (resp.statusCode == 200) {
      final Map<String, dynamic> data = json.decode(resp.body);
      final choice = data['choices']?[0]?['message']?['content'];
      if (choice is String) return choice.trim();
      return 'Sorry, no response content.';
    } else {
      return 'OpenAI error: ${resp.statusCode} ${resp.reasonPhrase}';
    }
  } catch (e) {
    return 'Network error: $e';
  }
}
