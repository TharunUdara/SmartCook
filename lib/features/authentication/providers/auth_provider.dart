import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/avatar_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../models/user_profile.dart';
import '../../../services/auth_service.dart';
import '../../saved/providers/saved_recipes_provider.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges();
});

class AuthController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(authServiceProvider)
          .signInWithEmail(email: email, password: password);
    });
    return !state.hasError;
  }

  Future<bool> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authServiceProvider).registerWithEmail(
            email: email,
            password: password,
            displayName: displayName,
          );
    });
    return !state.hasError;
  }

  Future<bool> signInAnonymously() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authServiceProvider).signInAnonymously();
    });
    return !state.hasError;
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authServiceProvider).signOut();
    });
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AsyncValue<void>>(AuthController.new);

/// Streams the signed-in user's Firestore profile document.
final userProfileStreamProvider = StreamProvider<UserProfile?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    return Stream<UserProfile?>.value(null);
  }
  return ref.watch(firestoreServiceProvider).watchUserProfile(user.uid);
});

/// Always resolves to a valid avatar ID for the current user (falling back to
/// [AvatarConstants.defaultAvatarId] when unset or invalid).
final selectedAvatarIdProvider = Provider<String>((ref) {
  final profile = ref.watch(userProfileStreamProvider).value;
  return AvatarConstants.resolveAvatarId(profile?.avatarId);
});

class AvatarSelectionController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> saveAvatar(String avatarId) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      state = AsyncError(
        const AuthFailureException('You must be signed in to update your avatar.'),
        StackTrace.current,
      );
      return false;
    }

    if (!AvatarConstants.isValidAvatarId(avatarId)) {
      state = AsyncError(
        const StorageException(
          'Invalid avatar selection.',
          code: 'invalid-avatar',
          isRetryable: false,
        ),
        StackTrace.current,
      );
      return false;
    }

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(firestoreServiceProvider)
          .updateUserAvatar(userId: user.uid, avatarId: avatarId);
    });
    return !state.hasError;
  }
}

final avatarSelectionControllerProvider =
    NotifierProvider<AvatarSelectionController, AsyncValue<void>>(
  AvatarSelectionController.new,
);
