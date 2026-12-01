import 'package:edunest_app/features/chat/models/message_model.dart';
import 'package:edunest_app/features/chat/widgets/chat_text_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Edunest post links in chat are rendered as tappable links', (
    tester,
  ) async {
    const postLink = 'edunest://post/post-123';
    final message = MessageModel(
      messageId: 'message-1',
      senderId: 'sender-1',
      receiverId: 'receiver-1',
      text: 'View this post in EduNest:\n$postLink',
      timestamp: DateTime(2026),
      isSeen: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatTextBubble(
            message: message,
            isMe: false,
            formattedTime: '10:00 AM',
          ),
        ),
      ),
    );

    final hasTappablePostLink = tester
        .widgetList<RichText>(find.byType(RichText))
        .any((richText) => _hasTappableSpan(richText.text, postLink));

    expect(hasTappablePostLink, isTrue);
  });
}

bool _hasTappableSpan(InlineSpan span, String text) {
  if (span is! TextSpan) return false;
  if (span.text == text && span.recognizer != null) return true;

  return span.children?.any((child) => _hasTappableSpan(child, text)) ?? false;
}
