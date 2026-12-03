class CloudinaryConstants {
  static const String cloudName = "kujj9tvr";
  static const String deleteApiBaseUrl = String.fromEnvironment(
    'CLOUDINARY_DELETE_API_BASE_URL',
  );

  // Upload Presets
  static const String uploadPreset = "edunest";
  static const String videoUploadPreset = "edunest_videos";

  // API Endpoints
  static String get uploadUrl =>
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload";

  static String get videoUploadUrl =>
      "https://api.cloudinary.com/v1_1/$cloudName/video/upload";

  /// Generates a thumbnail image URL from a Cloudinary video URL or public ID.
  static String getVideoThumbnailUrl(String videoUrl) {
    if (videoUrl.isEmpty) return "";
    // Cloudinary automatically returns a poster frame JPG when changing extension to .jpg
    return videoUrl.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '.jpg');
  }
}
