import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';

// ============================================================
// STORAGE SERVICE
// ============================================================

/// Singleton service for uploading and managing report attachments in Firebase Storage.
class StorageService {
  StorageService._();

  /// Single shared instance of [StorageService].
  static final StorageService instance = StorageService._();

  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Uploads a report photo to Firebase Storage under the path:
  /// `reports/{userId}/{reportId}/photo.jpg`
  ///
  /// Supports both file path (mobile/desktop) and raw bytes (web/in-memory).
  /// Returns the public download URL of the uploaded image.
  Future<String> uploadReportPhoto({
    required String userId,
    required String reportId,
    String? filePath,
    Uint8List? fileBytes,
  }) async {
    final ref = _storage
        .ref()
        .child('reports')
        .child(userId)
        .child(reportId)
        .child('photo.jpg');

    final metadata = SettableMetadata(contentType: 'image/jpeg');

    UploadTask uploadTask;
    if (fileBytes != null) {
      uploadTask = ref.putData(fileBytes, metadata);
    } else if (filePath != null && filePath.isNotEmpty) {
      uploadTask = ref.putFile(File(filePath), metadata);
    } else {
      throw Exception('No valid file path or bytes available for photo upload.');
    }

    final snapshot = await uploadTask;
    final downloadUrl = await snapshot.ref.getDownloadURL();
    return downloadUrl;
  }
}
