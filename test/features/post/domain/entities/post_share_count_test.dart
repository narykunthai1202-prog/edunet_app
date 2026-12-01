import 'package:edunest_app/features/post/domain/entities/post.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('share count defaults to zero for existing posts', () {
    final post = Post.fromJson({
      'id': 'post-123',
      'userId': 'user-123',
      'name': 'User',
      'text': 'A post',
      'likes': <String>[],
      'comments': [],
      'privacy': 'Public',
      'savedBy': <String>[],
    });

    expect(post.shareCount, 0);
  });

  test('share count is preserved when a post is serialized', () {
    final post = Post(
      id: 'post-123',
      userId: 'user-123',
      userName: 'User',
      text: 'A post',
      timestamp: DateTime(2026),
      likes: [],
      comments: [],
      privacy: 'Public',
      savedBy: [],
      shareCount: 4,
    );

    expect(Post.fromJson(post.toJson()).shareCount, 4);
    expect(post.copyWith(text: 'Updated').shareCount, 4);
  });
}
