/// Central registry for SmartCook's bundled profile avatars.
abstract final class AvatarConstants {
  /// Default avatar ID used when a user has not selected one or an ID is invalid.
  static const String defaultAvatarId = 'avatar_01';

  /// All 12 bundled avatar IDs (`avatar_01` through `avatar_12`).
  static const List<String> avatarIds = [
    'avatar_01',
    'avatar_02',
    'avatar_03',
    'avatar_04',
    'avatar_05',
    'avatar_06',
    'avatar_07',
    'avatar_08',
    'avatar_09',
    'avatar_10',
    'avatar_11',
    'avatar_12',
  ];

  /// Returns true if [avatarId] is one of the 12 predefined avatar IDs.
  static bool isValidAvatarId(String? avatarId) {
    return avatarId != null && avatarIds.contains(avatarId);
  }

  /// Returns [avatarId] if valid, otherwise [defaultAvatarId].
  static String resolveAvatarId(String? avatarId) {
    return isValidAvatarId(avatarId) ? avatarId! : defaultAvatarId;
  }

  /// Resolves the bundled asset path for [avatarId], falling back safely to
  /// [defaultAvatarId] if [avatarId] is null or unrecognized.
  static String assetPathForId(String? avatarId) {
    final resolved = resolveAvatarId(avatarId);
    return 'assets/images/avatars/$resolved.png';
  }
}
