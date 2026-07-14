import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';

/// Chatbot Screen for Crop Analyzer app.
/// Provides AI-powered agricultural assistance and crop health advice.
class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isLoading = true;
  bool _isSending = false;
  List<Map<String, dynamic>> _messages = [];

  @override
  void initState() {
    super.initState();
    _loadChatHistory();
  }

  /// Loads previous chat history from Firestore.
  Future<void> _loadChatHistory() async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in.');

      final snapshot = await _firestore
          .collection('chat_history')
          .where('userId', isEqualTo: user.uid)
          .orderBy('timestamp', descending: false)
          .get();

      final data = snapshot.docs.map((doc) {
        final d = doc.data();
        return {
          'id': doc.id,
          'sender': d['sender'],
          'message': d['message'],
          'timestamp': (d['timestamp'] as Timestamp?)?.toDate(),
        };
      }).toList();

      setState(() {
        _messages = data;
        _isLoading = false;
      });

      _scrollToBottom();
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load chat history: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  /// Sends a message to the AI API and saves both user and bot messages.
  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    final user = _auth.currentUser;
    if (user == null) return;

    setState(() {
      _isSending = true;
      _messages.add({
        'sender': 'user',
        'message': text,
        'timestamp': DateTime.now(),
      });
    });
    _messageController.clear();
    _scrollToBottom();

    await _saveMessageToFirestore('user', text);

    try {
      final botReply = await _fetchBotResponse(text);
      setState(() {
        _messages.add({
          'sender': 'bot',
          'message': botReply,
          'timestamp': DateTime.now(),
        });
      });
      await _saveMessageToFirestore('bot', botReply);
    } catch (e) {
      setState(() {
        _messages.add({
          'sender': 'bot',
          'message': 'Sorry, I encountered an error. Please try again later.',
          'timestamp': DateTime.now(),
        });
      });
    } finally {
      setState(() => _isSending = false);
      _scrollToBottom();
    }
  }

  /// Fetches AI response from backend or OpenAI API.
  Future<String> _fetchBotResponse(String query) async {
    // Replace with your backend or AI API endpoint
    const apiUrl = 'https://api.openai.com/v1/chat/completions';
    const apiKey = 'YOUR_OPENAI_API_KEY'; // Replace with secure key management

    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
    };

    final body = jsonEncode({
      'model': 'gpt-3.5-turbo',
      'messages': [
        {
          'role': 'system',
          'content':
          'You are an AI assistant for a Crop Analyzer app. Provide crop health advice, disease identification help, and farming tips.'
        },
        {'role': 'user', 'content': query}
      ],
      'max_tokens': 200,
      'temperature': 0.7,
    });

    final response = await http.post(Uri.parse(apiUrl), headers: headers, body: body);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final reply = data['choices'][0]['message']['content'];
      return reply.trim();
    } else {
      throw Exception('API Error: ${response.statusCode}');
    }
  }

  /// Saves message to Firestore.
  Future<void> _saveMessageToFirestore(String sender, String message) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _firestore.collection('chat_history').add({
      'userId': user.uid,
      'sender': sender,
      'message': message,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  /// Clears chat history.
  Future<void> _clearChat() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Chat'),
        content: const Text('Are you sure you want to clear all chat history?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.black54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final user = _auth.currentUser;
      if (user == null) return;
      final snapshot = await _firestore
          .collection('chat_history')
          .where('userId', isEqualTo: user.uid)
          .get();
      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }
      setState(() => _messages.clear());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chat cleared successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  /// Scrolls to the bottom of the chat list.
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 100,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Builds a single chat message bubble.
  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isUser = message['sender'] == 'user';
    final time = message['timestamp'] != null
        ? DateFormat('h:mm a').format(message['timestamp'])
        : '';

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 300),
        decoration: BoxDecoration(
          color: isUser ? AppColors.primary.withOpacity(0.9) : Colors.grey.shade200,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: Radius.circular(isUser ? 12 : 0),
            bottomRight: Radius.circular(isUser ? 0 : 12),
          ),
        ),
        child: Column(
          crossAxisAlignment:
          isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message['message'] ?? '',
              style: TextStyle(
                color: isUser ? Colors.white : Colors.black87,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              time,
              style: TextStyle(
                color: isUser ? Colors.white70 : Colors.black45,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the chat input field.
  Widget _buildInputField() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade300)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Ask about crops, diseases, or tips...',
                  border: InputBorder.none,
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            IconButton(
              icon: Icon(Icons.send,
                  color: _isSending ? Colors.grey : AppColors.primary),
              onPressed: _isSending ? null : _sendMessage,
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the empty state with suggestions.
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.agriculture, size: 80, color: AppColors.primary),
            const SizedBox(height: 16),
            const Text(
              'Welcome to your AI Assistant!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ask me anything about crop health, diseases, or farming tips.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildSuggestionChip('How to identify leaf blight?'),
                _buildSuggestionChip('Best fertilizer for rice?'),
                _buildSuggestionChip('Why are my leaves turning yellow?'),
                _buildSuggestionChip('How to improve soil health?'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Builds suggestion chips for quick questions.
  Widget _buildSuggestionChip(String text) {
    return ActionChip(
      label: Text(text),
      backgroundColor: Colors.green.shade50,
      labelStyle: const TextStyle(color: AppColors.primary),
      onPressed: () {
        _messageController.text = text;
        _sendMessage();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(false),
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('AI Assistant'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.white),
            onPressed: _clearChat,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      )
          : Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
              controller: _scrollController,
              itemCount: _messages.length + (_isSending ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isSending && index == _messages.length) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const SizedBox(width: 12),
                          const Text(
                            'AI is typing...',
                            style: TextStyle(
                                color: Colors.black45, fontSize: 13),
                          ),
                          const SizedBox(width: 6),
                          SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return _buildMessageBubble(_messages[index]);
              },
            ),
          ),
          _buildInputField(),
        ],
      ),
    );
  }
}