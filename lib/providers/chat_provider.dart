import 'dart:async';
import 'package:flutter/material.dart';
import '../models/message.dart';
import '../services/firestore_service.dart';

/// Provider for chat/messaging state management
class ChatProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<Message> _messages = [];
  String? _chatId;
  String? _userId;
  String? _userName;
  bool _isLoading = false;
  StreamSubscription? _subscription;

  // Getters
  List<Message> get messages => _messages;
  String? get chatId => _chatId;
  bool get isLoading => _isLoading;

  /// Initialize chat for a user
  Future<void> initChat(String userId, String userName) async {
    _userId = userId;
    _userName = userName;
    _isLoading = true;
    notifyListeners();

    try {
      _chatId = await _firestoreService.getOrCreateChat(userId);
      _listenToMessages();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Listen to real-time message updates
  void _listenToMessages() {
    if (_chatId == null) return;

    _subscription?.cancel();
    _subscription = _firestoreService.getMessages(_chatId!).listen(
      (messages) {
        _messages = messages;
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  /// Send a message
  Future<void> sendMessage(String text) async {
    if (_chatId == null || _userId == null || text.trim().isEmpty) return;

    final message = Message(
      id: '',
      senderId: _userId!,
      senderName: _userName ?? 'User',
      text: text.trim(),
    );

    await _firestoreService.sendMessage(_chatId!, message);

    // Auto-reply from support (simulated)
    _sendAutoReply(text.trim());
  }

  /// Simulate an auto-reply from support
  Future<void> _sendAutoReply(String userMessage) async {
    if (_chatId == null) return;

    await Future.delayed(const Duration(seconds: 2));

    String replyText;
    final lowerMsg = userMessage.toLowerCase();

    if (lowerMsg.contains('hello') ||
        lowerMsg.contains('hi') ||
        lowerMsg.contains('hey')) {
      replyText =
          'Hello! 👋 Welcome to ShopZone support. How can I help you today?';
    } else if (lowerMsg.contains('order') || lowerMsg.contains('delivery')) {
      replyText =
          'I can help you with your order! Could you please provide your order ID? You can find it in the Orders section of the app.';
    } else if (lowerMsg.contains('return') || lowerMsg.contains('refund')) {
      replyText =
          "We're sorry to hear that! Our return policy allows returns within 30 days of delivery. Would you like to start a return process?";
    } else if (lowerMsg.contains('price') || lowerMsg.contains('discount')) {
      replyText =
          "Great question! We have regular promotions and flash deals. Check the home screen for the latest offers! 🎉";
    } else if (lowerMsg.contains('thank')) {
      replyText =
          "You're welcome! 😊 Is there anything else I can help you with?";
    } else {
      replyText =
          "Thank you for your message! Our team will review this and get back to you shortly. In the meantime, feel free to browse our latest products! 🛍️";
    }

    final reply = Message(
      id: '',
      senderId: 'support_bot',
      senderName: 'ShopZone Support',
      text: replyText,
    );

    await _firestoreService.sendMessage(_chatId!, reply);
  }

  /// Clear state on logout
  void clearState() {
    _subscription?.cancel();
    _messages = [];
    _chatId = null;
    _userId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
