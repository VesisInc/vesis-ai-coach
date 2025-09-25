import 'dart:async';

import 'package:flutter/foundation.dart';
import '../models/chat_message.dart';
import '../services/ai_service.dart';

/// ChatProvider maintains the chat history and handles sending/receiving messages.
class ChatProvider extends ChangeNotifier {
  final List<ChatMessage> _messages = [];

  List<ChatMessage> get messages => List.unmodifiable(_messages);

  bool _isSending = false;
  bool get isSending => _isSending;
  bool _isTyping = false;
  bool get isTyping => _isTyping;

  /// Send a user message, add it to history, call AI service, then add AI response.
  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final userMsg = ChatMessage(text: text.trim(), isUser: true);
    _messages.add(userMsg);
    notifyListeners();

    // simulate AI typing state while waiting for response
    _isSending = true;
    _isTyping = true;
    notifyListeners();

    try {
      final aiText = await getAIResponse(text);
      // small delay to make typing indicator visible
      await Future.delayed(const Duration(milliseconds: 500));
      final aiMsg = ChatMessage(text: aiText, isUser: false);
      _messages.add(aiMsg);
    } catch (e) {
      // On error, add a friendly error message from AI
      _messages.add(ChatMessage(
          text: 'Error getting response. Please try again.', isUser: false));
    } finally {
      _isSending = false;
      _isTyping = false;
      notifyListeners();
    }
  }

  /// Clear chat history (useful for testing/demo)
  void clear() {
    _messages.clear();
    notifyListeners();
  }

  /// Delete a message by id
  void deleteMessage(String id) {
    _messages.removeWhere((m) => m.id == id);
    notifyListeners();
  }

  /// Toggle like on a message
  void toggleLike(String id) {
    final idx = _messages.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    _messages[idx] = _messages[idx].copyWith(liked: !_messages[idx].liked);
    notifyListeners();
  }

  /// Regenerate an AI message (mock) by replacing its text
  Future<void> regenerate(String id) async {
    final idx = _messages.indexWhere((m) => m.id == id && !m.isUser);
    if (idx == -1) return;
    _isTyping = true;
    notifyListeners();
    // simulate regeneration delay
    await Future.delayed(const Duration(milliseconds: 800));
    _messages[idx] = _messages[idx].copyWith(text: '${_messages[idx].text} (regenerated at ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')})');
    _isTyping = false;
    notifyListeners();
  }

  /// Mock refresh (pull-to-refresh) - reloads the same messages after a delay
  Future<void> refresh() async {
    await Future.delayed(const Duration(milliseconds: 700));
    notifyListeners();
  }
}
