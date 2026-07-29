import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../app/constants/env.dart';

class Message {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  Message({
    required this.text,
    required this.isUser,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class ChatbotProvider extends ChangeNotifier {
  final List<Message> _messages = [];
  bool _isLoading = false;
  GenerativeModel? _model;

  ChatbotProvider() {
    _initializeAI();
    _addWelcomeMessage();
  }

  List<Message> get messages => _messages;
  bool get isLoading => _isLoading;

  void _initializeAI() {
    try {
      final apiKey = Env.geminiApiKey;

      if (apiKey.isEmpty) {
        debugPrint('❌ GEMINI_API_KEY is empty!');
        return;
      }

      _model = GenerativeModel(
        model: 'gemini-pro',
        apiKey: apiKey,
      );

      debugPrint('✅ Gemini AI initialized');
    } catch (e) {
      debugPrint('❌ Error initializing AI: $e');
    }
  }

  void _addWelcomeMessage() {
    _messages.add(
      Message(
        text: '🌾 Welcome to your AI Assistant!\n\n'
            'Ask me anything about:\n'
            '• Crop diseases\n'
            '• Pest control\n'
            '• Soil health\n'
            '• Farming tips',
        isUser: false,
      ),
    );
    notifyListeners();
  }

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty || _model == null) return;

    _messages.add(Message(text: text, isUser: true));
    notifyListeners();

    _isLoading = true;
    notifyListeners();

    try {
      final response = await _model!.generateContent([Content.text(text)]);
      _messages.add(
        Message(
          text: response.text ?? 'No response',
          isUser: false,
        ),
      );
    } catch (e) {
      debugPrint('❌ Chatbot error: $e');
      _messages.add(
        Message(
          text: '❌ Error: ${e.toString()}',
          isUser: false,
        ),
      );
    }

    _isLoading = false;
    notifyListeners();
  }

  void clearChat() {
    _messages.clear();
    _addWelcomeMessage();
  }

  void sendQuickQuestion(String question) => sendMessage(question);
}