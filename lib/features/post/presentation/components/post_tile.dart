import 'dart:io';

import 'package:edunest_app/features/auth/domain/entities/app_user.dart';
import 'package:edunest_app/features/auth/presentation/cubits/auth_cabit.dart';
import 'package:edunest_app/features/chat/services/chat_service.dart';
import 'package:edunest_app/features/chat/widgets/forward_contact_sheet.dart';
import 'package:edunest_app/features/post/data/img_download_services.dart';
import 'package:edunest_app/features/post/domain/entities/comment.dart';
import 'package:edunest_app/features/post/domain/entities/post.dart';
import 'package:edunest_app/features/post/domain/post_share_link.dart';
import 'package:edunest_app/features/post/presentation/components/comment_bottom_sheet.dart';
import 'package:edunest_app/features/post/presentation/components/image_post_card.dart';
import 'package:edunest_app/features/post/presentation/components/likes_bottom_sheet.dart';
import 'package:edunest_app/features/post/presentation/components/options_menu.dart';
import 'package:edunest_app/features/post/presentation/components/report_dialog.dart';
import 'package:edunest_app/features/post/presentation/components/text_post_card.dart';
import 'package:edunest_app/features/post/presentation/components/video_post_card.dart';
import 'package:edunest_app/features/post/presentation/cubits/post_cubit.dart';
import 'package:edunest_app/features/post/presentation/cubits/report_cubit.dart';
import 'package:edunest_app/features/post/presentation/pages/edit_post_page.dart';
import 'package:edunest_app/features/profile/domain/entities/profile_user.dart';
import 'package:edunest_app/features/profile/presentation/cubits/profile_cubit.dart';
import 'package:edunest_app/features/profile/presentation/pages/other_view_profile.dart';
import 'package:edunest_app/features/profile/presentation/pages/view_profile.dart';
import 'package:edunest_app/helper/helper_method.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:share_plus/share_plus.dart';

class PostTile extends StatefulWidget {
  final Post post;
  final VoidCallback? onDeletePressed;
  final bool onopencomment;
  final bool onopenlikes;

  const PostTile({
    super.key,
    required this.post,
    required this.onDeletePressed,
    this.onopencomment = false,
    this.onopenlikes = false,
  });

  @override
  State<PostTile> createState() => _PostTileState();
}

class _PostTileState extends State<PostTile> {
  //cubit
  late final postCubit = context.read<PostCubit>();
  late final profileCubit = context.read<ProfileCubit>();
  bool isOwnPost = false;
  bool isSaved = false;
  int shareCount = 0;
  // ignore: unused_field
  bool _showBottomNav = true;
  //currentuser
  AppUser? currentUser;
  //post user
  ProfileUser? postuser;
  ProfileUser? currentUserProfile;
  Map<String, String> taggedUserIdsByName = {};
  final List<TapGestureRecognizer> _tagTapRecognizers = [];

  @override
  void initState() {
    super.initState();
    shareCount = widget.post.shareCount;
    getcurrentUser();
    fetchPostUser();
    fetchTaggedUsers();
    checkSavedPosts();

    if (widget.onopencomment) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          showComments();
        }
      });
    }

    if (widget.onopenlikes) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          showlikes();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant PostTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post.id != widget.post.id ||
        oldWidget.post.shareCount != widget.post.shareCount) {
      shareCount = widget.post.shareCount;
    }
  }

  Future<void> checkSavedPosts() async {
    if (currentUser == null) return;
    final saved = await postCubit.isPostSaved(widget.post.id, currentUser!.uid);
    if (!mounted) return;
    setState(() {
      isSaved = saved;
    });
  }

  //saved state
  Future<void> toggleSavePost() async {
    if (currentUser == null) return;

    final uid = currentUser!.uid;
    final oldValue = isSaved;
    final wasSaved = widget.post.savedBy.contains(uid);

    setState(() {
      isSaved = !isSaved;
      if (wasSaved) {
        widget.post.savedBy.remove(uid);
      } else {
        widget.post.savedBy.add(uid);
      }
    });

    try {
      await postCubit.toggleSavedPosts(widget.post, widget.post.id, uid);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isSaved = oldValue;
        if (wasSaved) {
          widget.post.savedBy.add(uid);
        } else {
          widget.post.savedBy.remove(uid);
        }
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Failed to save post')));
    }
  }

  void getcurrentUser() {
    final authCubit = context.read<AuthCubit>();

    currentUser = authCubit.currentUser;

    isOwnPost = widget.post.userId == currentUser?.uid;

    if (currentUser != null) {
      fetchCurrentUserProfile();
    }
  }

  Future<void> fetchCurrentUserProfile() async {
    if (currentUser == null) return;

    final profile = await profileCubit.getUserProfile(currentUser!.uid);

    if (!mounted) return;

    setState(() {
      currentUserProfile = profile;
    });
  }

  Future<void> fetchPostUser() async {
    final fetchUser = await profileCubit.getUserProfile(widget.post.userId);
    if (!mounted) return;
    if (fetchUser != null) {
      setState(() {
        postuser = fetchUser;
      });
    }
  }

  Future<void> fetchTaggedUsers() async {
    final taggedUserIds = widget.post.taggedUserIds ?? const <String>[];
    if (taggedUserIds.isEmpty) return;

    final taggedUsers = await Future.wait(
      taggedUserIds.map((userId) async {
        try {
          return await profileCubit.getUserProfile(userId);
        } catch (error) {
          debugPrint('Error loading tagged user $userId: $error');
          return null;
        }
      }),
    );

    if (!mounted) return;

    final usersByName = <String, String>{};
    for (var index = 0; index < taggedUsers.length; index++) {
      final user = taggedUsers[index];
      if (user != null && user.name.isNotEmpty) {
        usersByName.putIfAbsent(user.name, () => taggedUserIds[index]);
      }
    }

    setState(() {
      taggedUserIdsByName = usersByName;
    });
  }

  void togglelikePost() {
    if (currentUser == null) return;
    final uid = currentUser!.uid;
    final isLiked =
        currentUser != null && widget.post.likes.contains(currentUser!.uid);

    // Perform an optimistic UI update so the heart toggles color immediately
    setState(() {
      if (widget.post.likes.contains(uid)) {
        widget.post.likes.remove(uid);
      } else {
        widget.post.likes.add(uid);
      }
    });

    // Fire state update to backend/cubit
    postCubit.toggleLikePost(widget.post, uid).catchError((error) {
      setState(() {
        if (isLiked) {
          widget.post.likes.add(currentUser!.uid);
        } else {
          widget.post.likes.remove(currentUser!.uid);
        }
      });
    });
  }

  void reactLoveToPost() {
    if (currentUser == null || widget.post.likes.contains(currentUser!.uid)) {
      return;
    }
    togglelikePost();
  }

  //show options for delete
  void showDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete post?'),
        actions: [
          //cancel
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          //delete
          TextButton(
            onPressed: () {
              widget.onDeletePressed?.call();
              Navigator.of(context).pop();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  final commentTextControllet = TextEditingController();

  //open comment box -> user wants to type new comment
  void showComments() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return CommentBottomSheet(
          postId: widget.post.id,
          comments: widget.post.comments,
          userprofileimg: currentUserProfile?.profileImageUrl,
          currentUserName: currentUser?.uid,
          onSubmit: addComment,
          onCommentsChanged: (comments) {
            setState(() {
              widget.post.comments
                ..clear()
                ..addAll(comments);
            });
          },
          onCommentProfileTap: onUserProfileTap,
        );
      },
    );
  }

  int _countCommentsAndReplies(List<Comment> comments) {
    return comments.fold<int>(
      0,
      (total, comment) =>
          total + 1 + _countCommentsAndReplies(comment.replies),
    );
  }

  void showlikes() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return LikesBottomSheet(userIds: widget.post.likes);
      },
    );
  }

  void onprofiletap() {
    final currentuser = context.read<AuthCubit>().currentUser;

    if (currentuser?.uid == widget.post.userId) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ViewProfile(
            uid: widget.post.userId,
            onDrawerOpened: () {
              setState(() {
                _showBottomNav = false;
              });
            },
            onDrawerClosed: () {
              setState(() {
                _showBottomNav = true;
              });
            },
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => OtherViewProfile(uid: widget.post.userId),
        ),
      );
    }
  }

  void onUserProfileTap(String userId) {
    final currentuser = context.read<AuthCubit>().currentUser;

    if (currentuser?.uid == userId) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ViewProfile(
            uid: userId,
            onDrawerOpened: () {
              setState(() {
                _showBottomNav = false;
              });
            },
            onDrawerClosed: () {
              setState(() {
                _showBottomNav = true;
              });
            },
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => OtherViewProfile(uid: userId)),
      );
    }
  }

  Widget buildTaggedPostText({
    required TextStyle style,
    required TextAlign textAlign,
  }) {
    for (final recognizer in _tagTapRecognizers) {
      recognizer.dispose();
    }
    _tagTapRecognizers.clear();

    final text = widget.post.text;
    final taggedUsers = taggedUserIdsByName.entries.toList()
      ..sort((first, second) => second.key.length.compareTo(first.key.length));
    final spans = <InlineSpan>[];
    var cursor = 0;
    var plainTextStart = 0;

    while (cursor < text.length) {
      if (text[cursor] == '@') {
        MapEntry<String, String>? match;
        for (final taggedUser in taggedUsers) {
          final mention = '@${taggedUser.key}';
          final end = cursor + mention.length;
          if (!text.startsWith(mention, cursor)) continue;
          if (end < text.length &&
              RegExp(r'[A-Za-z0-9_.]').hasMatch(text[end])) {
            continue;
          }
          match = taggedUser;
          break;
        }

        if (match != null) {
          if (plainTextStart < cursor) {
            spans.add(TextSpan(text: text.substring(plainTextStart, cursor)));
          }
          final userId = match.value;
          final recognizer = TapGestureRecognizer()
            ..onTap = () => onUserProfileTap(userId);
          _tagTapRecognizers.add(recognizer);
          spans.add(
            TextSpan(
              text: '@${match.key}',
              style: style.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
              recognizer: recognizer,
            ),
          );
          cursor += match.key.length + 1;
          plainTextStart = cursor;
          continue;
        }
      }
      cursor++;
    }

    if (plainTextStart < text.length) {
      spans.add(TextSpan(text: text.substring(plainTextStart)));
    }

    return Text.rich(
      TextSpan(children: spans),
      textAlign: textAlign,
      style: style,
    );
  }

  Future<Comment?> addComment(String text, File? image) async {
    if (currentUser == null) {
      return null;
    }

    if (text.trim().isEmpty && image == null) {
      return null;
    }

    final newComment = Comment(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      postId: widget.post.id,
      userId: currentUser!.uid,
      userName: currentUserProfile?.name ?? '',
      userimgurl: currentUserProfile?.profileImageUrl ?? '',
      imgurl: null,
      text: text.trim(),
      timestamp: DateTime.now(),
      reactions: [],
      replies: [],
    );

    try {
      final updatedComment = await postCubit.addComment(
        widget.post,
        newComment,
        image,
        currentUser!.uid,
      );

      if (updatedComment != null) {
        setState(() {
          widget.post.comments.add(updatedComment);
        });
      }

      return updatedComment;
    } catch (e) {
      debugPrint('Error adding comment: $e');
      return null;
    }
  }

  @override
  void dispose() {
    for (final recognizer in _tagTapRecognizers) {
      recognizer.dispose();
    }
    super.dispose();
  }

  void downloadImage() async {
    if (widget.post.imageUrls.isEmpty) return;

    final imageUrl = widget.post.imageUrls.first;

    try {
      await ImageDownloadService.downloadImage(imageUrl);
      if (!mounted) return;
      showImageDownloadSuccess();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to download image: $e')));
    }
  }

  void reportPost() {
    if (currentUser == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return BlocProvider.value(
          value: this.context.read<ReportCubit>(),
          child: ReportDialog(
            targetId: widget.post.id,
            targetType: 'post',
            reporterId: currentUser!.uid,
          ),
        );
      },
    );
  }

  String get _postLink => PostShareLink.forPost(widget.post.id).toString();

  void showImageDownloadSuccess() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Image downloaded successfully')),
    );
  }

  Future<void> copyPostLink() async {
    try {
      await Clipboard.setData(ClipboardData(text: _postLink));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Post link copied')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to copy post link: $error')),
      );
    }
  }

  Future<void> downloadVideo() async {
    final videoUrl = widget.post.videoUrl;
    if (videoUrl == null || videoUrl.trim().isEmpty) return;

    try {
      await ImageDownloadService.downloadVideo(videoUrl);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Video downloaded successfully')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to download video: $error')),
      );
    }
  }

  String get _postShareText {
    final author = widget.post.userName.trim();
    final parts = <String>[
      'Post by ${author.isEmpty ? 'an EduNest user' : author} on EduNest',
    ];
    final text = widget.post.text.trim();
    if (text.isNotEmpty) {
      parts.add(text);
    }
    parts.add('View this post in EduNest:\n$_postLink');
    return parts.join('\n\n');
  }

  Future<void> _sharePostToChat() async {
    final userId = currentUser?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to share posts in chat')),
      );
      return;
    }

    final chatService = ChatService();
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => ForwardContactSheet(
        currentUserId: userId,
        onSelectUser: (targetUserId, targetUserName) async {
          try {
            await chatService.sendTextMessage(
              senderId: userId,
              receiverId: targetUserId,
              text: _postShareText,
            );
            Object? shareCountError;
            try {
              await _recordPostShare();
            } catch (error) {
              shareCountError = error;
            }
            if (!mounted || !sheetContext.mounted) return;

            Navigator.of(sheetContext).pop();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  shareCountError == null
                      ? 'Post shared with $targetUserName'
                      : 'Post sent, but the share count could not be saved: $shareCountError',
                ),
              ),
            );
          } catch (error) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Failed to share post: $error')),
            );
          }
        },
      ),
    );
  }

  Future<void> _recordPostShare() async {
    await postCubit.incrementPostShareCount(widget.post.id);
    if (!mounted) return;
    setState(() {
      shareCount++;
    });
  }

  Future<void> _sharePostExternally() async {
    try {
      final renderObject = context.findRenderObject();
      final sharePositionOrigin =
          renderObject is RenderBox && renderObject.hasSize
          ? renderObject.localToGlobal(Offset.zero) & renderObject.size
          : null;
      final result = await SharePlus.instance.share(
        ShareParams(
          text: _postShareText,
          sharePositionOrigin: sharePositionOrigin,
        ),
      );
      if (result.status == ShareResultStatus.success) {
        try {
          await _recordPostShare();
        } catch (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Shared, but the share count could not be saved: $error',
              ),
            ),
          );
        }
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to share post: $error')));
    }
  }

  Future<void> showShareOptions() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Share Post',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: const Icon(Iconsax.message),
                  title: const Text('Share via Message'),
                  onTap: () => Navigator.pop(sheetContext, 'chat'),
                ),
                ListTile(
                  leading: const Icon(Iconsax.share),
                  title: const Text('Share via Social Media'),
                  onTap: () => Navigator.pop(sheetContext, 'external'),
                ),
                ListTile(
                  leading: const Icon(Iconsax.link),
                  title: const Text('Copy Link'),
                  onTap: () => Navigator.pop(sheetContext, 'copy'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return;
    if (choice == 'chat') {
      await _sharePostToChat();
    } else if (choice == 'external') {
      await _sharePostExternally();
    } else if (choice == 'copy') {
      await copyPostLink();
    }
  }

  List<OptionItem> get menuOptions {
    if (isOwnPost) {
      return [
        OptionItem(
          title: 'Edit Post',
          value: () {
            // Navigate to the edit post screen
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EditPostPage(post: widget.post),
              ),
            );
          },
          icon: Iconsax.edit,
        ),
        OptionItem(
          title: 'Delete',
          value: showDeleteDialog,
          icon: Iconsax.trash,
        ),
        if (widget.post.imageUrls.isNotEmpty)
          OptionItem(
            title: 'Download image',
            value: downloadImage,
            icon: Iconsax.document_upload,
          ),
        if (widget.post.hasVideo)
          OptionItem(
            title: 'Download video',
            value: downloadVideo,
            icon: Iconsax.document_upload,
          ),
        OptionItem(
          title: 'Copy Link',
          value: copyPostLink,
          icon: Iconsax.link,
        ),
      ];
    } else {
      return [
        if (widget.post.imageUrls.isNotEmpty)
          OptionItem(
            title: 'Download image',
            value: downloadImage,
            icon: Iconsax.document_upload,
          ),
        if (widget.post.hasVideo)
          OptionItem(
            title: 'Download video',
            value: downloadVideo,
            icon: Iconsax.document_upload,
          ),
        OptionItem(
          title: 'Copy Link',
          value: copyPostLink,
          icon: Iconsax.link,
        ),
        OptionItem(title: 'Report', value: reportPost, icon: Iconsax.flag),
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasVideo = widget.post.hasVideo;
    final hasImage = widget.post.imageUrls.isNotEmpty;
    final isLiked =
        currentUser != null && widget.post.likes.contains(currentUser!.uid);

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: hasVideo
          ? VideoPostCard(
              postId: widget.post.id,
              username: widget.post.userName,
              profileImageUrl: postuser?.profileImageUrl ?? '',
              videoUrl: widget.post.videoUrl!,
              thumbnailUrl: widget.post.videoThumbnailUrl,
              text: widget.post.text,
              textContent: buildTaggedPostText(
                style: const TextStyle(fontSize: 15),
                textAlign: TextAlign.start,
              ),
              isLiked: isLiked,
              likecount: widget.post.likes.length.toString(),
              timestamp: formatDate(widget.post.timestamp),
              trailing: MyOptionmenu(options: menuOptions),
              onlike: togglelikePost,
              onComment: showComments,
              onSave: toggleSavePost,
              savedcount: widget.post.savedBy.length.toString(),
              sharecount: shareCount.toString(),
              onShare: showShareOptions,
              isSaved: isSaved,
              commentcount: _countCommentsAndReplies(
                widget.post.comments,
              ).toString(),
              ondoubletap: reactLoveToPost,
              onprofiletap: onprofiletap,
              privacy: widget.post.privacy,
            )
          : hasImage
              ? ImagePostCard(
              username: widget.post.userName,
              profileImageUrl: postuser?.profileImageUrl ?? '',
              imageUrls: widget.post.imageUrls,
              text: widget.post.text,
              textContent: buildTaggedPostText(
                style: const TextStyle(fontSize: 15),
                textAlign: TextAlign.start,
              ),
              isLiked: isLiked,
              likecount: widget.post.likes.length.toString(),
              timestamp: formatDate(widget.post.timestamp),
              trailing: MyOptionmenu(options: menuOptions),
              onlike: togglelikePost,
              onComment: showComments,
              onSave: toggleSavePost,
              savedcount: widget.post.savedBy.length.toString(),
              isSaved: isSaved,
              sharecount: shareCount.toString(),
              onShare: showShareOptions,
              commentcount: _countCommentsAndReplies(
                widget.post.comments,
              ).toString(),
              ondoubletap: reactLoveToPost,
              onprofiletap: onprofiletap,
              privacy: widget.post.privacy,
            )
          : TextPostCard(
              username: widget.post.userName,
              text: widget.post.text,
              textContent: buildTaggedPostText(
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w400,
                ),
                textAlign: TextAlign.center,
              ),
              timestamp: formatDate(widget.post.timestamp),
              profileImageUrl: postuser?.profileImageUrl ?? '',
              trailing: MyOptionmenu(options: menuOptions),
              onlike: togglelikePost,
              isLiked: isLiked,
              likecount: widget.post.likes.length.toString(),
              onComment: showComments,
              commentcount: _countCommentsAndReplies(
                widget.post.comments,
              ).toString(),
              onSave: toggleSavePost,
              isSaved: isSaved,
              sharecount: shareCount.toString(),
              onShare: showShareOptions,
              savedcount: widget.post.savedBy.length.toString(),
              privacy: widget.post.privacy,
              onprofiletap: onprofiletap,
            ),
    );
  }
}
