import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:edunest_app/features/post/domain/entities/comment.dart';

class Post {
  final String id;
  final String userId;
  final String userName;
  final String text;
  final List<String> imageUrls;
  final String? videoUrl;
  final String? videoThumbnailUrl;
  final String? mediaType; // 'video' | 'image' | 'text'
  final DateTime timestamp;
  final List<String> likes;
  final List<Comment> comments;
  final String privacy;
  final List<String> savedBy;
  final int shareCount;
  final List<String>? taggedUserIds;
  final bool isDeleted;
  final DateTime? deletedAt;
  final String? deletedBy;

  Post({
    required this.id,
    required this.userId,
    required this.userName,
    required this.text,
    this.imageUrls = const [],
    this.videoUrl,
    this.videoThumbnailUrl,
    this.mediaType,
    required this.timestamp,
    required this.likes,
    required this.comments,
    required this.privacy,
    required this.savedBy,
    this.shareCount = 0,
    this.taggedUserIds = const [],
    this.isDeleted = false,
    this.deletedAt,
    this.deletedBy,
  });

  bool get hasVideo => videoUrl != null && videoUrl!.trim().isNotEmpty;
  bool get hasImages => imageUrls.isNotEmpty;

  Post copyWith({
    List<String>? imageUrls,
    String? videoUrl,
    String? videoThumbnailUrl,
    String? mediaType,
    String? text,
    String? privacy,
    List<String>? taggedUserIds,
    int? shareCount,
    bool? isDeleted,
    DateTime? deletedAt,
    String? deletedBy,
  }) {
    return Post(
      id: id,
      userId: userId,
      userName: userName,
      text: text ?? this.text,
      imageUrls: imageUrls ?? this.imageUrls,
      videoUrl: videoUrl ?? this.videoUrl,
      videoThumbnailUrl: videoThumbnailUrl ?? this.videoThumbnailUrl,
      mediaType: mediaType ?? this.mediaType,
      timestamp: timestamp,
      likes: likes,
      comments: comments,
      privacy: privacy ?? this.privacy,
      savedBy: savedBy,
      shareCount: shareCount ?? this.shareCount,
      taggedUserIds: taggedUserIds ?? this.taggedUserIds,
      isDeleted: isDeleted ?? this.isDeleted,
      deletedAt: deletedAt ?? this.deletedAt,
      deletedBy: deletedBy ?? this.deletedBy,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'name': userName,
      'text': text,
      'imageUrls': imageUrls,
      'videoUrl': videoUrl,
      'videoThumbnailUrl': videoThumbnailUrl,
      'mediaType': mediaType ?? (hasVideo ? 'video' : (hasImages ? 'image' : 'text')),
      'timestamp': Timestamp.fromDate(timestamp),
      'likes': likes,
      'comments': comments.map((comment) => comment.toJson()).toList(),
      'privacy': privacy,
      'savedBy': savedBy,
      'shareCount': shareCount,
      'taggedUserIds': taggedUserIds,
      'isDeleted': isDeleted,
      'deletedAt': deletedAt != null ? Timestamp.fromDate(deletedAt!) : null,
      'deletedBy': deletedBy,
    };
  }

  factory Post.fromJson(Map<String, dynamic> json) {
    final List<Comment> comments =
        (json['comments'] as List<dynamic>?)
            ?.map(
              (commentJson) =>
                  Comment.fromJson(Map<String, dynamic>.from(commentJson)),
            )
            .toList() ??
        [];

    List<String> imageUrls = [];

    if (json['imageUrls'] != null) {
      imageUrls = List<String>.from(json['imageUrls']);
    } else if (json['imageUrl'] != null &&
        json['imageUrl'].toString().isNotEmpty) {
      imageUrls = [json['imageUrl'].toString()];
    }

    DateTime timestamp;

    if (json['timestamp'] is Timestamp) {
      timestamp = (json['timestamp'] as Timestamp).toDate();
    } else {
      timestamp = DateTime.now();
    }

    final bool isDeleted =
        json['isDeleted'] is bool ? json['isDeleted'] as bool : false;
    DateTime? deletedAt;
    if (json['deletedAt'] is Timestamp) {
      deletedAt = (json['deletedAt'] as Timestamp).toDate();
    } else if (json['deletedAt'] is String) {
      deletedAt = DateTime.tryParse(json['deletedAt']);
    }
    final String? deletedBy = json['deletedBy'] as String?;

    final String? videoUrl = json['videoUrl'] as String?;
    String? videoThumbnailUrl = json['videoThumbnailUrl'] as String?;
    if ((videoThumbnailUrl == null || videoThumbnailUrl.isEmpty) &&
        videoUrl != null &&
        videoUrl.isNotEmpty) {
      videoThumbnailUrl = videoUrl.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '.jpg');
    }

    String? mediaType = json['mediaType'] as String?;
    if (mediaType == null) {
      if (videoUrl != null && videoUrl.isNotEmpty) {
        mediaType = 'video';
      } else if (imageUrls.isNotEmpty) {
        mediaType = 'image';
      } else {
        mediaType = 'text';
      }
    }

    return Post(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      userName: json['name'] ?? '',
      text: json['text'] ?? '',
      imageUrls: imageUrls,
      videoUrl: videoUrl,
      videoThumbnailUrl: videoThumbnailUrl,
      mediaType: mediaType,
      timestamp: timestamp,

      // IMPORTANT: lowercase "likes"
      likes: List<String>.from(json['likes'] ?? []),

      comments: comments,

      privacy: json['privacy'] ?? '',

      // IMPORTANT: must be a List, not ""
      savedBy: List<String>.from(json['savedBy'] ?? []),
      shareCount: json['shareCount'] is num
          ? (json['shareCount'] as num).toInt()
          : 0,
      taggedUserIds: List<String>.from(json['taggedUserIds'] ?? []),
      isDeleted: isDeleted,
      deletedAt: deletedAt,
      deletedBy: deletedBy,
    );
  }
}
