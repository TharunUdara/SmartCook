import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/avatar_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../shared/widgets/profile_avatar.dart';
import '../providers/auth_provider.dart';

/// Displays a modal bottom sheet allowing the signed-in user to preview and
/// select one of SmartCook's 12 bundled profile avatars.
Future<bool?> showAvatarPickerSheet(
  BuildContext context, {
  required String initialAvatarId,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => AvatarPickerSheet(initialAvatarId: initialAvatarId),
  );
}

class AvatarPickerSheet extends ConsumerStatefulWidget {
  const AvatarPickerSheet({super.key, required this.initialAvatarId});

  final String initialAvatarId;

  @override
  ConsumerState<AvatarPickerSheet> createState() => _AvatarPickerSheetState();
}

class _AvatarPickerSheetState extends ConsumerState<AvatarPickerSheet> {
  late String _selectedAvatarId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedAvatarId = AvatarConstants.resolveAvatarId(widget.initialAvatarId);
  }

  Future<void> _save() async {
    setState(() => _errorMessage = null);

    final success = await ref
        .read(avatarSelectionControllerProvider.notifier)
        .saveAvatar(_selectedAvatarId);

    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop(true);
    } else {
      final err = ref.read(avatarSelectionControllerProvider).error;
      setState(() {
        _errorMessage = err is AppException
            ? err.message
            : (err?.toString() ?? 'Could not save avatar. Please try again.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final saveState = ref.watch(avatarSelectionControllerProvider);
    final isSaving = saveState.isLoading;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.88;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxSheetHeight),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Choose Chef Avatar',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed:
                        isSaving ? null : () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Close',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ProfileAvatar(
                        avatarId: _selectedAvatarId,
                        radius: 44,
                        showBorder: true,
                        borderColor: AppColors.primary,
                        borderWidth: 3,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Selected Preview',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final crossAxisCount =
                              constraints.maxWidth >= 520 ? 4 : 3;
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: AvatarConstants.avatarIds.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 14,
                              childAspectRatio: 1,
                            ),
                            itemBuilder: (context, index) {
                              final avatarId =
                                  AvatarConstants.avatarIds[index];
                              final isSelected = avatarId == _selectedAvatarId;
                              return _AvatarGridItem(
                                avatarId: avatarId,
                                isSelected: isSelected,
                                onTap: isSaving
                                    ? null
                                    : () => setState(() {
                                          _selectedAvatarId = avatarId;
                                          _errorMessage = null;
                                        }),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isSaving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isSaving ? null : _save,
                      child: isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: AppColors.background,
                              ),
                            )
                          : const Text('Save'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarGridItem extends StatelessWidget {
  const _AvatarGridItem({
    required this.avatarId,
    required this.isSelected,
    required this.onTap,
  });

  final String avatarId;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Select $avatarId',
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.border,
                      width: isSelected ? 3 : 1.5,
                    ),
                  ),
                  child: ProfileAvatar(
                    avatarId: avatarId,
                    radius: 34,
                  ),
                ),
                if (isSelected)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.surface,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: AppColors.background,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
