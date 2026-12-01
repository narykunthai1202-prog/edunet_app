import 'package:edunest_app/features/post/domain/post_share_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PostShareLink', () {
    test('builds a post app link', () {
      expect(
        PostShareLink.forPost('post-123'),
        Uri.parse('edunest://post/post-123'),
      );
    });

    test('reads a post id from a valid app link', () {
      expect(
        PostShareLink.postIdFromUri(Uri.parse('edunest://post/post-123')),
        'post-123',
      );
    });

    test('rejects links that do not identify one post', () {
      expect(
        PostShareLink.postIdFromUri(Uri.parse('https://edunest.app/post/123')),
        isNull,
      );
      expect(PostShareLink.postIdFromUri(Uri.parse('edunest://post')), isNull);
      expect(
        PostShareLink.postIdFromUri(
          Uri.parse('edunest://post/post-123/comments'),
        ),
        isNull,
      );
    });
  });
}
