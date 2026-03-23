import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants.dart';
import '../models/photo_model.dart';

class PhotoService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> createPhoto(PhotoModel photo) async {
    try {
      DocumentReference docRef = await _firestore
          .collection(AppConstants.photosCollection)
          .add(photo.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Error creating photo: $e');
    }
  }

  Future<PhotoModel?> getPhoto(String photoId) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection(AppConstants.photosCollection)
          .doc(photoId)
          .get();
      
      if (doc.exists) {
        return PhotoModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Error getting photo: $e');
    }
  }

  Future<List<PhotoModel>> getUserPhotos(String userId, {int limit = 20}) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(AppConstants.photosCollection)
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => PhotoModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Error getting user photos: $e');
    }
  }

  Future<List<PhotoModel>> getRecentPhotos({int limit = 20}) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(AppConstants.photosCollection)
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => PhotoModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Error getting recent photos: $e');
    }
  }

  Future<List<PhotoModel>> getChallengePhotos(String challengeId, {int limit = 20}) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection(AppConstants.photosCollection)
          .where('challengeId', isEqualTo: challengeId)
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => PhotoModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Error getting challenge photos: $e');
    }
  }

  Future<void> updatePhoto(String photoId, Map<String, dynamic> updates) async {
    try {
      await _firestore
          .collection(AppConstants.photosCollection)
          .doc(photoId)
          .update({
        ...updates,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Error updating photo: $e');
    }
  }

  Future<void> deletePhoto(String photoId) async {
    try {
      await _firestore
          .collection(AppConstants.photosCollection)
          .doc(photoId)
          .update({
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Error deleting photo: $e');
    }
  }

  Future<void> permanentlyDeletePhoto(String photoId) async {
    try {
      await _firestore
          .collection(AppConstants.photosCollection)
          .doc(photoId)
          .delete();
    } catch (e) {
      throw Exception('Error permanently deleting photo: $e');
    }
  }

  Future<void> incrementPhotoLikes(String photoId) async {
    try {
      await _firestore
          .collection(AppConstants.photosCollection)
          .doc(photoId)
          .update({
        'likeCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Error incrementing photo likes: $e');
    }
  }

  Future<void> incrementPhotoSaves(String photoId) async {
    try {
      await _firestore
          .collection(AppConstants.photosCollection)
          .doc(photoId)
          .update({
        'saveCount': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Error incrementing photo saves: $e');
    }
  }

  Stream<List<PhotoModel>> streamUserPhotos(String userId) {
    return _firestore
        .collection(AppConstants.photosCollection)
        .where('userId', isEqualTo: userId)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PhotoModel.fromFirestore(doc))
            .toList());
  }

  Stream<List<PhotoModel>> streamRecentPhotos() {
    return _firestore
        .collection(AppConstants.photosCollection)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PhotoModel.fromFirestore(doc))
            .toList());
  }
}
