import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:regl_takip/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/adaptive_layout.dart';
import '../../core/utils/access.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/tracker_scaffold.dart';
import '../../providers/providers.dart';
import '../../core/utils/motion.dart';
import '../../core/utils/sleep_duration.dart';

class SleepTrackingScreen extends ConsumerStatefulWidget {
  const SleepTrackingScreen({super.key});

  @override
  ConsumerState<SleepTrackingScreen> createState() =>
      _SleepTrackingScreenState();
}

class _SleepTrackingScreenState extends ConsumerState<SleepTrackingScreen> {
  TimeOfDay _bedTime = const TimeOfDay(hour: 23, minute: 0);
  TimeOfDay _wakeTime = const TimeOfDay(hour: 7, minute: 0);
  int _quality = 3;
  bool _saving = false;
  bool _hasExistingSleep = false;

  // Dirty-guard için giriş anındaki durum
  TimeOfDay? _initialBed;
  TimeOfDay? _initialWake;
  int _initialQuality = 3;

  bool get _isDirty =>
      _bedTime != _initialBed ||
      _wakeTime != _initialWake ||
      _quality != _initialQuality;

  late DateTime _editDate;

  @override
  void initState() {
    super.initState();
    final selected = ref.read(selectedDateProvider);
    final now = DateTime.now();
    _editDate = DateTime(selected.year, selected.month, selected.day);
    if (_editDate.isAfter(now))
      _editDate = DateTime(now.year, now.month, now.day);
    final log = ref.read(dailyLogProvider.notifier).getDailyLog(_editDate);
    _hasExistingSleep = log?.sleepStart != null || log?.sleepEnd != null;
    if (log != null) {
      if (log.sleepStart != null) {
        final parts = log.sleepStart!.split(':');
        if (parts.length == 2) {
          _bedTime = TimeOfDay(
            hour: int.tryParse(parts[0]) ?? 23,
            minute: int.tryParse(parts[1]) ?? 0,
          );
        }
      }
      if (log.sleepEnd != null) {
        final parts = log.sleepEnd!.split(':');
        if (parts.length == 2) {
          _wakeTime = TimeOfDay(
            hour: int.tryParse(parts[0]) ?? 7,
            minute: int.tryParse(parts[1]) ?? 0,
          );
        }
      }
      _quality = log.sleepQuality ?? 3;
    }
    _initialBed = _bedTime;
    _initialWake = _wakeTime;
    _initialQuality = _quality;
  }

  String _calculateDuration() {
    if (_bedTime == _wakeTime) {
      return AppLocalizations.of(context)!.sleepDurationShort(0, 0);
    }
    final diff = sleepElapsed(_editDate, _bedTime, _wakeTime).inMinutes;
    return AppLocalizations.of(
      context,
    )!.sleepDurationShort(diff ~/ 60, diff % 60);
  }

  String _qualityLabelText(AppLocalizations l10n) {
    switch (_quality) {
      case 1:
        return l10n.veryBad;
      case 2:
        return l10n.bad;
      case 3:
        return l10n.moderate;
      case 4:
        return l10n.good;
      case 5:
        return l10n.great;
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return TrackerScaffold(
      title: l10n.sleepTracking,
      isDirty: _isDirty,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildDurationDisplay(
              l10n,
            ).animateSafe(context).fadeIn(duration: 500.ms),
            const SizedBox(height: 24),
            _buildTimeCards(
              l10n,
            ).animateSafe(context).fadeIn(delay: 200.ms, duration: 400.ms),
            const SizedBox(height: 24),
            _buildQualitySection(
              l10n,
            ).animateSafe(context).fadeIn(delay: 400.ms, duration: 400.ms),
          ],
        ),
      ),
      bottomBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSaveButton(l10n),
          if (_hasExistingSleep)
            TextButton.icon(
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: Text(l10n.deleteRecord),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
            ),
        ],
      ),
    );
  }

  Widget _buildDurationDisplay(AppLocalizations l10n) {
    return GlassCard(
      borderRadius: 20,
      blur: 0,
      opacity: 0.15,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(Icons.bedtime_rounded, color: AppColors.sleep, size: 48),
          const SizedBox(height: 12),
          Text(
            _calculateDuration(),
            style: TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.bold,
              color: AppColors.categoryText(context, AppColors.sleep),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.totalSleep,
            style: TextStyle(fontSize: 14, color: AppColors.ts(context)),
          ),
          const SizedBox(height: 8),
          Text(
            '${l10n.wakeTimeLabel} · ${DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(_editDate)}',
            style: TextStyle(fontSize: 12, color: AppColors.ts(context)),
          ),
          if (_bedTime == _wakeTime)
            Text(
              '${l10n.bedTimeLabel} ≠ ${l10n.wakeTimeLabel}',
              style: TextStyle(color: AppColors.error),
            ),
        ],
      ),
    );
  }

  Widget _buildTimeCards(AppLocalizations l10n) {
    final cards = [
      _buildTimeCard(
        Icons.nightlight_round,
        l10n.bedTimeLabel,
        _bedTime,
        () async {
          final p = await showTimePicker(
            context: context,
            initialTime: _bedTime,
          );
          if (p != null) setState(() => _bedTime = p);
        },
      ),
      _buildTimeCard(
        Icons.wb_sunny_rounded,
        l10n.wakeTimeLabel,
        _wakeTime,
        () async {
          final p = await showTimePicker(
            context: context,
            initialTime: _wakeTime,
          );
          if (p != null) setState(() => _wakeTime = p);
        },
      ),
    ];
    if (usesLargeText(MediaQuery.textScalerOf(context))) {
      return Column(
        children: [cards.first, const SizedBox(height: 12), cards.last],
      );
    }
    return Row(
      children: [
        Expanded(child: cards.first),
        const SizedBox(width: 12),
        Expanded(child: cards.last),
      ],
    );
  }

  Widget _buildTimeCard(
    IconData icon,
    String label,
    TimeOfDay time,
    VoidCallback onTap,
  ) {
    return Semantics(
      button: true,
      label: label,
      value: time.format(context),
      child: GlassCard(
        borderRadius: 20,
        blur: 0,
        opacity: 0.15,
        padding: EdgeInsets.zero,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: ExcludeSemantics(
                child: Column(
                  children: [
                    Icon(icon, color: AppColors.sleep, size: 28),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.ts(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      time.format(context),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.categoryText(context, AppColors.sleep),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQualitySection(AppLocalizations l10n) {
    return GlassCard(
      borderRadius: 20,
      blur: 0,
      opacity: 0.15,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.sleepQuality,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.tp(context),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final star = i + 1;
              return Semantics(
                button: true,
                selected: star <= _quality,
                label: l10n.severityLevel(star),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => _quality = star),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: AnimatedScale(
                      scale: star <= _quality ? 1.1 : 1.0,
                      duration: context.motionDuration(
                        const Duration(milliseconds: 200),
                      ),
                      child: Icon(
                        star <= _quality
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: star <= _quality
                            ? AppColors.sleep
                            : AppColors.ts(context),
                        size: 40,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              _qualityLabelText(l10n),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.categoryText(context, AppColors.sleep),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton(AppLocalizations l10n) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _saving || _bedTime == _wakeTime ? null : _save,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.sleep,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          l10n.save,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!ensureTrackingWriteAccess(context, ref)) return;
    final l10n = AppLocalizations.of(context)!;
    final bedStr =
        '${_bedTime.hour.toString().padLeft(2, '0')}:${_bedTime.minute.toString().padLeft(2, '0')}';
    final wakeStr =
        '${_wakeTime.hour.toString().padLeft(2, '0')}:${_wakeTime.minute.toString().padLeft(2, '0')}';
    setState(() => _saving = true);
    try {
      await ref.read(dailyLogProvider.notifier).updateSleep(
        _editDate,
        sleepStart: bedStr,
        sleepEnd: wakeStr,
        sleepQuality: _quality,
      );
      if (!mounted) return;
      notifyTrackingRecordSaved();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.sleepSaved),
          backgroundColor: AppColors.successBanner,
        ),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.errorOccurred(l10n.retry)),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (_saving || !_hasExistingSleep) return;
    setState(() => _saving = true);
    try {
      await ref.read(dailyLogProvider.notifier).clearSleep(_editDate);
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.recordDeleted),
          backgroundColor: AppColors.successBanner,
        ),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.errorOccurred(l10n.retry)),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
