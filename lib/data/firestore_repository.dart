import 'package:cloud_firestore/cloud_firestore.dart';

/// Stores each authenticated user's private app data in their own account path.
class FirestoreRepository {
  FirestoreRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  DocumentReference<Map<String, dynamic>> _privateData(String uid) =>
      _users.doc(uid).collection('privateData').doc('state');

  Future<Map<String, dynamic>?> loadPrivateData(String uid) async {
    final snapshot = await _privateData(uid).get();
    return snapshot.data();
  }

  Future<void> savePrivateData(String uid, Map<String, dynamic> data) =>
      _privateData(uid)
          .set({...data, 'updatedAt': FieldValue.serverTimestamp()});

  Future<void> saveUserProfile({
    required String uid,
    required String displayName,
    required String email,
    required String username,
  }) {
    return _users.doc(uid).set({
      'displayName': displayName,
      'email': email,
      'username': username,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
