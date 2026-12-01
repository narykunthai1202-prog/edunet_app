import 'package:flutter/material.dart';
import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../post/domain/post_share_link.dart';
import '../../post/presentation/pages/post_detail_page.dart';
import '../models/message_model.dart';

// Color of the double-check when the message was seen
const Color _kSeenTick = Color(0xFFF2C6D6);

class _EduNestPostLinkifier extends Linkifier {
  const _EduNestPostLinkifier();

  static final _postLinkPattern = RegExp(r'edunest://post/[^\s]+');

  @override
  List<LinkifyElement> parse(
    List<LinkifyElement> elements,
    LinkifyOptions options,
  ) {
    final linkified = <LinkifyElement>[];
    for (final element in elements) {
      if (element is! TextElement) {
        linkified.add(element);
        continue;
      }

      var lastMatchEnd = 0;
      for (final match in _postLinkPattern.allMatches(element.text)) {
        if (match.start > lastMatchEnd) {
          linkified.add(
            TextElement(element.text.substring(lastMatchEnd, match.start)),
          );
        }
        linkified.add(UrlElement(match.group(0)!));
        lastMatchEnd = match.end;
      }
      if (lastMatchEnd < element.text.length) {
        linkified.add(TextElement(element.text.substring(lastMatchEnd)));
      }
    }
    return linkified;
  }
}

class ChatTextBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;
  final String formattedTime;

  const ChatTextBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.formattedTime,
  });

  bool _isUrl(String text) {
    return text.startsWith('http://') || text.startsWith('https://');
  }

  /// Opens a tapped link in the browser (or a new tab on web).
  Future<void> _openLink(BuildContext context, LinkableElement link) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final uri = Uri.parse(link.url);
      final postId = PostShareLink.postIdFromUri(uri);
      if (postId != null) {
        await Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => PostDetailPage(postId: postId),
          ),
        );
        return;
      }

      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Could not open this link')),
        );
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open this link')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final textColor = isMe ? Colors.white : colors.onSurface;
    // Light blue on my blue bubble, normal blue on the other person's bubble.
    final linkColor =
        isMe ? const Color(0xFFBFDBFE) : const Color(0xFF2563EB);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.75,
      ),
      decoration: BoxDecoration(
        color: isMe
            ? const Color.fromARGB(255, 43, 92, 238)
            : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          if (!isMe)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ↩️ FORWARDED INDICATOR BADGE
          if (message.isForwarded) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.reply_rounded, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    'Forwarded',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // 🖼️ Quoted Reply Preview
          if (message.replyToText != null &&
              message.replyToText!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(6),
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: isMe
                    ? Colors.white.withValues(alpha: 0.2)
                    : colors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border(
                  left: BorderSide(
                    color: isMe
                        ? Colors.white
                        : const Color.fromARGB(255, 192, 187, 190),
                    width: 3,
                  ),
                ),
              ),
              child: _isUrl(message.replyToText!)
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.network(
                            message.replyToText!,
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Photo',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isMe ? Colors.white70 : colors.onSurface,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      message.replyToText!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: isMe ? Colors.white70 : colors.onSurface,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
            ),
          ],

          // Message text. Deleted messages show a plain placeholder,
          // everything else is linkified so links can be tapped.
          if (message.isDeleted)
            const Text(
              '🚫 This message was deleted',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 15,
                fontStyle: FontStyle.italic,
              ),
            )
          else
            Linkify(
              text: message.text,
              onOpen: (link) => _openLink(context, link),
              linkifiers: const [
                _EduNestPostLinkifier(),
                UrlLinkifier(),
                EmailLinkifier(),
              ],
              options: const LinkifyOptions(
                humanize: false, // keep the full link visible
                looseUrl: true, // also detect "google.com" without http
                defaultToHttps: true,
              ),
              style: TextStyle(color: textColor, fontSize: 15),
              linkStyle: TextStyle(
                color: linkColor,
                fontSize: 15,
                decoration: TextDecoration.underline,
                decorationColor: linkColor,
              ),
            ),

          if (message.reactions.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              children: message.reactions.values.map((emoji) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Text(emoji, style: const TextStyle(fontSize: 12)),
                );
              }).toList(),
            ),
          ],

          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formattedTime,
                style: TextStyle(
                  fontSize: 10,
                  color: isMe ? Colors.white70 : colors.onSurfaceVariant,
                ),
              ),
              if (isMe) ...[
                const SizedBox(width: 4),
                Icon(
                  message.isSeen ? Icons.done_all : Icons.done,
                  size: 14,
                  color: message.isSeen ? _kSeenTick : Colors.white70,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
