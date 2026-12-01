import 'package:cached_network_image/cached_network_image.dart';
import 'package:edunest_app/core/theme/app_colors.dart';
import 'package:edunest_app/core/theme/app_text_styles.dart';
import 'package:edunest_app/features/profile/presentation/components/cirecle_profile.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:video_player/video_player.dart';

/// Global manager ensuring only one feed video plays at a time.
class VideoPlaybackManager {
  static final ValueNotifier<String?> activePostId = ValueNotifier<String?>(null);

  static void play(String postId) {
    activePostId.value = postId;
  }

  static void pause(String postId) {
    if (activePostId.value == postId) {
      activePostId.value = null;
    }
  }

  static void pauseAll() {
    activePostId.value = null;
  }
}

class VideoPostCard extends StatefulWidget {
  final String postId;
  final String username;
  final String? profileImageUrl;
  final String videoUrl;
  final String? thumbnailUrl;
  final String text;
  final Widget? textContent;
  final String timestamp;
  final VoidCallback? onlike;
  final VoidCallback? onComment;
  final VoidCallback? onSave;
  final VoidCallback? onShare;
  final Widget? trailing;
  final bool isLiked;
  final String likecount;
  final String commentcount;
  final String sharecount;
  final VoidCallback? onprofiletap;
  final bool isSaved;
  final String savedcount;
  final VoidCallback? ondoubletap;
  final String privacy;

  const VideoPostCard({
    super.key,
    required this.postId,
    required this.username,
    this.profileImageUrl,
    required this.videoUrl,
    this.thumbnailUrl,
    required this.text,
    this.textContent,
    required this.timestamp,
    this.onlike,
    this.onComment,
    this.onSave,
    this.onShare,
    this.trailing,
    required this.isLiked,
    required this.likecount,
    required this.commentcount,
    this.sharecount = '0',
    this.onprofiletap,
    required this.isSaved,
    required this.savedcount,
    this.ondoubletap,
    required this.privacy,
  });

  @override
  State<VideoPostCard> createState() => _VideoPostCardState();
}

class _VideoPostCardState extends State<VideoPostCard> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    VideoPlaybackManager.activePostId.addListener(_onActiveVideoChanged);
  }

  void _onActiveVideoChanged() {
    if (!mounted) return;
    if (VideoPlaybackManager.activePostId.value != widget.postId) {
      if (_controller != null && _controller!.value.isPlaying) {
        _controller!.pause();
        if (mounted) setState(() {});
      }
    }
  }

  Future<void> _initializePlayer() async {
    if (_controller != null) return;

    try {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.videoUrl),
      );
      _controller = controller;

      await controller.initialize();
      controller.setLooping(true);
      controller.setVolume(_isMuted ? 0.0 : 1.0);

      if (mounted) {
        setState(() {
          _isInitialized = true;
          _hasError = false;
        });
      }
    } catch (e) {
      debugPrint('Error initializing video player: $e');
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }

  void _togglePlayPause() async {
    if (!_isInitialized) {
      await _initializePlayer();
    }

    if (_controller == null || !_isInitialized) return;

    setState(() {
      if (_controller!.value.isPlaying) {
        _controller!.pause();
        VideoPlaybackManager.pause(widget.postId);
      } else {
        VideoPlaybackManager.play(widget.postId);
        _controller!.play();
      }
    });
  }

  void _toggleMute() {
    if (_controller == null) return;
    setState(() {
      _isMuted = !_isMuted;
      _controller!.setVolume(_isMuted ? 0.0 : 1.0);
    });
  }

  void _openFullScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _FullScreenVideoPlayer(
          videoUrl: widget.videoUrl,
          initialPosition: _controller?.value.position ?? Duration.zero,
          isInitiallyPlaying: _controller?.value.isPlaying ?? false,
          username: widget.username,
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    VideoPlaybackManager.activePostId.removeListener(_onActiveVideoChanged);
    if (VideoPlaybackManager.activePostId.value == widget.postId) {
      VideoPlaybackManager.pause(widget.postId);
    }
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPlaying = _controller?.value.isPlaying ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // VIDEO POST CONTAINER
        Container(
          height: 410,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: Colors.black,
            border: Border.all(
              color: isDark ? AppColors.darkDivider : AppColors.divider,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // VIDEO / THUMBNAIL
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: GestureDetector(
                    onTap: _togglePlayPause,
                    onDoubleTap: widget.ondoubletap,
                    child: Stack(
                      fit: StackFit.expand,
                      alignment: Alignment.center,
                      children: [
                        // Video Player Surface
                        if (_isInitialized && _controller != null)
                          FittedBox(
                            fit: BoxFit.cover,
                            clipBehavior: Clip.hardEdge,
                            child: SizedBox(
                              width: _controller!.value.size.width,
                              height: _controller!.value.size.height,
                              child: VideoPlayer(_controller!),
                            ),
                          )
                        // Fallback Poster/Thumbnail
                        else if (widget.thumbnailUrl != null &&
                            widget.thumbnailUrl!.isNotEmpty)
                          CachedNetworkImage(
                            imageUrl: widget.thumbnailUrl!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: Colors.black12,
                              child: const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.black87,
                              child: const Center(
                                child: Icon(Icons.videocam_rounded, color: Colors.white54, size: 48),
                              ),
                            ),
                          )
                        else
                          Container(
                            color: Colors.black87,
                            child: const Center(
                              child: Icon(Icons.videocam_rounded, color: Colors.white54, size: 48),
                            ),
                          ),

                        // Error Banner
                        if (_hasError)
                          Container(
                            color: Colors.black54,
                            child: const Center(
                              child: Text(
                                'Could not load video',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          ),

                        // Big Center Play Button (visible when not playing)
                        if (!isPlaying)
                          SizedBox(
                            width: 64,
                            height: 64,
                            
                            child: const Center(
                              child: Icon(
                                Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 38,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // Top gradient overlay for author header
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 90,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.65),
                        Colors.transparent,
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ),

              // Author Header
              Positioned(
                top: 12,
                left: 14,
                right: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: widget.onprofiletap,
                      child: Row(
                        children: [
                          CircleProfile(
                            imageurl: widget.profileImageUrl ?? '',
                            size: 24,
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.username,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  shadows: [
                                    Shadow(blurRadius: 4, color: Colors.black45),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    widget.timestamp,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                      shadows: [Shadow(blurRadius: 4, color: Colors.black38)],
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Icon(
                                    widget.privacy == 'Friend'
                                        ? Iconsax.people
                                        : widget.privacy == 'private'
                                            ? Iconsax.lock
                                            : Iconsax.global,
                                    size: 11,
                                    color: Colors.white70,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (widget.trailing != null) widget.trailing!,
                  ],
                ),
              ),

              // In-Video Player Controls Overlay (Bottom bar inside container)
              if (_isInitialized && _controller != null)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 34,
                  child: Row(
                    children: [
                      // Current / Total Duration
                      ValueListenableBuilder<VideoPlayerValue>(
                        valueListenable: _controller!,
                        builder: (context, val, _) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${_formatDuration(val.position)} / ${_formatDuration(val.duration)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        },
                      ),
                      const Spacer(),
                      // Mute / Unmute
                      GestureDetector(
                        onTap: _toggleMute,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Fullscreen button
                      GestureDetector(
                        onTap: _openFullScreen,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.fullscreen_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Mini Scrubber Line
              if (_isInitialized && _controller != null)
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 24,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: VideoProgressIndicator(
                      _controller!,
                      allowScrubbing: true,
                      colors: VideoProgressColors(
                        playedColor: AppColors.primary,
                        bufferedColor: Colors.white24,
                        backgroundColor: Colors.white12,
                      ),
                    ),
                  ),
                ),

              // Floating Action Bar on the bottom of card
              Positioned(
                bottom: -20,
                left: 18,
                right: 18,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: isDark ? AppColors.darkDivider : AppColors.divider,
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Like
                      GestureDetector(
                        onTap: widget.onlike,
                        child: Row(
                          children: [
                            Icon(
                              widget.isLiked ? Iconsax.heart5 : Iconsax.heart,
                              size: 21,
                              color: widget.isLiked
                                  ? Colors.red
                                  : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              widget.likecount,
                              style: AppTextStyles.labelSmall.copyWith(
                                color: widget.isLiked
                                    ? AppColors.accent
                                    : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 18),

                      // Comment
                      GestureDetector(
                        onTap: widget.onComment,
                        child: Row(
                          children: [
                            Icon(
                              Iconsax.message,
                              size: 21,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              widget.commentcount,
                              style: AppTextStyles.labelSmall.copyWith(
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 18),

                      // Save
                      GestureDetector(
                        onTap: widget.onSave,
                        child: Row(
                          children: [
                            Icon(
                              widget.isSaved ? Iconsax.bookmark : Iconsax.bookmark,
                              size: 21,
                              color: widget.isSaved
                                  ? AppColors.primary
                                  : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              widget.savedcount,
                              style: AppTextStyles.labelSmall.copyWith(
                                color: widget.isSaved
                                    ? AppColors.primary
                                    : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 18),

                      // Share
                      GestureDetector(
                        onTap: widget.onShare,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Iconsax.send_2,
                              size: 21,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              widget.sharecount,
                              style: AppTextStyles.labelSmall.copyWith(
                                color: isDark
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Spacing below floating action bar
        const SizedBox(height: 32),

        // Caption
        if (widget.text.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.username,
                  style: AppTextStyles.titleSmall.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: widget.textContent ??
                      Text(
                        widget.text,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.textPrimary,
                        ),
                      ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Fullscreen Player with controls, landscape support, and seekbar.
class _FullScreenVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final Duration initialPosition;
  final bool isInitiallyPlaying;
  final String username;

  const _FullScreenVideoPlayer({
    required this.videoUrl,
    required this.initialPosition,
    required this.isInitiallyPlaying,
    required this.username,
  });

  @override
  State<_FullScreenVideoPlayer> createState() => _FullScreenVideoPlayerState();
}

class _FullScreenVideoPlayerState extends State<_FullScreenVideoPlayer> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
    _controller.initialize().then((_) {
      if (!mounted) return;
      _controller.seekTo(widget.initialPosition);
      if (widget.isInitiallyPlaying) {
        _controller.play();
      }
      setState(() {
        _isInitialized = true;
      });
    });
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: GestureDetector(
          onTap: () {
            setState(() {
              _showControls = !_showControls;
            });
          },
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              // Video
              if (_isInitialized)
                Center(
                  child: AspectRatio(
                    aspectRatio: _controller.value.aspectRatio,
                    child: VideoPlayer(_controller),
                  ),
                )
              else
                const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                ),

              // Controls Overlay
              if (_showControls) ...[
                // Top Bar
                Positioned(
                  top: 10,
                  left: 10,
                  right: 10,
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.username,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // Center Play/Pause button
                if (_isInitialized)
                  Center(
                    child: IconButton(
                      iconSize: 64,
                      icon: Icon(
                        _controller.value.isPlaying
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_fill_rounded,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      onPressed: () {
                        setState(() {
                          if (_controller.value.isPlaying) {
                            _controller.pause();
                          } else {
                            _controller.play();
                          }
                        });
                      },
                    ),
                  ),

                // Bottom Controls Bar
                if (_isInitialized)
                  Positioned(
                    bottom: 16,
                    left: 20,
                    right: 20,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        VideoProgressIndicator(
                          _controller,
                          allowScrubbing: true,
                          colors: VideoProgressColors(
                            playedColor: AppColors.primary,
                            bufferedColor: Colors.white30,
                            backgroundColor: Colors.white12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            ValueListenableBuilder<VideoPlayerValue>(
                              valueListenable: _controller,
                              builder: (context, val, _) {
                                return Text(
                                  '${_formatDuration(val.position)} / ${_formatDuration(val.duration)}',
                                  style: const TextStyle(color: Colors.white, fontSize: 12),
                                );
                              },
                            ),
                            IconButton(
                              icon: Icon(
                                _controller.value.volume > 0
                                    ? Icons.volume_up_rounded
                                    : Icons.volume_off_rounded,
                                color: Colors.white,
                              ),
                              onPressed: () {
                                setState(() {
                                  _controller.setVolume(
                                    _controller.value.volume > 0 ? 0.0 : 1.0,
                                  );
                                });
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
