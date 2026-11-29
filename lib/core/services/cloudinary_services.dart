import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../constants/cloudinary_constants.dart';
import '../models/upload_result.dart';

class _ProgressMultipartRequest extends http.MultipartRequest {
  final void Function(double progress)? onProgress;

  _ProgressMultipartRequest(
    super.method,
    super.url, {
    this.onProgress,
  });

  @override
  http.ByteStream finalize() {
    final byteStream = super.finalize();
    if (onProgress == null) return byteStream;

    final total = contentLength;
    int bytesSent = 0;

    final stream = byteStream.transform(
      StreamTransformer.fromHandlers(
        handleData: (List<int> data, EventSink<List<int>> sink) {
          bytesSent += data.length;
          if (total > 0) {
            final progress = (bytesSent / total).clamp(0.0, 1.0);
            onProgress!(progress);
          }
          sink.add(data);
        },
      ),
    );

    return http.ByteStream(stream);
  }
}

class CloudinaryService {
  CloudinaryService._();

  static final CloudinaryService instance = CloudinaryService._();

  Future<UploadResult> uploadImage(
    File imageFile, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      final request = _ProgressMultipartRequest(
        "POST",
        Uri.parse(CloudinaryConstants.uploadUrl),
        onProgress: onProgress,
      );

      request.fields["upload_preset"] = CloudinaryConstants.uploadPreset;

      request.files.add(
        await http.MultipartFile.fromPath("file", imageFile.path),
      );

      final response = await request.send();

      if (response.statusCode == 200) {
        final json = jsonDecode(await response.stream.bytesToString());

        return UploadResult(
          success: true,
          imageUrl: json["secure_url"],
          publicId: json["public_id"],
        );
      }

      final errorBody = await response.stream.bytesToString();
      return UploadResult(
        success: false,
        error: "Upload failed (${response.statusCode}): $errorBody",
      );
    } catch (e) {
      return UploadResult(success: false, error: e.toString());
    }
  }

  Future<List<String>> uploadImages(List<File> images) async {
    List<String> urls = [];

    for (final image in images) {
      final result = await uploadImage(image);

      if (result.success) {
        urls.add(result.imageUrl!);
      }
    }

    return urls;
  }

  /// Uploads a video file to Cloudinary with progress tracking.
  /// First attempts with preset [CloudinaryConstants.videoUploadPreset] ("edunest_videos").
  /// If the preset is not found or fails, falls back to [CloudinaryConstants.uploadPreset] ("edunest").
  Future<UploadResult> uploadVideo(
    File videoFile, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      // 1. Try with dedicated video preset first
      var result = await _performVideoUpload(
        videoFile: videoFile,
        preset: CloudinaryConstants.videoUploadPreset,
        onProgress: onProgress,
      );

      if (result.success) {
        return result;
      }

      // 2. If it failed due to preset configuration, fallback to general preset
      final shouldFallback = result.error != null &&
          (result.error!.contains("preset") ||
              result.error!.contains("not found") ||
              result.error!.contains("400") ||
              result.error!.contains("Upload preset"));

      if (shouldFallback) {
        result = await _performVideoUpload(
          videoFile: videoFile,
          preset: CloudinaryConstants.uploadPreset,
          onProgress: onProgress,
        );
      }

      return result;
    } catch (e) {
      return UploadResult(success: false, error: e.toString());
    }
  }

  Future<UploadResult> _performVideoUpload({
    required File videoFile,
    required String preset,
    void Function(double progress)? onProgress,
  }) async {
    try {
      final request = _ProgressMultipartRequest(
        "POST",
        Uri.parse(CloudinaryConstants.videoUploadUrl),
        onProgress: onProgress,
      );

      request.fields["upload_preset"] = preset;
      request.fields["resource_type"] = "video";

      request.files.add(
        await http.MultipartFile.fromPath("file", videoFile.path),
      );

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200) {
        final json = jsonDecode(responseBody);
        final videoUrl = json["secure_url"] as String?;
        final publicId = json["public_id"] as String?;

        // Generate thumbnail URL using Cloudinary convention
        String? thumbnailUrl;
        if (videoUrl != null && videoUrl.isNotEmpty) {
          thumbnailUrl = CloudinaryConstants.getVideoThumbnailUrl(videoUrl);
        }

        return UploadResult(
          success: true,
          videoUrl: videoUrl,
          thumbnailUrl: thumbnailUrl,
          imageUrl: thumbnailUrl,
          publicId: publicId,
        );
      }

      return UploadResult(
        success: false,
        error: "Video upload failed (${response.statusCode}): $responseBody",
      );
    } catch (e) {
      return UploadResult(success: false, error: e.toString());
    }
  }
}

