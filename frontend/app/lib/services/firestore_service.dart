import 'package:cloud_firestore/cloud_firestore.dart';
import 'image_service.dart';

class FirestoreService {
  final FirebaseFirestore _db;

  FirestoreService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  Future<void> saveReport({
    required String title,
    required String description,
    required String location,
    required double? latitude,
    required double? longitude,
    required String severity,
    required String explanation,
    required String elaboratedDescription,
  }) async {
    final keywords = ['missing', 'lost'];
    final bool autoEnablePictures = severity.toLowerCase() == 'high' || 
                                    keywords.any((k) => title.toLowerCase().contains(k)) || 
                                    keywords.any((k) => description.toLowerCase().contains(k)) ||
                                    keywords.any((k) => elaboratedDescription.toLowerCase().contains(k));

    await _db.collection('reports').add({
      'title': title,
      'description': description,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'severity': severity,
      'explanation': explanation,
      'elaborated_description': elaboratedDescription,
      'timestamp': FieldValue.serverTimestamp(),
      'pictures_enabled': autoEnablePictures,
      'pictures': [],
    });
  }

  /// Delete a report and all its pictures from Storage
  Future<void> deleteReport(String documentId) async {
    await ImageService().deleteAllImages(documentId);
    await _db.collection('reports').doc(documentId).delete();
  }

  /// Get reports stream for real-time updates
  Stream<QuerySnapshot> getReportsStream() {
    return _db
        .collection('reports')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  /// Get reports from a specific time range
  Future<List<QueryDocumentSnapshot>> getRecentReports(Duration duration) async {
    final startTime = DateTime.now().subtract(duration);
    final snapshot = await _db
        .collection('reports')
        .where('timestamp', isGreaterThanOrEqualTo: startTime)
        .orderBy('timestamp', descending: true)
        .get();
    return snapshot.docs;
  }

  // --- Pictures Management ---

  /// Toggle pictures_enabled for a report.
  /// When disabling, clears the array and optionally deletes from Storage.
  Future<void> togglePicturesEnabled(String docId, bool enabled) async {
    if (!enabled) {
      // Update DB first so UI is responsive
      await _db.collection('reports').doc(docId).update({
        'pictures_enabled': false,
        'pictures': [],
      });
      // Cleanup storage in background/independent block
      try {
        await ImageService().deleteAllImages(docId);
      } catch (e) {
        print('Background storage cleanup failed: $e');
      }
    } else {
      await _db.collection('reports').doc(docId).update({
        'pictures_enabled': true,
      });
    }
  }

  /// Add a picture reference to a report's pictures array
  Future<void> addPicture(String docId, String url, String storagePath) async {
    await _db.collection('reports').doc(docId).update({
      'pictures': FieldValue.arrayUnion([
        {'url': url, 'path': storagePath},
      ]),
    });
  }

  /// Remove a single picture from a report and delete it from Storage
  Future<void> removePicture(String docId, Map<String, dynamic> pictureData) async {
    await ImageService().deleteImage(pictureData['path'] ?? '');
    await _db.collection('reports').doc(docId).update({
      'pictures': FieldValue.arrayRemove([
        {'url': pictureData['url'], 'path': pictureData['path']},
      ]),
    });
  }
}
