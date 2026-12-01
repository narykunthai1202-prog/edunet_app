import 'dart:io';

import 'package:dio/dio.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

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
      if (e.type == GalExceptionType.permissionDenied) {
        throw Exception('Gallery permission denied');
      }
      throw Exception('Failed to save image: ${e.type.name}');
    }
  }

  static Future<void> downloadVideo(String videoUrl) async {
    final uri = Uri.tryParse(videoUrl);
    if (uri == null ||
        !uri.hasAuthority ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const FormatException('Invalid video URL');
    }

    final directory = await getTemporaryDirectory();
    const supportedExtensions = {
      '.3gp',
      '.avi',
      '.m4v',
      '.mkv',
      '.mov',
      '.mp4',
      '.webm',
    };
    final urlExtension = path.extension(uri.path).toLowerCase();
    final extension = supportedExtensions.contains(urlExtension)
        ? urlExtension
        : '.mp4';
    final file = File(
      path.join(
        directory.path,
        'edunest_${DateTime.now().microsecondsSinceEpoch}$extension',
      ),
    );

    try {
      await Dio().download(
        uri.toString(),
        file.path,
        deleteOnError: true,
        options: Options(receiveTimeout: const Duration(minutes: 2)),
      );
      if (!await file.exists() || await file.length() == 0) {
        throw Exception('Downloaded video is empty');
      }

      try {
        await Gal.putVideo(file.path);
      } on GalException catch (error) {
        if (error.type == GalExceptionType.permissionDenied) {
          throw Exception('Gallery permission denied');
        }
        throw Exception('Failed to save video: ${error.type.name}');
      }
    } finally {
      if (await file.exists()) {
        await file.delete();
      }
    }
  }
}
