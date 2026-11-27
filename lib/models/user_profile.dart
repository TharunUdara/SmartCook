import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an authenticated user profile stored in Firestore.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    this.isAnonymous = false,
    this.createdAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final bool isAnonymous;
  final DateTime? createdAt;

  factory UserProfile.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    final rawCreatedAt = data['createdAt'];
    return UserProfile(
      uid: doc.id,
      email: (data['email'] ?? '').toString(),
      displayName: (data['displayName'] ?? 'Chef').toString(),
      isAnonymous: data['isAnonymous'] == true,
      createdAt: rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : null,
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'displayName': displayName,
      'email': email,
      'isAnonymous': isAnonymous,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}
