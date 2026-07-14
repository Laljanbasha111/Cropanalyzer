import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ChatMessage {
  final String id;
  final String text;
  final String sender; // 'user' or 'bot'
  final DateTime timestamp;
  final String type; // 'text', 'image', 'suggestion'
  final Map<String, dynamic>? metadata;

  ChatMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.timestamp,
    this.type = 'text',
    this.metadata,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'text': text,
    'sender': sender,
    'timestamp': timestamp.toIso8601String(),
    'type': type,
    'metadata': metadata,
  };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: json['id'],
    text: json['text'],
    sender: json['sender'],
    timestamp: DateTime.parse(json['timestamp']),
    type: json['type'] ?? 'text',
    metadata: json['metadata'] != null
        ? Map<String, dynamic>.from(json['metadata'])
        : null,
  );
}

class ChatbotService {
  static final ChatbotService _instance = ChatbotService._internal();
  factory ChatbotService() => _instance;
  ChatbotService._internal();

  final List<ChatMessage> _chatHistory = [];
  bool _initialized = false;
  bool _isTyping = false;
  String _language = 'en';
  String? _apiKey;
  String _apiProvider = 'openai'; // 'openai', 'gemini', or 'custom'

  Future<void> initialize({String? apiKey, String provider = 'openai'}) async {
    if (_initialized) return;
    _apiKey = apiKey;
    _apiProvider = provider;
    await loadChatHistory();
    _initialized = true;
  }

  bool get isTyping => _isTyping;
  List<ChatMessage> get chatHistory => List.unmodifiable(_chatHistory);

  Future<ChatMessage> sendMessage(String message) async {
    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: message,
      sender: 'user',
      timestamp: DateTime.now(),
    );
    _chatHistory.add(userMessage);
    _isTyping = true;

    final botResponse = await _getAIResponse(message);
    _chatHistory.add(botResponse);
    _isTyping = false;
    await saveChatHistory();
    return botResponse;
  }

  Future<ChatMessage> sendMessageWithContext(
      String message, Map<String, dynamic> context) async {
    final prompt = generatePrompt(message, context);
    return await sendMessage(prompt);
  }

  Future<List<ChatMessage>> getChatHistory() async {
    return List.unmodifiable(_chatHistory);
  }

  Future<void> clearChatHistory() async {
    _chatHistory.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('chat_history');
  }

  Future<void> saveChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded =
    jsonEncode(_chatHistory.map((msg) => msg.toJson()).toList());
    await prefs.setString('chat_history', encoded);
  }

  Future<void> loadChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('chat_history');
    if (data != null) {
      final decoded = jsonDecode(data) as List;
      _chatHistory
        ..clear()
        ..addAll(decoded.map((e) => ChatMessage.fromJson(e)));
    }
  }

  List<String> getQuickReplies() {
    return [
      'How to identify crop diseases?',
      'Best fertilizer for wheat?',
      'How to control aphids?',
      'Weather forecast for my farm',
      'When should I irrigate my crops?',
      'How to improve soil health?',
    ];
  }

  Future<String> analyzeCropQuery(String query) async {
    if (query.toLowerCase().contains('disease')) {
      return 'It seems you are asking about crop diseases. Please upload an image or describe the symptoms.';
    } else if (query.toLowerCase().contains('pest')) {
      return 'Pest detected in your query. Would you like pest control advice?';
    } else if (query.toLowerCase().contains('fertilizer')) {
      return 'Fertilizer recommendation requested. Please specify your crop type.';
    } else {
      return 'General crop query detected. Let me analyze further.';
    }
  }

  Future<String> getDiseaseInfo(String diseaseName) async {
    final knowledgeBase = {
      'leaf blight':
      'Leaf blight is caused by fungal infection. Use copper-based fungicides and ensure proper spacing.',
      'powdery mildew':
      'Powdery mildew appears as white powdery spots. Use sulfur-based fungicides and avoid overhead watering.',
      'rust':
      'Rust disease causes orange pustules on leaves. Apply fungicide and remove infected leaves.',
    };
    return knowledgeBase[diseaseName.toLowerCase()] ??
        'No specific information found for $diseaseName.';
  }

  Future<String> getPestControlAdvice(String pestName) async {
    final pestData = {
      'aphids':
      'Use neem oil spray or insecticidal soap. Encourage ladybugs as natural predators.',
      'whiteflies':
      'Use yellow sticky traps and neem oil spray. Avoid over-fertilization.',
      'caterpillars':
      'Handpick caterpillars and use Bacillus thuringiensis (Bt) spray.',
    };
    return pestData[pestName.toLowerCase()] ??
        'No pest control advice found for $pestName.';
  }

  Future<String> getWeatherAdvice(Map<String, dynamic> weatherData) async {
    final temp = weatherData['temperature'] ?? 25;
    final humidity = weatherData['humidity'] ?? 60;
    if (temp > 35) {
      return 'High temperature detected. Increase irrigation frequency.';
    } else if (humidity > 80) {
      return 'High humidity may cause fungal diseases. Monitor crops closely.';
    } else {
      return 'Weather conditions are favorable for crop growth.';
    }
  }

  Future<String> getFertilizerRecommendation(String cropType) async {
    final recommendations = {
      'wheat':
      'Apply 120 kg Nitrogen, 60 kg Phosphorus, and 40 kg Potassium per hectare.',
      'rice':
      'Apply 100 kg Nitrogen, 50 kg Phosphorus, and 50 kg Potassium per hectare.',
      'maize':
      'Apply 150 kg Nitrogen, 75 kg Phosphorus, and 60 kg Potassium per hectare.',
    };
    return recommendations[cropType.toLowerCase()] ??
        'No fertilizer recommendation found for $cropType.';
  }

  Future<ChatMessage> _getAIResponse(String message) async {
    try {
      if (_apiKey == null) {
        return getMockResponse(message);
      }

      final prompt = generatePrompt(message, {});
      final response = await _callAIAPI(prompt);
      final formatted = formatResponse(response);
      return ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: formatted,
        sender: 'bot',
        timestamp: DateTime.now(),
      );
    } catch (e) {
      return ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: 'Sorry, I encountered an error while processing your request.',
        sender: 'bot',
        timestamp: DateTime.now(),
      );
    }
  }

  Future<String> _callAIAPI(String prompt) async {
    if (_apiProvider == 'openai') {
      final url = Uri.parse('https://api.openai.com/v1/chat/completions');
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-3.5-turbo',
          'messages': [
            {'role': 'system', 'content': 'You are an agricultural assistant.'},
            {'role': 'user', 'content': prompt},
          ],
          'max_tokens': 300,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'];
      } else {
        throw Exception('API Error: ${response.statusCode}');
      }
    } else if (_apiProvider == 'gemini') {
      final url = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent?key=$_apiKey');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ]
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['candidates'][0]['content']['parts'][0]['text'];
      } else {
        throw Exception('Gemini API Error: ${response.statusCode}');
      }
    } else {
      return 'Custom AI model response: $prompt';
    }
  }

  String formatResponse(String rawResponse) {
    return rawResponse.trim().replaceAll('\n', ' ');
  }

  String extractIntent(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('disease')) return 'disease_info';
    if (lower.contains('pest')) return 'pest_control';
    if (lower.contains('fertilizer')) return 'fertilizer_recommendation';
    if (lower.contains('weather')) return 'weather_advice';
    if (lower.contains('irrigation')) return 'irrigation_tips';
    return 'general_query';
  }

  String generatePrompt(String message, Map<String, dynamic> context) {
    final contextString = context.entries
        .map((e) => '${e.key}: ${e.value}')
        .join(', ');
    return 'User message: "$message". Context: $contextString. Respond as an agricultural expert.';
  }

  bool isAgriculturalQuery(String message) {
    final keywords = [
      'crop',
      'disease',
      'pest',
      'fertilizer',
      'irrigation',
      'harvest',
      'soil',
      'weather'
    ];
    return keywords.any((k) => message.toLowerCase().contains(k));
  }

  Future<String> translateMessage(String message, String targetLanguage) async {
    if (targetLanguage == 'en') return message;
    final translations = {
      'hi': 'अनुवादित संदेश: $message',
      'pa': 'ਅਨੁਵਾਦਿਤ ਸੁਨੇਹਾ: $message',
    };
    return translations[targetLanguage] ?? message;
  }

  List<String> getSuggestedQuestions() {
    return [
      'How to prevent crop diseases?',
      'What is the best time to irrigate?',
      'How to identify pest damage?',
      'Which fertilizer should I use?',
      'How to improve soil fertility?',
    ];
  }

  ChatMessage getMockResponse(String query) {
    final lower = query.toLowerCase();
    String response;
    if (lower.contains('disease')) {
      response =
      'It seems you are asking about crop diseases. Common diseases include leaf blight and rust.';
    } else if (lower.contains('pest')) {
      response =
      'Pests like aphids and whiteflies can harm crops. Use neem oil spray for control.';
    } else if (lower.contains('fertilizer')) {
      response =
      'For wheat, apply 120 kg Nitrogen, 60 kg Phosphorus, and 40 kg Potassium per hectare.';
    } else if (lower.contains('weather')) {
      response =
      'Weather looks favorable for crop growth. Avoid irrigation if rain is expected.';
    } else {
      response =
      'I am your Crop Analyzer assistant. Ask me about crops, pests, fertilizers, or weather.';
    }
    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: response,
      sender: 'bot',
      timestamp: DateTime.now(),
    );
  }

  ChatMessage getWelcomeMessage() {
    return ChatMessage(
      id: 'welcome',
      text:
      '👋 Welcome to Crop Analyzer! I can help you with crop diseases, pests, fertilizers, and weather advice. How can I assist you today?',
      sender: 'bot',
      timestamp: DateTime.now(),
    );
  }

  ChatMessage getHelpMessage() {
    return ChatMessage(
      id: 'help',
      text:
      'You can ask me things like:\n- "How to treat leaf blight?"\n- "Best fertilizer for rice?"\n- "How to control aphids?"\n- "Weather forecast for my farm?"',
      sender: 'bot',
      timestamp: DateTime.now(),
    );
  }
}