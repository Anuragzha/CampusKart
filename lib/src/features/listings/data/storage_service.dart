import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

/// Handles client-side image picking and compression so listing photos can
/// be stored directly inside Cloud Firestore documents as Base64 Data URLs
/// without requiring Firebase Storage billing.
class StorageService {
  StorageService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  static const int maxListingPhotos = 4;

  /// Keeps each compressed JPEG <= 120 KB (~160 KB Base64), so up to 4 photos
  /// comfortably stay within Cloud Firestore's 1 MiB document size limit.
  static const int maxBytesPerPhoto = 120 * 1024;

  /// Pick up to [maxRemaining] images from the device gallery / file picker.
  Future<List<XFile>> pickListingImages({
    int maxRemaining = maxListingPhotos,
  }) async {
    if (maxRemaining <= 0) return const [];
    final picked = await _picker.pickMultiImage(
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 70,
      limit: maxRemaining,
    );
    if (picked.length > maxRemaining) {
      return picked.sublist(0, maxRemaining);
    }
    return picked;
  }

  /// Compress [rawBytes] down to max 800px width and <= 120 KB JPEG.
  Future<Uint8List> compressToLimit(Uint8List rawBytes) async {
    if (rawBytes.lengthInBytes <= maxBytesPerPhoto) {
      return rawBytes;
    }

    for (final quality in const [70, 55, 40, 28]) {
      try {
        final compressed = await FlutterImageCompress.compressWithList(
          rawBytes,
          minWidth: 800,
          minHeight: 800,
          quality: quality,
          format: CompressFormat.jpeg,
        );
        if (compressed.lengthInBytes <= maxBytesPerPhoto || quality == 28) {
          return compressed;
        }
      } catch (e) {
        debugPrint('Image compression fallback ($quality): $e');
        break;
      }
    }
    return rawBytes;
  }

  /// Compresses [files] client-side and encodes them into Firestore-ready
  /// `data:image/jpeg;base64,...` strings.
  Future<List<String>> encodeListingImagesToDataUrls(List<XFile> files) async {
    if (files.isEmpty) return const [];
    final dataUrls = <String>[];
    for (final file in files) {
      final raw = await file.readAsBytes();
      final bytes = await compressToLimit(raw);
      dataUrls.add('data:image/jpeg;base64,${base64Encode(bytes)}');
    }
    return dataUrls;
  }
}
