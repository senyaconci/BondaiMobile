import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/participant_provider.dart';
import '../services/api_service.dart';
import '../widgets/chat_widget.dart';
import '../theme/app_theme.dart';

class AiQueryScreen extends StatefulWidget {
  const AiQueryScreen({super.key});

  /// Show as full-screen modal
  static void show(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const AiQueryScreen(),
      ),
    );
  }

  @override
  State<AiQueryScreen> createState() => _AiQueryScreenState();
}

class _AiQueryScreenState extends State<AiQueryScreen> {
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;

  Future<void> _sendMessage(String message) async {
    final participant = context.read<ParticipantProvider>().participant;
    if (participant == null) return;

    setState(() {
      _messages.add(ChatMessage(
        id: 'user-${DateTime.now().millisecondsSinceEpoch}',
        content: message,
        isUser: true,
      ));
      _isLoading = true;
    });

    try {
      final response = await ApiService().sendAiQuery(
        poolId: participant.poolId,
        participantId: participant.id,
        message: message,
      );

      if (response != null && response['success'] == true) {
        setState(() {
          _messages.add(ChatMessage(
            id: 'ai-${DateTime.now().millisecondsSinceEpoch}',
            content: response['message'] ?? 'No response',
            isUser: false,
          ));
        });
      } else {
        setState(() {
          _messages.add(ChatMessage(
            id: 'error-${DateTime.now().millisecondsSinceEpoch}',
            content: 'Sorry, I encountered an error. Please try again.',
            isUser: false,
          ));
        });
      }
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(
          id: 'error-${DateTime.now().millisecondsSinceEpoch}',
          content: 'Sorry, something went wrong. Please try again.',
          isUser: false,
        ));
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final participant = context.watch<ParticipantProvider>().participant;
    final queryTarget = participant?.isBuyer == true ? 'sellers' : 'buyers';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Minimal header with close button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Expanded(
                    child: Text(
                      'AI Assistant',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  // Balance the close button
                  const SizedBox(width: 48),
                ],
              ),
            ),
            
            // Chat widget takes all remaining space
            Expanded(
              child: ChatWidget(
                messages: _messages,
                isLoading: _isLoading,
                onSendMessage: _sendMessage,
                placeholder: 'Ask about $queryTarget...',
                emptyTitle: 'AI Assistant',
                emptySubtitle: 'Ask me anything about the $queryTarget\nin your trading pool!',
                emptyIcon: Icons.smart_toy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

