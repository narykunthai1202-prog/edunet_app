class PostShareLink {
  const PostShareLink._();

  static const scheme = 'edunest';
  static const postHost = 'post';

  static Uri forPost(String postId) {
    if (postId.trim().isEmpty) {
      throw ArgumentError.value(postId, 'postId', 'Must not be empty');
    }

    return Uri(scheme: scheme, host: postHost, pathSegments: [postId]);
  }

  static String? postIdFromUri(Uri uri) {
    if (uri.scheme != scheme ||
        uri.host != postHost ||
        uri.pathSegments.length != 1) {
      return null;
    }

    final postId = uri.pathSegments.single;
    return postId.isEmpty ? null : postId;
  }
}
