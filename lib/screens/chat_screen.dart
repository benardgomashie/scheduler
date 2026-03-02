import 'package:flutter/material.dart';
import 'package:myapp/models/chat_message.dart';
import 'package:myapp/models/intent.dart';
import 'package:myapp/services/generative_ai_service.dart';
import 'package:myapp/widgets/chat_message_widget.dart';
import 'package:myapp/widgets/message_input.dart';
import 'package:myapp/widgets/event_suggestions_widget.dart';
import 'package:myapp/theme.dart';
import 'package:provider/provider.dart';
import 'package:myapp/providers/schedule_provider.dart';
import 'package:myapp/services/intent_parser_service.dart';
import 'package:myapp/services/scheduling_optimizer_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final GenerativeAIService _aiService = GenerativeAIService.instance;
  final IntentParserService _intentParser = IntentParserService();
  final SchedulingOptimizerService _optimizer = SchedulingOptimizerService();
  final List<ChatMessage> _messages = [];
  
  List<EventSuggestion>? _currentSuggestions;
  SchedulingIntent? _currentIntent;
  bool _isProcessing = false;

  void _sendMessage(String text) async {
    if (text.isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(text: text, type: ChatMessageType.user));
      _isProcessing = true;
    });

    try {
      // Parse scheduling intent from message
      final intent = await _intentParser.parseSchedulingIntent(text);
      
      final scheduleProvider = context.read<ScheduleProvider>();
      final currentSchedule = scheduleProvider.currentSchedule;

      if (currentSchedule == null) {
        setState(() {
          _messages.add(
            ChatMessage(
              text: 'Create a schedule first, then I can suggest and place events for you.',
              type: ChatMessageType.ai,
            ),
          );
        });
        return;
      }
      
      // If high confidence scheduling intent detected
      if (intent.confidence > 0.6 && intent.canCreateEvent()) {
        // Generate suggestions
        final suggestions = _optimizer.suggestEventTimes(
          intent,
          currentSchedule,
          scheduleProvider.userPreferences,
          scheduleProvider.constraintProfile,
          daysAhead: 7,
        );
        
        setState(() {
          _currentSuggestions = suggestions;
          _currentIntent = intent;
        });
        
        // Add system message about suggestions
        setState(() {
          _messages.add(ChatMessage(
            text: 'I found "${intent.eventTitle}" in your message. I\'ve suggested ${suggestions.length} optimal times based on your schedule and energy levels.',
            type: ChatMessageType.ai,
          ));
        });
      } else {
        // Get general AI response for non-scheduling messages
        final aiResponse = await _aiService.generateResponse(text);
        setState(() {
          _messages.add(ChatMessage(text: aiResponse, type: ChatMessageType.ai));
        });
      }
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(
          text: 'Sorry, I encountered an error: ${e.toString()}',
          type: ChatMessageType.ai,
        ));
      });
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _selectSuggestion(EventSuggestion suggestion) async {
    final intent = _currentIntent;
    final scheduleProvider = context.read<ScheduleProvider>();
    if (intent == null || scheduleProvider.currentSchedule == null) {
      setState(() {
        _messages.add(
          ChatMessage(
            text: 'I could not place that suggestion because no active schedule was found.',
            type: ChatMessageType.ai,
          ),
        );
      });
      return;
    }

    final now = DateTime.now();
    final event = intent
        .toEvent(startTime: suggestion.startTime)
        .copyWith(
          endTime: suggestion.endTime,
          createdAt: now,
          updatedAt: now,
        );
    final added = await scheduleProvider.addEvent(event);
    if (!mounted) return;

    if (added) {
      setState(() {
        _messages.add(
          ChatMessage(
            text: 'Added "${event.title}" to your schedule at ${suggestion.suggestedTime}.',
            type: ChatMessageType.ai,
          ),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Event added from suggestion')),
      );
    } else {
      setState(() {
        _messages.add(
          ChatMessage(
            text: 'I could not add that event. Please try again.',
            type: ChatMessageType.ai,
          ),
        );
      });
    }

    setState(() {
      _currentSuggestions = null;
      _currentIntent = null;
    });
  }

  void _dismissSuggestions() {
    setState(() {
      _currentSuggestions = null;
      _currentIntent = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule Assistant'),
        elevation: 0,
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
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                return ChatMessageWidget(message: _messages[index]);
              },
            ),
          ),
          if (_currentSuggestions != null && _currentSuggestions!.isNotEmpty)
            EventSuggestionsWidget(
              suggestions: _currentSuggestions!,
              onDismiss: _dismissSuggestions,
              onSelectTime: _selectSuggestion,
            ),
          MessageInput(
            onSendMessage: _sendMessage,
            isLoading: _isProcessing,
          ),
        ],
      ),
    );
  }
}
