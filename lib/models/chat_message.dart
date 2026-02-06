import 'package:flutter/material.dart';

enum ChatMessageType { user, ai }

class ChatMessage {
  final String text;
  final ChatMessageType type;

  ChatMessage({required this.text, required this.type});
}
