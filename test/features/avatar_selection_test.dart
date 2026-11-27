import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smart_cook/core/constants/avatar_constants.dart';
import 'package:smart_cook/core/errors/app_exception.dart';
import 'package:smart_cook/core/theme/app_theme.dart';
import 'package:smart_cook/features/authentication/providers/auth_provider.dart';
import 'package:smart_cook/features/authentication/screens/auth_screen.dart';
import 'package:smart_cook/features/authentication/widgets/avatar_picker_sheet.dart';
import 'package:smart_cook/features/saved/providers/saved_recipes_provider.dart';
import 'package:smart_cook/models/user_profile.dart';
import 'package:smart_cook/services/firestore_service.dart';
import 'package:smart_cook/shared/widgets/profile_avatar.dart';

class _FakeUser extends Fake implements User {
  _FakeUser(this._uid);

  final String _uid;

  @override
  String get uid => _uid;

  @override
  bool get isAnonymous => false;

  @override
  String? get displayName => 'Chef Tharun';

  @override
  String? get email => 'chef@smartcook.dev';
}

/// In-memory fake FirestoreService that persists user avatars by userId
/// so we can test saving, reopening, restarting, and sign-out/sign-in.
class _InMemoryFirestoreService extends FirestoreService {
  final Map<String, String> storedAvatarsByUid = {};
  final _controllers = <String, StreamController<UserProfile?>>{};
  bool shouldFailNextSave = false;

  @override
  Stream<UserProfile?> watchUserProfile(String userId) {
    final controller = _controllers.putIfAbsent(
      userId,
      () => StreamController<UserProfile?>.broadcast(),
    );
    Future.microtask(() {
      if (!controller.isClosed) {
        controller.add(_buildProfile(userId));
      }
    });
    return controller.stream;
  }

  UserProfile _buildProfile(String userId) {
    return UserProfile(
      uid: userId,
      email: 'chef@smartcook.dev',
      displayName: 'Chef Tharun',
      avatarId: storedAvatarsByUid[userId],
    );
  }

  @override
  Future<void> updateUserAvatar({
    required String userId,
    required String avatarId,
  }) async {
    if (!AvatarConstants.isValidAvatarId(avatarId)) {
      throw const StorageException(
        'Invalid avatar selection.',
        code: 'invalid-avatar',
        isRetryable: false,
      );
    }
    if (shouldFailNextSave) {
      shouldFailNextSave = false;
      throw const StorageException(
        'Simulated Firestore permission denied.',
        code: 'permission-denied',
      );
    }
    storedAvatarsByUid[userId] = avatarId;
    _controllers[userId]?.add(_buildProfile(userId));
  }

  void dispose() {
    for (final controller in _controllers.values) {
      controller.close();
    }
  }
}

void main() {
  group('AvatarConstants & UserProfile', () {
    test('contains exactly 12 predefined avatar IDs and validates them', () {
      expect(AvatarConstants.avatarIds.length, 12);
      expect(AvatarConstants.avatarIds.first, 'avatar_01');
      expect(AvatarConstants.avatarIds.last, 'avatar_12');
      expect(AvatarConstants.isValidAvatarId('avatar_05'), isTrue);
      expect(AvatarConstants.isValidAvatarId('avatar_00'), isFalse);
      expect(AvatarConstants.isValidAvatarId('avatar_13'), isFalse);
      expect(AvatarConstants.isValidAvatarId(null), isFalse);
      expect(AvatarConstants.isValidAvatarId(''), isFalse);
    });

    test('invalid or missing avatar ID safely falls back to default', () {
      expect(AvatarConstants.resolveAvatarId(null), 'avatar_01');
      expect(AvatarConstants.resolveAvatarId('invalid_id'), 'avatar_01');
      expect(
        AvatarConstants.assetPathForId('invalid_id'),
        'assets/images/avatars/avatar_01.png',
      );

      final profile = UserProfile.fromMap('u1', {
        'displayName': 'Chef',
        'email': 'chef@example.com',
        'avatarId': 'avatar_999',
      });
      expect(profile.avatarId, isNull);
      expect(profile.effectiveAvatarId, 'avatar_01');
    });

    test('valid avatar ID is preserved in UserProfile.fromMap and toFirestoreMap', () {
      final profile = UserProfile.fromMap('u1', {
        'displayName': 'Chef',
        'email': 'chef@example.com',
        'avatarId': 'avatar_07',
      });
      expect(profile.avatarId, 'avatar_07');
      expect(profile.effectiveAvatarId, 'avatar_07');
      expect(profile.toFirestoreMap()['avatarId'], 'avatar_07');
    });
  });

  group('FirestoreService & AvatarSelectionController security/validation', () {
    test('FirestoreService.updateUserAvatar rejects invalid avatar IDs', () async {
      final service = FirestoreService();
      expect(
        () => service.updateUserAvatar(userId: 'u1', avatarId: 'avatar_99'),
        throwsA(isA<StorageException>()),
      );
    });

    test('AvatarSelectionController scopes updates to signed-in user only', () async {
      final fakeFirestore = _InMemoryFirestoreService();
      addTearDown(fakeFirestore.dispose);

      final container = ProviderContainer(
        overrides: [
          firestoreServiceProvider.overrideWithValue(fakeFirestore),
          authStateProvider.overrideWith((ref) => Stream.value(_FakeUser('uid-A'))),
        ],
      );
      addTearDown(container.dispose);

      container.listen(authStateProvider, (_, _) {});
      await container.read(authStateProvider.future);
      final ok = await container
          .read(avatarSelectionControllerProvider.notifier)
          .saveAvatar('avatar_04');

      expect(ok, isTrue);
      expect(fakeFirestore.storedAvatarsByUid['uid-A'], 'avatar_04');
      expect(fakeFirestore.storedAvatarsByUid['uid-B'], isNull);
    });

    test('AvatarSelectionController fails when user is signed out', () async {
      final fakeFirestore = _InMemoryFirestoreService();
      addTearDown(fakeFirestore.dispose);

      final container = ProviderContainer(
        overrides: [
          firestoreServiceProvider.overrideWithValue(fakeFirestore),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
      );
      addTearDown(container.dispose);

      container.listen(authStateProvider, (_, _) {});
      await container.read(authStateProvider.future);
      final ok = await container
          .read(avatarSelectionControllerProvider.notifier)
          .saveAvatar('avatar_04');

      expect(ok, isFalse);
      expect(fakeFirestore.storedAvatarsByUid, isEmpty);
    });
  });

  group('ProfileAvatar & AvatarPickerSheet widget tests', () {
    testWidgets('ProfileAvatar renders safely even with an invalid avatarId', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Center(
              child: ProfileAvatar(avatarId: 'not_a_real_avatar', radius: 32),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as AssetImage).assetName,
        'assets/images/avatars/avatar_01.png',
      );
    });

    testWidgets(
      'Selecting an avatar, saving, and reopening/restarting restores selection',
      (tester) async {
        final fakeFirestore = _InMemoryFirestoreService();
        addTearDown(fakeFirestore.dispose);
        final user = _FakeUser('uid-123');

        // 1. Open AuthScreen (profile), open picker, select avatar_06, and save.
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              firestoreServiceProvider.overrideWithValue(fakeFirestore),
              authStateProvider.overrideWith((ref) => Stream.value(user)),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const AuthScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Choose Avatar'), findsOneWidget);
        await tester.tap(find.text('Choose Avatar'));
        await tester.pumpAndSettle();

        expect(find.text('Choose Chef Avatar'), findsOneWidget);
        await tester.ensureVisible(find.bySemanticsLabel('Select avatar_06'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Select avatar_06'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Save'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        // Sheet closed and Firestore stored avatar_06.
        expect(find.text('Choose Chef Avatar'), findsNothing);
        expect(fakeFirestore.storedAvatarsByUid['uid-123'], 'avatar_06');

        // 2. Simulate app restart / sign-out & sign-back-in with a fresh ProviderScope.
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              firestoreServiceProvider.overrideWithValue(fakeFirestore),
              authStateProvider.overrideWith((ref) => Stream.value(user)),
            ],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const AuthScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final profileAvatarImage = tester.widget<Image>(
          find.descendant(
            of: find.byType(ProfileAvatar),
            matching: find.byType(Image),
          ),
        );
        expect(
          (profileAvatarImage.image as AssetImage).assetName,
          'assets/images/avatars/avatar_06.png',
        );
      },
    );

    testWidgets('Cancel button closes AvatarPickerSheet without saving', (
      tester,
    ) async {
      final fakeFirestore = _InMemoryFirestoreService();
      addTearDown(fakeFirestore.dispose);
      final user = _FakeUser('uid-123');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firestoreServiceProvider.overrideWithValue(fakeFirestore),
            authStateProvider.overrideWith((ref) => Stream.value(user)),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const Scaffold(
              body: AvatarPickerSheet(initialAvatarId: 'avatar_01'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.bySemanticsLabel('Select avatar_09'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Select avatar_09'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(fakeFirestore.storedAvatarsByUid['uid-123'], isNull);
    });
  });
}
