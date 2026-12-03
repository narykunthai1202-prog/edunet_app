import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../constants/cloudinary_constants.dart';

class CloudinaryDeletionService {
  CloudinaryDeletionService._();

  static final CloudinaryDeletionService instance =
      CloudinaryDeletionService._();

  Future<void> deletePostMedia({
    required String postId,
    required String url,
  }) async {
    await _post('delete-media', {'postId': postId, 'url': url});
  }

  Future<void> deleteAccount() async {
    await _post('delete-account', const {});
  }

  Future<void> _post(String endpoint, Map<String, String> body) async {
    final baseUrl = CloudinaryConstants.deleteApiBaseUrl.trim();
    if (baseUrl.isEmpty) {
      throw Exception(
        'Cloudinary deletion API is not configured. Set '
        'CLOUDINARY_DELETE_API_BASE_URL when building the app.',
      );
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception('No authenticated user found.');
    }
    final idToken = await user.getIdToken(true);
    if (idToken == null || idToken.isEmpty) {
      throw Exception('Could not authenticate the deletion request.');
    }

    final normalizedBaseUrl = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final response = await http.post(
      Uri.parse('$normalizedBaseUrl/api/$endpoint'),
      headers: {
        'Authorization': 'Bearer $idToken',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    Map<String, dynamic>? responseBody;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) responseBody = decoded;
    } on FormatException {
      responseBody = null;
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        responseBody?['success'] != true) {
      final message = responseBody?['error'];
      throw Exception(
        message is String && message.isNotEmpty
            ? message
            : 'Deletion request failed (${response.statusCode}).',
      );
    }
  }
}
