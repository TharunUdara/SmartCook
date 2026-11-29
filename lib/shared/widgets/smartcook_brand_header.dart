import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../features/authentication/providers/auth_provider.dart';
import 'profile_avatar.dart';
import 'smartcook_brand_mark.dart';

/// Shared top brand header used across Home, Generate, and Saved screens
/// to guarantee identical height, padding, logo/wordmark rendering, and
/// far-right profile button alignment.
class SmartCookBrandHeader extends ConsumerWidget {
  const SmartCookBrandHeader({
    super.key,
    this.middleWidget,
  });

  final Widget? middleWidget;

  static const double headerHeight = 40;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(authStateProvider).value;

    return SizedBox(
      height: headerHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SmartCookLogoMark(size: 36, badgeRadius: 11),
          const SizedBox(width: 10),
          const SmartCookWordmark(fontSize: 20),
          Expanded(
            child: middleWidget == null
                ? const SizedBox.shrink()
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: middleWidget!,
                      ),
                    ),
                  ),
          ),
          SizedBox(
            width: 36,
            height: 36,
            child: IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 36, height: 36),
              onPressed: () => context.push('/auth'),
              tooltip: currentUser == null ? 'Sign in' : 'Account settings',
              icon: currentUser == null
                  ? const CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.surfaceElevated,
                      child: Icon(
                        Icons.person_outline_rounded,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                    )
                  : ProfileAvatar(
                      avatarId: ref.watch(selectedAvatarIdProvider),
                      radius: 18,
                      showBorder: true,
                      borderColor: AppColors.primary,
                      borderWidth: 1.5,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
