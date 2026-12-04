import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:edunest_app/core/services/cloudinary_deletion_service.dart';
import 'package:edunest_app/features/post/domain/entities/comment.dart';
import 'package:edunest_app/features/post/domain/entities/post.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/repos/post_repos.dart';

class FirebasePostRepo implements PostRepo {
  //store the post in a collection called 'posts' in firestore
  final CollectionReference postscollection = FirebaseFirestore.instance
      .collection('posts');
  final usercollection = FirebaseFirestore.instance.collection('users');

  String? get _currentViewerId => FirebaseAuth.instance.currentUser?.uid;

  Future<List<Post>> _filterBlockedPosts(
    List<Post> posts,
    String? viewerUserId,
  ) async {
    if (viewerUserId == null || viewerUserId.isEmpty || posts.isEmpty) {
      return posts;
    }

    final blockedByViewer = await usercollection
        .doc(viewerUserId)
        .collection('blocked')
        .get();
    final blockedUserIds = blockedByViewer.docs.map((doc) => doc.id).toSet();
    final authorIds = posts
        .map((post) => post.userId)
        .where(
          (authorId) =>
              authorId.isNotEmpty &&
              authorId != viewerUserId &&
              !blockedUserIds.contains(authorId),
        )
        .toSet();
    final blockedByAuthors = <String>{};

    await Future.wait(
      authorIds.map((authorId) async {
        final blockDoc = await usercollection
            .doc(authorId)
            .collection('blocked')
            .doc(viewerUserId)
            .get();
        if (blockDoc.exists) blockedByAuthors.add(authorId);
      }),
    );

    return posts
        .where(
          (post) =>
              post.userId == viewerUserId ||
              (!blockedUserIds.contains(post.userId) &&
                  !blockedByAuthors.contains(post.userId)),
        )
        .toList();
  }

  Future<bool> _isBlockedEitherWay(
    String firstUserId,
    String secondUserId,
  ) async {
    if (firstUserId == secondUserId) return false;

    final blockDocs = await Future.wait([
      usercollection
          .doc(firstUserId)
          .collection('blocked')
          .doc(secondUserId)
          .get(),
      usercollection
          .doc(secondUserId)
          .collection('blocked')
          .doc(firstUserId)
          .get(),
    ]);
    return blockDocs.any((doc) => doc.exists);
  }

  @override
  Future<void> createPost(Post post) async {
    try {
      await postscollection.doc(post.id).set(post.toJson());
    } catch (e) {
      throw Exception('Failed to create post: $e');
    }
  }

  @override
  Future<void> deletePost(String postId, {String? userId}) async {
    try {
      final postDoc = await postscollection.doc(postId).get();
      if (!postDoc.exists) return;
      final data = postDoc.data() as Map<String, dynamic>;
      final postOwnerId = data['userId']?.toString() ?? '';

      // Ensure only the owner can delete
      if (userId != null &&
          userId.isNotEmpty &&
          postOwnerId.isNotEmpty &&
          userId != postOwnerId) {
        throw Exception('You can only delete your own posts');
      }

      await postscollection.doc(postId).update({
        'isDeleted': true,
        'deletedAt': FieldValue.serverTimestamp(),
        'deletedBy': userId ?? postOwnerId,
      });
    } catch (e) {
      throw Exception('Failed to delete post: $e');
    }
  }

  @override
  Future<void> softDeletePost(String postId, String userId) async {
    await deletePost(postId, userId: userId);
  }

  @override
  Future<void> restorePost(String postId, String userId) async {
    try {
      final postDoc = await postscollection.doc(postId).get();
      if (!postDoc.exists) throw Exception('Post not found');
      final data = postDoc.data() as Map<String, dynamic>;
      final postOwnerId = data['userId']?.toString() ?? '';

      if (userId != postOwnerId) {
        throw Exception('Only the post owner can restore this post');
      }

      await postscollection.doc(postId).update({
        'isDeleted': false,
        'deletedAt': FieldValue.delete(),
        'deletedBy': FieldValue.delete(),
      });
    } catch (e) {
      throw Exception('Failed to restore post: $e');
    }
  }

  @override
  Future<void> permanentlyDeletePost(String postId, String userId) async {
    try {
      final postDoc = await postscollection.doc(postId).get();
      if (!postDoc.exists) return;
      final data = postDoc.data() as Map<String, dynamic>;
      final postOwnerId = data['userId']?.toString() ?? '';

      if (userId != postOwnerId) {
        throw Exception('Only the post owner can permanently delete this post');
      }

      for (final url in {
        ...List<String>.from(data['imageUrls'] ?? const []),
        if (data['imageUrl'] is String) data['imageUrl'] as String,
        if (data['videoUrl'] is String) data['videoUrl'] as String,
      }) {
        await CloudinaryDeletionService.instance.deletePostMedia(
          postId: postId,
          url: url,
        );
      }

      await postscollection.doc(postId).delete();
    } catch (e) {
      throw Exception('Failed to permanently delete post: $e');
    }
  }

  @override
  Future<List<Post>> fetchRecentlyDeletedPosts(String userId) async {
    try {
      final snapshot = await postscollection
          .where('userId', isEqualTo: userId)
          .where('isDeleted', isEqualTo: true)
          .get();

      final now = DateTime.now();
      final List<Post> activeDeletedPosts = [];

      for (final doc in snapshot.docs) {
        final data = Map<String, dynamic>.from(
          doc.data() as Map<String, dynamic>,
        );
        data['id'] ??= doc.id;
        final post = Post.fromJson(data);

        // Check 30-day retention limit
        if (post.deletedAt != null) {
          final diff = now.difference(post.deletedAt!);
          if (diff.inDays >= 30) {
            // Expired -> permanently delete
            await permanentlyDeletePost(doc.id, userId);
            continue;
          }
        }
        activeDeletedPosts.add(post);
      }

      activeDeletedPosts.sort((a, b) {
        final aTime = a.deletedAt ?? a.timestamp;
        final bTime = b.deletedAt ?? b.timestamp;
        return bTime.compareTo(aTime);
      });

      return activeDeletedPosts;
    } catch (e) {
      throw Exception('Failed to fetch recently deleted posts: $e');
    }
  }

  @override
  Future<List<Post>> fetchLikedPosts(String userId) async {
    try {
      final snapshot = await postscollection
          .where('likes', arrayContains: userId)
          .get();

      final List<Post> likedPosts = [];
      for (final doc in snapshot.docs) {
        final data = Map<String, dynamic>.from(
          doc.data() as Map<String, dynamic>,
        );
        data['id'] ??= doc.id;
        final post = Post.fromJson(data);
        if (!post.isDeleted) {
          likedPosts.add(post);
        }
      }

      likedPosts.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return await _filterBlockedPosts(likedPosts, userId);
    } catch (e) {
      throw Exception('Failed to fetch liked posts: $e');
    }
  }

  @override
  Future<List<Post>> fetchAllPosts() async {
    try {
      final postsSnapshot = await postscollection
          .orderBy('timestamp', descending: true)
          .get();

      final List<Post> allPosts = postsSnapshot.docs
          .map((doc) => Post.fromJson(doc.data() as Map<String, dynamic>))
          .where((post) => !post.isDeleted)
          .toList();

      return await _filterBlockedPosts(allPosts, _currentViewerId);
    } catch (e) {
      throw Exception('Failed to fetch posts: $e');
    }
  }

  @override
  Future<Post?> fetchPostById(String postId) async {
    final postSnapshot = await postscollection.doc(postId).get();
    if (!postSnapshot.exists) return null;

    final data = Map<String, dynamic>.from(
      postSnapshot.data() as Map<String, dynamic>,
    );
    data['id'] ??= postSnapshot.id;
    final post = Post.fromJson(data);
    if (post.isDeleted) return null;
    final visiblePosts = await _filterBlockedPosts([post], _currentViewerId);
    return visiblePosts.isEmpty ? null : post;
  }

  @override
  Future<void> incrementShareCount(String postId) async {
    await postscollection.doc(postId).update({
      'shareCount': FieldValue.increment(1),
    });
  }

  @override
  Future<List<Post>> fetchPostsByUserId(String userId) async {
    try {
      final postSnapshot = await postscollection
          .where('userId', isEqualTo: userId)
          .get();
      //convert the snapshot to a list of posts to json
      final userPosts = postSnapshot.docs.map((doc) {
        final data = Map<String, dynamic>.from(
          doc.data() as Map<String, dynamic>,
        );
        data['id'] ??= doc.id;
        return Post.fromJson(data);
      }).toList();
      userPosts.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      final activePosts = userPosts.where((post) => !post.isDeleted).toList();
      return await _filterBlockedPosts(activePosts, _currentViewerId);
    } catch (e) {
      throw Exception('Failed to fetch posts by userId: $e');
    }
  }

  @override
  Future<void> toggleLikePost(String postId, String userId) async {
    try {
      final postDoc = await postscollection.doc(postId).get();
      if (postDoc.exists) {
        final post = Post.fromJson(postDoc.data() as Map<String, dynamic>);
        //check if user likes
        final hasLiked = post.likes.contains(userId);
        //update the like list
        if (hasLiked) {
          post.likes.remove(userId);
        } else {
          post.likes.add(userId);
        }
        //update the post document with new like list
        await postscollection.doc(postId).update({'likes': post.likes});
      } else {
        throw Exception("post not found");
      }
    } catch (e) {
      throw Exception("Error toggle like: $e");
    }
  }

  @override
  Future<void> addComment(String postId, Comment comment) async {
    try {
      //get post doc
      final postDoc = await postscollection.doc(postId).get();
      if (postDoc.exists) {
        final post = Post.fromJson(postDoc.data() as Map<String, dynamic>);
        //add the new comment
        post.comments.add(comment);
        //update the post document
        await postscollection.doc(postId).update({
          'comments': post.comments.map((comment) => comment.toJson()).toList(),
        });
      } else {
        throw Exception('Post not found');
      }
    } catch (e) {
      throw Exception('Error adding comment');
    }
  }

  @override
  Future<void> deleteComment(String postId, String commentId) async {
    try {
      //get post doc
      final postDoc = await postscollection.doc(postId).get();
      if (postDoc.exists) {
        final post = Post.fromJson(postDoc.data() as Map<String, dynamic>);
        //add the new comment
        post.comments.removeWhere((comment) => comment.id == commentId);
        //update the post document
        await postscollection.doc(postId).update({
          'comments': post.comments.map((comment) => comment.toJson()).toList(),
        });
      } else {
        throw Exception('Post not found');
      }
    } catch (e) {
      throw Exception('Error deleting comment');
    }
  }

  @override
  Future<List<Post>> fetchpostbyfollowing(String userId) async {
    try {
      // Get current user's document
      final currentUserDoc = await usercollection.doc(userId).get();

      if (!currentUserDoc.exists) {
        return [];
      }

      final currentUserData = currentUserDoc.data() as Map<String, dynamic>;

      // People that current user follows
      final followingIds = List<String>.from(
        currentUserData['following'] ?? [],
      );

      if (followingIds.isEmpty) {
        return [];
      }
      // and check whether they follow current user back.
      final List<String> mutualFriendIds = [];

      for (int i = 0; i < followingIds.length; i += 30) {
        final batch = followingIds.skip(i).take(30).toList();

        final usersSnapshot = await usercollection
            .where(FieldPath.documentId, whereIn: batch)
            .get();

        for (final doc in usersSnapshot.docs) {
          final userData = doc.data();

          final followers = List<String>.from(userData['followers'] ?? []);

          // Both users follow each other
          if (followers.contains(userId)) {
            mutualFriendIds.add(doc.id);
          }
        }
      }

      if (mutualFriendIds.isEmpty) {
        return [];
      }

      // Now fetch posts only from mutual friends
      final List<Post> followingPosts = [];

      for (int i = 0; i < mutualFriendIds.length; i += 30) {
        final batch = mutualFriendIds.skip(i).take(30).toList();

        final postSnapshot = await postscollection
            .where('userId', whereIn: batch)
            .where('privacy', isEqualTo: 'Friend')
            .get();

        final posts = postSnapshot.docs
            .map((doc) {
              final data = Map<String, dynamic>.from(
                doc.data() as Map<String, dynamic>,
              );

              data['id'] ??= doc.id;

              return Post.fromJson(data);
            })
            .where((post) => !post.isDeleted)
            .toList();

        followingPosts.addAll(posts);
      }

      // Newest posts first
      followingPosts.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      return await _filterBlockedPosts(followingPosts, userId);
    } catch (e) {
      throw Exception('Failed to fetch posts by following: $e');
    }
  }

  @override
  Future<List<Post>> fetchpostbypublic() async {
    try {
      final postSnapshot = await postscollection
          .where('privacy', isEqualTo: 'Public')
          .get();

      final posts = postSnapshot.docs
          .map((doc) {
            final data = Map<String, dynamic>.from(
              doc.data() as Map<String, dynamic>,
            );

            // Make sure ID exists
            data['id'] ??= doc.id;

            return Post.fromJson(data);
          })
          .where((post) => !post.isDeleted)
          .toList();

      posts.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return await _filterBlockedPosts(posts, _currentViewerId);
    } catch (e) {
      print('🔥 FETCH PUBLIC POSTS ERROR: $e');
      throw Exception('Failed to fetch posts by public: $e');
    }
  }

  @override
  Future<bool> isPostSaved(String postId, String userId) async {
    try {
      final userDoc = await usercollection.doc(userId).get();

      if (!userDoc.exists) {
        return false;
      }

      final userData = userDoc.data() as Map<String, dynamic>;

      final List<String> savedPosts = List<String>.from(
        userData['savedPosts'] ?? [],
      );

      return savedPosts.contains(postId);
    } catch (e) {
      throw Exception('Failed to check saved post: $e');
    }
  }

  @override
  Future<void> toggleSavedPost(String postId, String userId) async {
    try {
      final userRef = usercollection.doc(userId);
      final postRef = postscollection.doc(postId);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final userSnapshot = await transaction.get(userRef);
        final postSnapshot = await transaction.get(postRef);

        if (!userSnapshot.exists) {
          throw Exception('User not found');
        }

        if (!postSnapshot.exists) {
          throw Exception('Post not found');
        }

        final userData = userSnapshot.data() as Map<String, dynamic>;
        final postData = postSnapshot.data() as Map<String, dynamic>;

        final savedPosts = List<String>.from(userData['savedPosts'] ?? []);

        final savedBy = List<String>.from(postData['savedBy'] ?? []);

        final isSaved = savedPosts.contains(postId);

        if (isSaved) {
          savedPosts.remove(postId);
          savedBy.remove(userId);
        } else {
          savedPosts.add(postId);
          savedBy.add(userId);
        }

        transaction.update(userRef, {'savedPosts': savedPosts});

        transaction.update(postRef, {'savedBy': savedBy});
      });
    } catch (e) {
      throw Exception('Error toggling saved post: $e');
    }
  }

  @override
  Future<List<Post>> fetchSavedPosts(String userId) async {
    try {
      final userDoc = await usercollection.doc(userId).get();

      if (!userDoc.exists) {
        return [];
      }

      final userData = userDoc.data() as Map<String, dynamic>;

      final List<String> savedPostIds = List<String>.from(
        userData['savedPosts'] ?? [],
      );

      if (savedPostIds.isEmpty) {
        return [];
      }

      final List<Post> savedPosts = [];

      // Firestore whereIn limit
      for (int i = 0; i < savedPostIds.length; i += 30) {
        final batch = savedPostIds.skip(i).take(30).toList();

        final snapshot = await postscollection
            .where(FieldPath.documentId, whereIn: batch)
            .get();

        final posts = snapshot.docs
            .map((doc) => Post.fromJson(doc.data() as Map<String, dynamic>))
            .where((post) => !post.isDeleted)
            .toList();

        savedPosts.addAll(posts);
      }

      // Newest saved posts first
      savedPosts.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      return await _filterBlockedPosts(savedPosts, userId);
    } catch (e) {
      throw Exception('Failed to fetch saved posts: $e');
    }
  }

  @override
  Future<List<Post>> fetchVisiblePostsByUserId(
    String profileUserId,
    String? viewerUserId,
  ) async {
    try {
      if (viewerUserId != null &&
          await _isBlockedEitherWay(viewerUserId, profileUserId)) {
        return [];
      }

      final postSnapshot = await postscollection
          .where('userId', isEqualTo: profileUserId)
          .get();

      final posts = postSnapshot.docs
          .map((doc) {
            final data = Map<String, dynamic>.from(
              doc.data() as Map<String, dynamic>,
            );

            data['id'] ??= doc.id;

            return Post.fromJson(data);
          })
          .where((post) => !post.isDeleted)
          .toList();

      // Get the profile owner's user document
      final profileUserDoc = await usercollection.doc(profileUserId).get();

      if (!profileUserDoc.exists) {
        return [];
      }

      final profileUserData = profileUserDoc.data() as Map<String, dynamic>;

      // Check whether viewer follows profile owner
      final viewerFollowsOwner =
          viewerUserId != null &&
          profileUserData['followers']?.contains(viewerUserId) == true;

      // Check whether profile owner follows viewer
      bool ownerFollowsViewer = false;

      if (viewerUserId != null) {
        final viewerDoc = await usercollection.doc(viewerUserId).get();

        if (viewerDoc.exists) {
          final viewerData = viewerDoc.data() as Map<String, dynamic>;

          final List<String> viewerFollowing = List<String>.from(
            viewerData['following'] ?? [],
          );

          ownerFollowsViewer = viewerFollowing.contains(profileUserId);
        }
      }

      final List<Post> visiblePosts = posts.where((post) {
        // Owner can see everything on their own profile
        if (viewerUserId == profileUserId) {
          return true;
        }

        // PUBLIC
        if (post.privacy == 'Public') {
          return true;
        }

        // ONLY ME
        if (post.privacy == 'private') {
          return false;
        }

        // FRIENDS / FOLLOWING
        if (post.privacy == 'Friend') {
          return viewerFollowsOwner && ownerFollowsViewer;
        }

        return false;
      }).toList();

      visiblePosts.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      return visiblePosts;
    } catch (e) {
      throw Exception('Failed to fetch visible posts by userId: $e');
    }
  }

  @override
  Future<void> editPost(Post post) async {
    try {
      await postscollection.doc(post.id).update(post.toJson());
    } catch (e) {
      throw Exception('Failed to edit post: $e');
    }
  }

  // Recursively update any comment or reply by its unique ID.
  Comment _updateCommentTree(
    Comment node,
    String targetId,
    Comment Function(Comment target) update,
  ) {
    if (node.id == targetId) return update(node);

    var found = false;
    final updatedReplies = node.replies.map((reply) {
      if (_containsCommentId(reply, targetId)) {
        found = true;
        return _updateCommentTree(reply, targetId, update);
      }
      return reply;
    }).toList();

    return found ? node.CopyWith(replies: updatedReplies) : node;
  }

  bool _containsCommentId(Comment node, String targetId) {
    if (node.id == targetId) return true;
    return node.replies.any((reply) => _containsCommentId(reply, targetId));
  }

  List<Comment> _updateCommentList(
    List<Comment> comments,
    String targetId,
    Comment Function(Comment target) update,
  ) {
    if (!comments.any((comment) => _containsCommentId(comment, targetId))) {
      throw Exception('Comment or reply not found: $targetId');
    }
    return comments
        .map((comment) => _updateCommentTree(comment, targetId, update))
        .toList();
  }

  List<Comment> _deleteCommentFromTree(
    List<Comment> comments,
    String targetId,
  ) {
    return comments
        .where((comment) => comment.id != targetId)
        .map(
          (comment) => comment.CopyWith(
            replies: _deleteCommentFromTree(comment.replies, targetId),
          ),
        )
        .toList();
  }

  @override
  Future<void> addReply(String postId, String commentId, Comment reply) async {
    try {
      final postRef = postscollection.doc(postId);
      final postDoc = await postRef.get();
      if (!postDoc.exists) throw Exception('Post not found');

      final data = Map<String, dynamic>.from(
        postDoc.data() as Map<String, dynamic>,
      );
      data['id'] ??= postDoc.id;
      final post = Post.fromJson(data);
      final updatedComments = _updateCommentList(
        post.comments,
        commentId,
        (parent) => parent.CopyWith(replies: [...parent.replies, reply]),
      );
      await postRef.update({
        'comments': updatedComments.map((comment) => comment.toJson()).toList(),
      });
    } catch (e) {
      throw Exception('Failed to add reply: $e');
    }
  }

  @override
  Future<void> deleteReply(
    String postId,
    String commentId,
    String replyId,
  ) async {
    try {
      final postRef = postscollection.doc(postId);
      final postDoc = await postRef.get();
      if (!postDoc.exists) throw Exception('Post not found');

      final data = Map<String, dynamic>.from(
        postDoc.data() as Map<String, dynamic>,
      );
      data['id'] ??= postDoc.id;
      final post = Post.fromJson(data);
      if (!_containsCommentIdInList(post.comments, replyId)) {
        throw Exception('Reply not found: $replyId');
      }
      final updatedComments = _deleteCommentFromTree(post.comments, replyId);
      await postRef.update({
        'comments': updatedComments.map((comment) => comment.toJson()).toList(),
      });
    } catch (e) {
      throw Exception('Failed to delete reply: $e');
    }
  }

  bool _containsCommentIdInList(List<Comment> comments, String targetId) {
    return comments.any((comment) => _containsCommentId(comment, targetId));
  }

  @override
  Future<void> toggleCommentReaction(
    String postId,
    String commentId,
    String userId,
  ) async {
    try {
      final postRef = postscollection.doc(postId);
      final postDoc = await postRef.get();
      if (!postDoc.exists) throw Exception('Post not found');

      final data = Map<String, dynamic>.from(
        postDoc.data() as Map<String, dynamic>,
      );
      data['id'] ??= postDoc.id;
      final post = Post.fromJson(data);
      final updatedComments = _updateCommentList(post.comments, commentId, (
        target,
      ) {
        final reactions = List<String>.from(target.reactions);
        if (reactions.contains(userId)) {
          reactions.remove(userId);
        } else {
          reactions.add(userId);
        }
        return target.CopyWith(reactions: reactions);
      });
      await postRef.update({
        'comments': updatedComments.map((comment) => comment.toJson()).toList(),
      });
    } catch (e) {
      throw Exception('Failed to toggle comment reaction: $e');
    }
  }

  @override
  Future<List<Map<String, dynamic>>> searchUsersForMention(
    String query,
    String currentUserId,
  ) async {
    final searchText = query.trim().toLowerCase();

    if (searchText.isEmpty) return [];

    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .limit(100)
        .get();

    final results = <Map<String, dynamic>>[];

    for (final doc in snapshot.docs) {
      if (doc.id == currentUserId) continue;

      final data = doc.data();

      final name =
          (data['name'] ??
                  data['fullName'] ??
                  data['fullname'] ??
                  data['displayName'] ??
                  data['username'] ??
                  '')
              .toString();

      if (name.toLowerCase().contains(searchText)) {
        results.add({
          'uid': doc.id,
          'name': name,
          'profileImageUrl': data['profileImageUrl']?.toString() ?? '',
        });
      }

      if (results.length >= 10) break;
    }

    return results;
  }
}
