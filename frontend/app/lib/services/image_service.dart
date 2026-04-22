import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;

class ImageService {
  static final ImageService _instance = ImageService._internal();

  factory ImageService() => _instance;

  ImageService._internal();

  final ImagePicker _picker = ImagePicker();
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Pick an image from the gallery
  Future<XFile?> pickFromGallery() async {
    return await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 80,
    );
  }

  /// Take a photo with the camera
  Future<XFile?> pickFromCamera() async {
    return await _picker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 80,
    );
  }

  /// Upload an image to Firebase Storage under reports/{reportId}/
  /// Returns a map with 'url' (download URL) and 'path' (storage path)
  Future<Map<String, String>> uploadImage(String reportId, XFile imageFile) async {
    // Generate a unique filename with .jpg extension for consistency
    final fileName = '${DateTime.now().millisecondsSinceEpoch}_${imageFile.name.split('.').first}.jpg';
    final storagePath = 'reports/$reportId/$fileName';
    final ref = _storage.ref().child(storagePath);

    // Read bytes
    final rawBytes = await imageFile.readAsBytes();
    
    // Convert to JPEG for universal browser compatibility (HEIC to JPG)
    final decodedImage = img.decodeImage(rawBytes);
    if (decodedImage == null) throw Exception("Failed to decode image");
    
    // Encode as JPG with good quality
    final jpgBytes = img.encodeJpg(decodedImage, quality: 80);
    
    await ref.putData(jpgBytes);
    
    final downloadUrl = await ref.getDownloadURL();

    return {'url': downloadUrl, 'path': storagePath};
  }

  /// Delete a single image from Firebase Storage
  Future<void> deleteImage(String storagePath) async {
    try {
      await _storage.ref().child(storagePath).delete();
    } catch (e) {
      print('Error deleting image from storage: $e');
    }
  }

  /// Delete all images for a report from Firebase Storage
  Future<void> deleteAllImages(String reportId) async {
    try {
      final listResult = await _storage.ref().child('reports/$reportId').listAll();
      for (final item in listResult.items) {
        await item.delete();
      }
    } catch (e) {
      print('Error deleting all images for report $reportId: $e');
    }
  }
}
