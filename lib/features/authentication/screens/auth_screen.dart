import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/validators.dart';
import '../../../services/firebase_service.dart';
import '../../../shared/widgets/glass/glass_icon_button.dart';
import '../../../shared/widgets/profile_avatar.dart';
import '../../../shared/widgets/smartcook_brand_mark.dart';
import '../providers/auth_provider.dart';
import '../widgets/avatar_picker_sheet.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isRegister = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final controller = ref.read(authControllerProvider.notifier);
    final success = _isRegister
        ? await controller.registerWithEmail(
            email: _emailController.text,
            password: _passwordController.text,
            displayName: _nameController.text,
          )
        : await controller.signInWithEmail(
            email: _emailController.text,
            password: _passwordController.text,
          );

    if (!mounted) return;
    if (success) {
      context.pop();
    }
  }

  Future<void> _signInAsGuest() async {
    final success = await ref
        .read(authControllerProvider.notifier)
        .signInAnonymously();
    if (!mounted) return;
    if (success) {
      context.pop();
    }
  }

  Future<void> _openAvatarPicker(String currentAvatarId) async {
    final updated = await showAvatarPickerSheet(
      context,
      initialAvatarId: currentAvatarId,
    );
    if (!mounted || updated != true) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profile avatar updated.')));
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final authAction = ref.watch(authControllerProvider);
    final profileAsync = ref.watch(userProfileStreamProvider);
    final selectedAvatarId = ref.watch(selectedAvatarIdProvider);
    final isLoading = authAction.isLoading;

    String? errorMessage;
    if (authAction.hasError) {
      errorMessage = userFacingErrorMessage(
        authAction.error,
        fallback: 'Authentication failed. Please try again.',
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(6),
          child: GlassIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Back',
            enableBlur: false,
            onPressed: () => context.pop(),
          ),
        ),
        title: Text(
          user != null
              ? 'Chef Profile'
              : (_isRegister ? 'Create Account' : 'Sign In'),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: user != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            ProfileAvatar(
                              avatarId: selectedAvatarId,
                              radius: 38,
                              showBorder: true,
                              borderColor: AppColors.primary,
                              borderWidth: 2.5,
                              onTap: () => _openAvatarPicker(selectedAvatarId),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              user.isAnonymous
                                  ? 'Guest Chef'
                                  : (profileAsync.value?.displayName ??
                                        user.displayName ??
                                        'SmartCook Chef'),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (!user.isAnonymous && user.email != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                user.email!,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                            if (profileAsync.isLoading) ...[
                              const SizedBox(height: 10),
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ] else if (profileAsync.hasError) ...[
                              const SizedBox(height: 10),
                              const Text(
                                'Could not load saved profile avatar. Showing default.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.warning,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _openAvatarPicker(selectedAvatarId),
                              icon: const Icon(Icons.face_rounded),
                              label: const Text('Choose Avatar'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: isLoading
                          ? null
                          : () async {
                              await ref
                                  .read(authControllerProvider.notifier)
                                  .signOut();
                              if (context.mounted) context.pop();
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.surfaceElevated,
                        foregroundColor: AppColors.error,
                      ),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Sign Out'),
                    ),
                  ],
                )
              : Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!FirebaseService.isInitialized) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          margin: const EdgeInsets.only(bottom: 18),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.warning.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            FirebaseService.initializationError ??
                                'Firebase is not configured yet.',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                      Row(
                        children: [
                          const SmartCookLogoMark(size: 46, badgeRadius: 14),
                          const SizedBox(width: 12),
                          const SmartCookWordmark(fontSize: 22),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        _isRegister ? 'Join SmartCook' : 'Welcome back, Chef',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Save AI-generated recipes and sync them across devices.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 24),
                      if (_isRegister) ...[
                        TextFormField(
                          controller: _nameController,
                          validator: Validators.validateDisplayName,
                          decoration: const InputDecoration(
                            labelText: 'Display Name',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        validator: Validators.validateEmail,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        validator: Validators.validatePassword,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      if (errorMessage != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          errorMessage,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ],
                      const SizedBox(height: 22),
                      ElevatedButton(
                        onPressed: isLoading ? null : _submit,
                        child: isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppColors.background,
                                ),
                              )
                            : Text(_isRegister ? 'Create Account' : 'Sign In'),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: isLoading ? null : _signInAsGuest,
                        child: const Text('Continue as Guest'),
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () =>
                            setState(() => _isRegister = !_isRegister),
                        child: Text(
                          _isRegister
                              ? 'Already have an account? Sign In'
                              : 'Need an account? Register',
                          style: const TextStyle(color: AppColors.secondary),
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
