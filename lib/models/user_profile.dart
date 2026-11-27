import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/avatar_constants.dart';

/// Represents an authenticated user profile stored in Firestore.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    this.avatarId,
    this.isAnonymous = false,
    this.createdAt,
  });

  final String uid;
  final String email;
  final String displayName;

  /// Predefined avatar ID (`avatar_01`..`avatar_12`), or null if unset/invalid.
  final String? avatarId;
  final bool isAnonymous;
  final DateTime? createdAt;

  /// Always returns a valid avatar ID, falling back to [AvatarConstants.defaultAvatarId].
  String get effectiveAvatarId => AvatarConstants.resolveAvatarId(avatarId);

  factory UserProfile.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserProfile.fromMap(doc.id, data);
  }

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) {
    final rawCreatedAt = data['createdAt'];
    final rawAvatarId = data['avatarId']?.toString();
    return UserProfile(
      uid: uid,
      email: (data['email'] ?? '').toString(),
      displayName: (data['displayName'] ?? 'Chef').toString(),
      avatarId:
          AvatarConstants.isValidAvatarId(rawAvatarId) ? rawAvatarId : null,
      isAnonymous: data['isAnonymous'] == true,
      createdAt: rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : null,
    );
  }

  Map<String, dynamic> toFirestoreMap() {
    return {
      'displayName': displayName,
      'email': email,
      if (AvatarConstants.isValidAvatarId(avatarId)) 'avatarId': avatarId,
      'isAnonymous': isAnonymous,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  UserProfile copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? avatarId,
    bool? isAnonymous,
    DateTime? createdAt,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      avatarId: avatarId ?? this.avatarId,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
