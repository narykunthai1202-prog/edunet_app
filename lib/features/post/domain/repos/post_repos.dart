import 'package:edunest_app/features/post/domain/entities/comment.dart';
import 'package:edunest_app/features/post/domain/entities/post.dart';

abstract class PostRepo {
  Future<List<Post>> fetchAllPosts();
  Future<Post?> fetchPostById(String postId);
  Future<void> incrementShareCount(String postId);
  Future<void> createPost(Post post);
  Future<void> deletePost(String postId, {String? userId});
  Future<List<Post>> fetchPostsByUserId(String userId);

  // Soft deletion, restore, and permanent delete
  Future<void> softDeletePost(String postId, String userId);
  Future<void> restorePost(String postId, String userId);
  Future<void> permanentlyDeletePost(String postId, String userId);
  Future<List<Post>> fetchRecentlyDeletedPosts(String userId);

  // Liked posts
  Future<List<Post>> fetchLikedPosts(String userId);

  // Post like
  Future<void> toggleLikePost(String postId, String userId);

  // Comments
  Future<void> addComment(String postId, Comment comment);
  Future<void> deleteComment(String postId, String commentId);

  // Comment reaction
  Future<void> toggleCommentReaction(
    String postId,
    String commentId,
    String userId,
  );

  // Comment reply
  Future<void> addReply(String postId, String commentId, Comment reply);

  Future<void> deleteReply(String postId, String commentId, String replyId);

  // Following / Public posts
  Future<List<Post>> fetchpostbyfollowing(String userId);
  Future<List<Post>> fetchpostbypublic();

  // Saved posts
  Future<void> toggleSavedPost(String postId, String userId);
  Future<List<Post>> fetchSavedPosts(String userId);
  Future<bool> isPostSaved(String postId, String userId);

  // Profile privacy
  Future<List<Post>> fetchVisiblePostsByUserId(
    String profileUserId,
    String? viewerUserId,
  );

  // Edit post
  Future<void> editPost(Post post);
  Future<List<Map<String, dynamic>>> searchUsersForMention(
    String query,
    String currentUserId,
  );
}
