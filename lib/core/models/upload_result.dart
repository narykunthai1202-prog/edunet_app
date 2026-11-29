class UploadResult {
  final bool success;
  final String? imageUrl;
  final String? videoUrl;
  final String? thumbnailUrl;
  final String? publicId;
  final String? error;

  UploadResult({
    required this.success,
    this.imageUrl,
    this.videoUrl,
    this.thumbnailUrl,
    this.publicId,
    this.error,
  });
}
