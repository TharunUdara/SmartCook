import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../models/recipe.dart';
import '../../../shared/widgets/glass/glass_icon_button.dart';

/// Extracts a step duration in minutes from step text if present (e.g. "5-6 minutes", "10 mins").
int? extractStepMinutes(String stepText) {
  final match = RegExp(
    r'(\d+)(?:\s*[-–to]+\s*\d+)?\s*(?:minutes?|mins?)\b',
    caseSensitive: false,
  ).firstMatch(stepText);
  if (match == null) return null;
  final parsed = int.tryParse(match.group(1) ?? '');
  if (parsed == null || parsed <= 0 || parsed > 180) return null;
  return parsed;
}

/// Dedicated full-screen high-contrast Cooking Mode HUD with large typography and working step timers.
class CookingModeScreen extends StatefulWidget {
  const CookingModeScreen({
    super.key,
    required this.recipe,
    this.initialStep = 0,
  });

  final Recipe recipe;
  final int initialStep;

  @override
  State<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends State<CookingModeScreen> {
  late int _currentStep;
  Timer? _timer;
  int _remainingSeconds = 0;
  bool _timerRunning = false;

  @override
  void initState() {
    super.initState();
    final total = widget.recipe.instructions.length;
    _currentStep = total == 0 ? 0 : widget.initialStep.clamp(0, total - 1);
    _resetTimerForStep();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _resetTimerForStep() {
    _timer?.cancel();
    _timerRunning = false;
    if (widget.recipe.instructions.isEmpty) {
      _remainingSeconds = 0;
      return;
    }
    final mins = extractStepMinutes(widget.recipe.instructions[_currentStep]);
    _remainingSeconds = (mins ?? 5) * 60;
  }

  void _toggleTimer() {
    if (_remainingSeconds <= 0) {
      _resetTimerForStep();
    }
    if (_timerRunning) {
      _timer?.cancel();
      setState(() => _timerRunning = false);
      return;
    }

    setState(() => _timerRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _timerRunning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Timer finished for Step ${_currentStep + 1}!'),
          ),
        );
      } else {
        setState(() => _remainingSeconds -= 1);
      }
    });
  }

  void _adjustMinutes(int deltaMinutes) {
    final next = (_remainingSeconds + deltaMinutes * 60).clamp(60, 180 * 60);
    setState(() => _remainingSeconds = next);
  }

  void _goToStep(int index) {
    final total = widget.recipe.instructions.length;
    if (index < 0 || index >= total) return;
    setState(() {
      _currentStep = index;
      _resetTimerForStep();
    });
  }

  String _formatDuration(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.recipe.instructions;
    final totalSteps = steps.length;
    final currentInstruction =
        totalSteps == 0 ? 'No cooking steps available.' : steps[_currentStep];
    final progress = totalSteps == 0 ? 0.0 : (_currentStep + 1) / totalSteps;

    return Scaffold(
      backgroundColor: AppColors.surfaceLowest,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top HUD bar
              Row(
                children: [
                  GlassIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Exit Cooking Mode',
                    enableBlur: false,
                    onPressed: () => Navigator.of(context).pop(_currentStep),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'COOKING MODE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          widget.recipe.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  if (totalSteps > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        'Step ${_currentStep + 1}/$totalSteps',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: AppColors.surfaceVariant,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 20),

              // Main step instruction card
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border, width: 1.5),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (totalSteps > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'STEP ${_currentStep + 1}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        const SizedBox(height: 18),
                        Text(
                          currentInstruction,
                          style: const TextStyle(
                            fontSize: 22,
                            height: 1.55,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Step Timer HUD
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _timerRunning ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      color: _timerRunning
                          ? AppColors.primary
                          : AppColors.secondary,
                      size: 26,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _formatDuration(_remainingSeconds),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const Spacer(),
                    IconButton.outlined(
                      tooltip: 'Subtract 1 minute',
                      onPressed: () => _adjustMinutes(-1),
                      icon: const Icon(Icons.remove_rounded, size: 18),
                    ),
                    const SizedBox(width: 6),
                    IconButton.outlined(
                      tooltip: 'Add 1 minute',
                      onPressed: () => _adjustMinutes(1),
                      icon: const Icon(Icons.add_rounded, size: 18),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: _toggleTimer,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(86, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: Text(_timerRunning ? 'Pause' : 'Start'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Large high-contrast navigation controls
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _currentStep > 0
                          ? () => _goToStep(_currentStep - 1)
                          : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text(
                        'Previous',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _currentStep < totalSteps - 1
                          ? () => _goToStep(_currentStep + 1)
                          : () => Navigator.of(context).pop(_currentStep),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 56),
                      ),
                      icon: Icon(
                        _currentStep < totalSteps - 1
                            ? Icons.arrow_forward_rounded
                            : Icons.check_circle_outline_rounded,
                      ),
                      label: Text(
                        _currentStep < totalSteps - 1 ? 'Next Step' : 'Done',
                      ),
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
