import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/chatbot_service.dart';
import '../models/chatbot_model.dart';

/// ChatbotProvider manages chatbot conversation state, persistence, and error handling.
class ChatbotProvider extends ChangeNotifier {
  final ChatbotService _chatbotService = ChatbotService.instance;

  bool _isLoading = false;
  bool _isTyping = false;
  String? _error;
  final List<ChatMessage> _messages = [];

  bool get isLoading => _isLoading;
  bool get isTyping => _isTyping;
  String? get error => _error;
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  /// Returns the number of unread messages.
  int get unreadCount => _messages.where((m) => !m.isRead).length;

  /// Returns the timestamp of the last message.
  DateTime? get lastMessageTime =>
      _messages.isNotEmpty ? _messages.last.timestamp : null;

  /// Sends a user message and retrieves bot response.
  Future<void> sendMessage(String message) async {
    if (message.trim().isEmpty) return;
    _setLoading(true);
    _setTyping(true);

    final userMessage = ChatMessage(
      id: _generateMessageId(),
      sender: 'user',
      message: message,
      timestamp: DateTime.now(),
      type: MessageType.user,
      status: MessageStatus.sent,
    );
    _addMessage(userMessage);

    try {
      final response = await _chatbotService.getResponse(message);
      final botMessage = ChatMessage(
        id: _generateMessageId(),
        sender: 'bot',
        message: response,
        timestamp: DateTime.now(),
        type: MessageType.bot,
        status: MessageStatus.delivered,
      );
      _addMessage(botMessage);
      _updateMessageStatus(userMessage.id, MessageStatus.delivered);
      _error = null;
      await saveChatHistory();
    } catch (e) {
      _updateMessageStatus(userMessage.id, MessageStatus.failed);
      final errorMessage = ChatMessage(
        id: _generateMessageId(),
        sender: 'system',
        message: 'Failed to send message. Tap to retry.',
        timestamp: DateTime.now(),
        type: MessageType.error,
        status: MessageStatus.failed,
      );
      _addMessage(errorMessage);
      _handleError(e);
    } finally {
      _setTyping(false);
      _setLoading(false);
    }
  }

  /// Sends a message with additional context (e.g., crop data, location).
  Future<void> sendMessageWithContext(
      String message, Map<String, dynamic> context) async {
    if (message.trim().isEmpty) return;
    _setLoading(true);
    _setTyping(true);

    final userMessage = ChatMessage(
      id: _generateMessageId(),
      sender: 'user',
      message: message,
      timestamp: DateTime.now(),
      type: MessageType.user,
      status: MessageStatus.sent,
      metadata: context,
    );
    _addMessage(userMessage);

    try {
      final response = await _chatbotService.getResponseWithContext(message, context);
      final botMessage = ChatMessage(
        id: _generateMessageId(),
        sender: 'bot',
        message: response,
        timestamp: DateTime.now(),
        type: MessageType.bot,
        status: MessageStatus.delivered,
      );
      _addMessage(botMessage);
      _updateMessageStatus(userMessage.id, MessageStatus.delivered);
      _error = null;
      await saveChatHistory();
    } catch (e) {
      _updateMessageStatus(userMessage.id, MessageStatus.failed);
      final errorMessage = ChatMessage(
        id: _generateMessageId(),
        sender: 'system',
        message: 'Failed to send contextual message.',
        timestamp: DateTime.now(),
        type: MessageType.error,
        status: MessageStatus.failed,
      );
      _addMessage(errorMessage);
      _handleError(e);
    } finally {
      _setTyping(false);
      _setLoading(false);
    }
  }

  /// Clears all chat messages.
  Future<void> clearChat() async {
    _messages.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('chat_history');
    notifyListeners();
  }

  /// Deletes a specific message by ID.
  Future<void> deleteMessage(String messageId) async {
    _messages.removeWhere((m) => m.id == messageId);
    await saveChatHistory();
    notifyListeners();
  }

  /// Retries the last failed message.
  Future<void> retryLastMessage() async {
    final lastFailed = _messages.lastWhere(
          (msg) => msg.status == MessageStatus.failed,
      orElse: () => ChatMessage.empty(),
    );
    if (lastFailed.message.isNotEmpty) {
      _messages.remove(lastFailed);
      notifyListeners();
      await sendMessage(lastFailed.message);
    }
  }

  /// Loads previous chat history from local storage.
  Future<void> loadChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString('chat_history');
    if (jsonString != null) {
      final List<dynamic> decoded = jsonDecode(jsonString);
      _messages
        ..clear()
        ..addAll(decoded.map((e) => ChatMessage.fromMap(e)).toList());
      notifyListeners();
    }
  }

  /// Saves current chat history to local storage.
  Future<void> saveChatHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(_messages.map((e) => e.toMap()).toList());
    await prefs.setString('chat_history', jsonString);
  }

  /// Adds a system notification message.
  void addSystemMessage(String message) {
    final systemMessage = ChatMessage(
      id: _generateMessageId(),
      sender: 'system',
      message: message,
      timestamp: DateTime.now(),
      type: MessageType.system,
      status: MessageStatus.delivered,
    );
    _addMessage(systemMessage);
  }

  /// Marks all messages as read.
  void markAsRead() {
    for (var msg in _messages) {
      msg.isRead = true;
    }
    notifyListeners();
    saveChatHistory();
  }

  /// Retrieves a specific message by ID.
  ChatMessage? getMessageById(String id) {
    try {
      return _messages.firstWhere((m) => m.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Searches messages containing a specific query.
  List<ChatMessage> searchMessages(String query) {
    return _messages
        .where((m) => m.message.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  /// Exports chat history as JSON string.
  Future<String> exportChat() async {
    final exportData = _messages.map((m) => m.toMap()).toList();
    return jsonEncode(exportData);
  }

  /// Helper: Sets loading state.
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  /// Helper: Sets typing indicator state.
  void _setTyping(bool value) {
    _isTyping = value;
    notifyListeners();
  }

  /// Helper: Adds a message to the list.
  void _addMessage(ChatMessage message) {
    _messages.add(message);
    notifyListeners();
  }

  /// Helper: Handles errors and updates state.
  void _handleError(dynamic error) {
    _error = error.toString();
    _isLoading = false;
    _isTyping = false;
    notifyListeners();
  }

  /// Helper: Generates a unique message ID.
  String _generateMessageId() {
    return DateTime.now().millisecondsSinceEpoch.toString();
  }

  /// Helper: Updates message status by ID.
  void _updateMessageStatus(String id, MessageStatus status) {
    final index = _messages.indexWhere((m) => m.id == id);
    if (index != -1) {
      _messages[index] = _messages[index].copyWith(status: status);
      notifyListeners();
    }
  }
}