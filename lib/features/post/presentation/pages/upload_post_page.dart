import 'dart:io';

import 'package:edunest_app/core/theme/app_colors.dart';
import 'package:edunest_app/features/auth/domain/entities/app_user.dart';
import 'package:edunest_app/features/auth/presentation/cubits/auth_cabit.dart';
import 'package:edunest_app/features/post/domain/entities/post.dart';
import 'package:edunest_app/features/post/presentation/components/mention_text_file.dart';
import 'package:edunest_app/features/post/presentation/components/my_bubble.dart';
import 'package:edunest_app/features/post/presentation/cubits/post_cubit.dart';
import 'package:edunest_app/features/post/presentation/cubits/post_states.dart';
import 'package:edunest_app/features/profile/presentation/components/cirecle_profile.dart';
import 'package:edunest_app/features/profile/presentation/cubits/profile_cubit.dart';
import 'package:edunest_app/features/security_privacy/data/firebase_security_privacy_repo.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

class UploadPostPage extends StatefulWidget {
  const UploadPostPage({super.key});

  @override
  State<UploadPostPage> createState() => _UploadPostPageState();
}

class _UploadPostPageState extends State<UploadPostPage> {
  List<File> selectedImages = [];
  File? selectedVideo;
  VideoPlayerController? _videoPlayerController;
  final textController = TextEditingController();
  List<String> taggedUserIds = [];

  // Current user
  AppUser? currentUser;
  late final ProfileCubit profileCubit;
  String selectedPrivacy = 'Public';
  bool isLoadingPrivacy = true;
  final FirebaseSecurityPrivacyRepo _privacyRepo = FirebaseSecurityPrivacyRepo();

  @override
  void initState() {
    super.initState();
    getCurrentUser();
    profileCubit = context.read<ProfileCubit>();
    _loadDefaultPostPrivacy();
  }
  Future<void> _loadDefaultPostPrivacy() async {
  final uid = currentUser?.uid;

  if (uid == null || uid.isEmpty) {
    if (mounted) {
      setState(() => isLoadingPrivacy = false);
    }
    return;
  }

  try {
    final settings = await _privacyRepo.fetchPrivacySettings(uid);

    if (!mounted) return;

    setState(() {
      selectedPrivacy =
          settings['defaultPostPrivacy'] ?? 'Public';

      isLoadingPrivacy = false;
    });
  } catch (e) {
    if (!mounted) return;

    setState(() {
      selectedPrivacy = 'Public';
      isLoadingPrivacy = false;
    });

    debugPrint('Failed to load default post audience: $e');
  }
}


  void getCurrentUser() {
    final authCubit = context.read<AuthCubit>();
    currentUser = authCubit.currentUser;
  }


  Future<void> pickImage() async {
    final picker = ImagePicker();

    final pickedImages = await picker.pickMultiImage(imageQuality: 80);

    if (pickedImages.isEmpty) return;

    // If a video was selected, remove it when picking images
    if (selectedVideo != null) {
      _videoPlayerController?.dispose();
      _videoPlayerController = null;
      selectedVideo = null;
    }

    // How many more pictures can be selected
    final remainingSlots = 50 - selectedImages.length;

    if (remainingSlots <= 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You can upload a maximum of 50 pictures.'),
          ),
        );
      }
      return;
    }

    // Only take the number that fits within the 50 limit
    final imagesToAdd = pickedImages
        .take(remainingSlots)
        .map((image) => File(image.path))
        .toList();

    setState(() {
      selectedImages.addAll(imagesToAdd);
    });

    if (pickedImages.length > remainingSlots) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Only 50 pictures are allowed per post.')),
        );
      }
    }
  }

  Future<void> pickVideo() async {
    final picker = ImagePicker();

    final pickedVideo = await picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 5),
    );

    if (pickedVideo == null) return;

    final videoFile = File(pickedVideo.path);

    // 1. Validate File Size (max 100MB)
    final fileSizeBytes = await videoFile.length();
    const maxSizeBytes = 100 * 1024 * 1024; // 100 MB
    if (fileSizeBytes > maxSizeBytes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Video file size exceeds the 100MB limit. Please choose a smaller video.'),
          ),
        );
      }
      return;
    }

    // 2. Validate Extension
    final ext = videoFile.path.split('.').last.toLowerCase();
    const allowedExtensions = ['mp4', 'mov', 'm4v', 'avi', 'mkv', 'webm', '3gp'];
    if (!allowedExtensions.contains(ext)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unsupported video format (.$ext). Please upload an MP4 or MOV video.'),
          ),
        );
      }
      return;
    }

    // 3. Validate Duration (max 5 minutes)
    final tempController = VideoPlayerController.file(videoFile);
    try {
      await tempController.initialize();
      final duration = tempController.value.duration;

      if (duration > const Duration(minutes: 5, seconds: 2)) {
        await tempController.dispose();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Video is too long. The maximum allowed duration is 5 minutes.'),
            ),
          );
        }
        return;
      }

      // Dispose previous controller if any
      await _videoPlayerController?.dispose();

      setState(() {
        // Clear selected images when choosing a video
        selectedImages.clear();
        selectedVideo = videoFile;
        _videoPlayerController = tempController;
      });
    } catch (e) {
      await tempController.dispose();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load video: $e')),
        );
      }
    }
  }

  void _removeVideo() {
    _videoPlayerController?.pause();
    _videoPlayerController?.dispose();
    setState(() {
      _videoPlayerController = null;
      selectedVideo = null;
    });
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
Widget _privacyOption({
  required BuildContext sheetContext,
  required String value,
  required String title,
  required String subtitle,
  required IconData icon,
}) {
  final isSelected = selectedPrivacy == value;

  return ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isSelected
            ? Theme.of(context).primaryColor.withValues(alpha: 0.1)
            : Colors.grey.shade100,
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        color: isSelected ? Theme.of(context).primaryColor : Colors.grey,
      ),
    ),
    title: Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.w600),
    ),
    subtitle: Text(subtitle),
    trailing: Radio<String>(
      value: value,
      groupValue: selectedPrivacy,
      onChanged: (newValue) {
        if (newValue == null) return;

        setState(() {
          selectedPrivacy = newValue;
        });

        Navigator.of(sheetContext).pop();
      },
    ),
    onTap: () {
      setState(() {
        selectedPrivacy = value;
      });

      Navigator.of(sheetContext).pop();
    },
  );
}
void showPrivacyOptions() {
  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(20),
      ),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Who can see your post?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),

              _privacyOption(
                sheetContext: sheetContext,
                value: 'Public',
                title: 'Public',
                subtitle: 'Everyone can see this post',
                icon: Iconsax.global,
              ),

              _privacyOption(
                sheetContext: sheetContext,
                value: 'Friend',
                title: 'Friends',
                subtitle: 'Only your friends can see this post',
                icon: Iconsax.people,
              ),

              _privacyOption(
                sheetContext: sheetContext,
                value: 'private',
                title: 'Only Me',
                subtitle: 'Only you can see this post',
                icon: Iconsax.lock,
              ),
            ],
          ),
        ),
      );
    },
  );
}

  void uploadPost() {
    final hasImages = selectedImages.isNotEmpty;
    final hasVideo = selectedVideo != null;
    final hasText = textController.text.trim().isNotEmpty;

    if (!hasImages && !hasVideo && !hasText) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please write something or attach photos/video.'),
        ),
      );
      return;
    }

    final newPost = Post(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: currentUser?.uid ?? '',
      userName: currentUser?.name ?? '',
      text: textController.text.trim(),
      imageUrls: [],
      timestamp: DateTime.now(),
      likes: [],
      comments: [],
      privacy: selectedPrivacy,
      savedBy: [],
      taggedUserIds: taggedUserIds,
    );

    final postCubit = context.read<PostCubit>();

    postCubit.createPost(
      newPost,
      image: selectedImages,
      video: selectedVideo,
    );
  }

  @override
  void dispose() {
    _videoPlayerController?.dispose();
    textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocConsumer<PostCubit, PostState>(
      builder: (context, state) {
        if (state is PostUploadingState) {
          final progressPercent = (state.progress * 100).toInt().clamp(0, 100);
          return Scaffold(
            backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
            body: Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 28),
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isDark ? AppColors.darkDivider : AppColors.divider,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(
                          Iconsax.document_upload,
                          color: AppColors.primary,
                          size: 30,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      selectedVideo != null
                          ? 'Uploading Video...'
                          : 'Publishing Post...',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$progressPercent% completed',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: state.progress > 0 ? state.progress : null,
                        minHeight: 8,
                        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightBlue,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Please keep the app open while we upload your media',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return buildUploadPostPage();
      },
      listener: (context, state) {
        if (state is PostLoadedState) {
          Navigator.pop(context);
        }
        if (state is PostErrorState) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.accent,
            ),
          );
        }
      },
    );
  }

  Widget buildUploadPostPage() {
    final user = profileCubit.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Post'),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              onPressed: uploadPost,
              icon: const Icon(Iconsax.send_1, size: 16),
              label: const Text('Post'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // User Info Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  CircleProfile(
                    imageurl: user?.profileImageUrl ?? '',
                    size: 44.0,
                  ),
                  const SizedBox(width: 14.0),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? 'User Name',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            selectedPrivacy == 'Friend'
                                ? Iconsax.people
                                : selectedPrivacy == 'private'
                                    ? Iconsax.lock
                                    : Iconsax.global,
                            size: 13,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            selectedPrivacy == 'Friend'
                                ? 'Friends'
                                : selectedPrivacy == 'private'
                                    ? 'Only Me'
                                    : 'Public',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20.0),

              // Caption Textbox
              MentionTextField(
                controller: textController,
                onTaggedUsersChanged: (userIds) {
                  taggedUserIds = userIds;
                },
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: "What's on your mind? Share with Build Bright community...",
                  hintStyle: TextStyle(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    fontSize: 15,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16.0),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.darkDivider : AppColors.divider,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16.0),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.darkDivider : AppColors.divider,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16.0),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                  filled: true,
                  fillColor: isDark ? AppColors.darkCard : AppColors.lightBlue.withValues(alpha: 0.35),
                  contentPadding: const EdgeInsets.all(16.0),
                ),
              ),
              const SizedBox(height: 16.0),

              // Action Buttons Row (Gallery, Video & Privacy)
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  MyBubble(
                    iconData: Iconsax.gallery,
                    onTap: pickImage,
                    text: 'Photos',
                  ),
                  MyBubble(
                    iconData: Iconsax.video_play,
                    onTap: pickVideo,
                    text: 'Video',
                  ),
                  MyBubble(
                    iconData: Iconsax.key,
                    onTap: isLoadingPrivacy ? null : showPrivacyOptions,
                    text: isLoadingPrivacy
                        ? 'Loading...'
                        : selectedPrivacy == 'Friend'
                            ? 'Friends'
                            : selectedPrivacy == 'private'
                                ? 'Only Me'
                                : 'Audience',
                  ),
                ],
              ),
              const SizedBox(height: 20.0),

              // VIDEO PREVIEW
              if (selectedVideo != null &&
                  _videoPlayerController != null &&
                  _videoPlayerController!.value.isInitialized)
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark ? AppColors.darkDivider : AppColors.divider,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AspectRatio(
                          aspectRatio: _videoPlayerController!.value.aspectRatio > 0
                              ? _videoPlayerController!.value.aspectRatio
                              : 16 / 9,
                          child: VideoPlayer(_videoPlayerController!),
                        ),
                        // Play / Pause overlay button
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              if (_videoPlayerController!.value.isPlaying) {
                                _videoPlayerController!.pause();
                              } else {
                                _videoPlayerController!.play();
                              }
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.85),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.3),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: Icon(
                              _videoPlayerController!.value.isPlaying
                                  ? Icons.pause
                                  : Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                        // Duration pill bottom left
                        Positioned(
                          left: 14,
                          bottom: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _formatDuration(_videoPlayerController!.value.duration),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        // Remove video button top right
                        Positioned(
                          top: 12,
                          right: 12,
                          child: GestureDetector(
                            onTap: _removeVideo,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close, color: Colors.white, size: 20),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // IMAGES PREVIEW GRID
              if (!kIsWeb && selectedImages.isNotEmpty)
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: selectedImages.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemBuilder: (context, index) {
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            selectedImages[index],
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        // Remove image button
                        Positioned(
                          top: 6,
                          right: 6,
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedImages.removeAt(index);
                              });
                            },
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              padding: const EdgeInsets.all(4),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
