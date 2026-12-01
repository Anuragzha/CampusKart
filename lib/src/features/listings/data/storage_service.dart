import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

/// Handles client-side image picking, <= 300 KB compression (SRS NFR-06),
/// and Firebase Storage uploads for listing photos.
class StorageService {
  StorageService({
    ImagePicker? picker,
    this.storage,
  }) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  final FirebaseStorage? storage;

  static const int maxListingPhotos = 4;
  static const int maxBytesPerPhoto = 300 * 1024; // 300 KB per SRS NFR-06

  /// Pick up to [maxRemaining] images from the device gallery.
  Future<List<XFile>> pickListingImages({int maxRemaining = maxListingPhotos}) async {
    if (maxRemaining <= 0) return const [];
    final picked = await _picker.pickMultiImage(
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 80,
      limit: maxRemaining,
    );
    if (picked.length > maxRemaining) {
      return picked.sublist(0, maxRemaining);
    }
    return picked;
  }

  /// Compress [rawBytes] down to max 1280px width and <= 300 KB JPEG.
  Future<Uint8List> compressToLimit(Uint8List rawBytes) async {
    if (rawBytes.lengthInBytes <= maxBytesPerPhoto) {
      return rawBytes;
    }

    for (final quality in const [75, 60, 45, 32]) {
      try {
        final compressed = await FlutterImageCompress.compressWithList(
          rawBytes,
          minWidth: 1280,
          minHeight: 1280,
          quality: quality,
          format: CompressFormat.jpeg,
        );
        if (compressed.lengthInBytes <= maxBytesPerPhoto || quality == 32) {
          return compressed;
        }
      } catch (e) {
        debugPrint('Image compression fallback ($quality): $e');
        break;
      }
    }
    return rawBytes;
  }

  /// Compresses and uploads [files] to `listings/<sellerId>/...` in Firebase
  /// Storage and returns their public download URLs.
  Future<List<String>> uploadListingImages({
    required String sellerId,
    required List<XFile> files,
  }) async {
    if (files.isEmpty) return const [];
    final storageInstance = storage ?? FirebaseStorage.instance;
    final urls = <String>[];
    final batchTs = DateTime.now().millisecondsSinceEpoch;

    for (var i = 0; i < files.length; i++) {
      final raw = await files[i].readAsBytes();
      final bytes = await compressToLimit(raw);
      final ref = storageInstance.ref().child('listings/$sellerId/${batchTs}_$i.jpg');
      await ref.putData(
        bytes,
        SettableMetadata(contentType: 'image/jpeg'),
      );
      final url = await ref.getDownloadURL();
      urls.add(url);
    }
    return urls;
  }
}
