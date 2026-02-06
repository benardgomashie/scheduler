import 'package:flutter/material.dart';
import 'package:myapp/models/chat_message.dart';
import 'package:myapp/services/generative_ai_service.dart';
import 'package:myapp/widgets/chat_message_widget.dart';
import 'package:myapp/widgets/message_input.dart';
import 'package:provider/provider.dart';
import 'package:myapp/theme.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final GenerativeAIService _aiService = GenerativeAIService();
  final List<ChatMessage> _messages = [];

  void _sendMessage(String text) async {
    if (text.isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(text: text, type: ChatMessageType.user));
    });

    final aiResponse = await _aiService.generateText(text);

    setState(() {
      _messages.add(ChatMessage(text: aiResponse, type: ChatMessageType.ai));
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scheduler'),
        actions: [
          IconButton(
            icon: Icon(
              themeProvider.themeMode == ThemeMode.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
            ),
            onPressed: () => themeProvider.toggleTheme(),
            tooltip: 'Toggle Theme',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                return ChatMessageWidget(message: _messages[index]);
              },
            ),
          ),
          MessageInput(onSendMessage: _sendMessage),
        ],
      ),
    );
  }
}
