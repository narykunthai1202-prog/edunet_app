import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;

class ImageDownloadService {
  static Future<void> downloadImage(String imageUrl) async {
    final uri = Uri.tryParse(imageUrl);
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const FormatException('Invalid image URL');
    }

    final response = await http.get(uri).timeout(const Duration(seconds: 30));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Image download failed (HTTP ${response.statusCode})');
    }
    if (response.bodyBytes.isEmpty) {
      throw Exception('Downloaded image is empty');
    }

       try {
      await Gal.putImageBytes(
        response.bodyBytes,
        name: 'edunest_${DateTime.now().microsecondsSinceEpoch}',
      );
    } on GalException catch (e) {
      if (e.type.name.toLowerCase().contains('access')) {
        throw Exception('Gallery permission denied');
      }
      throw Exception('Failed to save image: ${e.type.name}');
    }
  }
}