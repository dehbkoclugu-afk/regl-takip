import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:regl_takip/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/input_parsing.dart';
import '../../core/utils/access.dart';
import '../../core/utils/unit_conversion.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/tracker_scaffold.dart';
import '../../providers/providers.dart';
import '../../core/utils/motion.dart';

class WeightTrackingScreen extends ConsumerStatefulWidget {
  const WeightTrackingScreen({super.key});

  @override
  ConsumerState<WeightTrackingScreen> createState() =>
      _WeightTrackingScreenState();
}

class _WeightTrackingScreenState extends ConsumerState<WeightTrackingScreen> {
  double _weight = 60.0;
  final _controller = TextEditingController();
  bool _hasExistingWeight = false;
  double _initialWeight = 60.0;
  bool _saving = false;

  bool get _isDirty => _weight != _initialWeight;

  bool get _usePounds => ref.read(userProfileProvider)?.usePounds ?? false;
  String get _unit => _usePounds ? 'lb' : 'kg';
  double get _displayWeight =>
      _usePounds ? UnitConversion.kilogramsToPounds(_weight) : _weight;

  double? _parseWeight(String raw) {
    final parsed = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (parsed == null || parsed.isNaN) return null;
    final kilograms = _usePounds
        ? UnitConversion.poundsToKilograms(parsed)
        : parsed;
    if (kilograms < InputParsing.minWeightKg ||
        kilograms > InputParsing.maxWeightKg) {
      return null;
    }
    // 0.1 lb ≈ 0.045 kg; one decimal kg would round distinct lb inputs to
    // the same stored value and show a different number after reopening.
    return double.parse(kilograms.toStringAsFixed(_usePounds ? 2 : 1));
  }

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
    if (log?.weight != null) {
      _weight = log!.weight!;
      _hasExistingWeight = true;
    }
    _controller.text = _displayWeight.toStringAsFixed(1);
    _initialWeight = _weight;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _adjust(double delta) {
    if (_saving) return;
    setState(() {
      final display = (_displayWeight + delta).clamp(
        _usePounds
            ? UnitConversion.kilogramsToPounds(InputParsing.minWeightKg)
            : InputParsing.minWeightKg,
        _usePounds
            ? UnitConversion.kilogramsToPounds(InputParsing.maxWeightKg)
            : InputParsing.maxWeightKg,
      );
      _weight = double.parse(
        (_usePounds ? UnitConversion.poundsToKilograms(display) : display)
            .toStringAsFixed(_usePounds ? 2 : 1),
      );
      _controller.text = _displayWeight.toStringAsFixed(1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return TrackerScaffold(
      title: l10n.weight,
      isDirty: _isDirty,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 16),
            _buildWeightDisplay()
                .animateSafe(context)
                .fadeIn(duration: 500.ms)
                .scale(
                  begin: const Offset(0.9, 0.9),
                  end: const Offset(1, 1),
                  duration: 500.ms,
                ),
            const SizedBox(height: 28),
            _buildQuickAdjust(
              l10n,
            ).animateSafe(context).fadeIn(delay: 200.ms, duration: 400.ms),
            const SizedBox(height: 20),
            _buildManualInput(
              l10n,
            ).animateSafe(context).fadeIn(delay: 400.ms, duration: 400.ms),
          ],
        ),
      ),
      bottomBar: _buildSaveButton(l10n),
    );
  }

  Widget _buildWeightDisplay() {
    return GlassCard(
      borderRadius: 20,
      blur: 0,
      opacity: 0.15,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(
            Icons.monitor_weight_rounded,
            color: AppColors.weightColor,
            size: 48,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    _displayWeight.toStringAsFixed(1),
                    style: Theme.of(context).textTheme.displayLarge!.copyWith(
                      color: AppColors.categoryText(
                        context,
                        AppColors.weightColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _unit,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: AppColors.categoryText(
                        context,
                        AppColors.weightColor,
                      ).withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAdjust(AppLocalizations l10n) {
    return GlassCard(
      borderRadius: 20,
      blur: 0,
      opacity: 0.15,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.quickAdjust,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.tp(context),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _adjustBtn('-1.0', () => _adjust(-1.0)),
              _adjustBtn('-0.1', () => _adjust(-0.1)),
              _adjustBtn('+0.1', () => _adjust(0.1)),
              _adjustBtn('+1.0', () => _adjust(1.0)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _adjustBtn(String label, VoidCallback onTap) {
    return Semantics(
      button: true,
      label: '$label $_unit',
      child: Material(
        color: AppColors.weightColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.categoryText(context, AppColors.weightColor),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildManualInput(AppLocalizations l10n) {
    return GlassCard(
      borderRadius: 20,
      blur: 0,
      opacity: 0.15,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.manualEntry,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.tp(context),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            readOnly: _saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.categoryText(context, AppColors.weightColor),
            ),
            decoration: InputDecoration(
              suffixText: _unit,
              suffixStyle: TextStyle(
                fontSize: 16,
                color: AppColors.categoryText(context, AppColors.weightColor),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.dv(context)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.weightColor,
                  width: 2,
                ),
              ),
            ),
            onChanged: (v) {
              final parsed = _parseWeight(v);
              if (parsed != null) setState(() => _weight = parsed);
            },
          ),
          if (_hasExistingWeight) ...[
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _saving ? null : _delete,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: Text(l10n.deleteRecord),
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSaveButton(AppLocalizations l10n) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _saving ? null : _save,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.weightColor,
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

  Future<void> _delete() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(dailyLogProvider.notifier).updateWeight(_editDate, null);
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
      _showSaveError();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!ensureTrackingWriteAccess(context, ref)) return;
    final l10n = AppLocalizations.of(context)!;
    // Geçersiz giriş sessizce eski değeri kaydediyordu — kullanıcıya söyle
    final parsed = _parseWeight(_controller.text);
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.invalidWeight),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(dailyLogProvider.notifier).updateWeight(_editDate, parsed);
      if (!mounted) return;
      notifyTrackingRecordSaved();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.weightSaved),
          backgroundColor: AppColors.successBanner,
        ),
      );
      Navigator.of(context).pop();
    } catch (_) {
      _showSaveError();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showSaveError() {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.errorOccurred(l10n.retry)),
        backgroundColor: AppColors.error,
      ),
    );
  }
}
