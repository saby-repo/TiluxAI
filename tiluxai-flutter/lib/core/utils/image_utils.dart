import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

abstract final class ImageUtils {
  static Future<Uint8List?> compressImage(XFile file) async {
    final bytes = await file.readAsBytes();
    return bytes;
  }

  static bool isValidImageType(String mimeType) {
    return ['image/jpeg', 'image/jpg', 'image/png'].contains(mimeType.toLowerCase());
  }

  static bool isValidFileSize(int sizeBytes) {
    return sizeBytes <= 10 * 1024 * 1024;
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }
}
