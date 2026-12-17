import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:regl_takip/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/access.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/tracker_scaffold.dart';
import '../../models/enums.dart';
import '../../models/period_record.dart';
import '../../providers/providers.dart';
import '../../core/utils/motion.dart';

class SexualActivityScreen extends ConsumerStatefulWidget {
  const SexualActivityScreen({super.key});

  @override
  ConsumerState<SexualActivityScreen> createState() =>
      _SexualActivityScreenState();
}

class _SexualActivityScreenState extends ConsumerState<SexualActivityScreen> {
  ProtectionMethod _protection = ProtectionMethod.none;
  bool _orgasm = false;
  final _noteController = TextEditingController();
  bool _hasExistingEntry = false;
  bool _saving = false;

  // Dirty-guard için giriş anındaki durum
  ProtectionMethod _initialProtection = ProtectionMethod.none;
  bool _initialOrgasm = false;
  String _initialNote = '';
  bool _noteDirty = false;

  bool get _isDirty =>
      _protection != _initialProtection ||
      _orgasm != _initialOrgasm ||
      _noteController.text.trim() != _initialNote;

  Map<ProtectionMethod, String> _protectionLabels(AppLocalizations l10n) => {
    ProtectionMethod.condom: l10n.condom,
    ProtectionMethod.pill: l10n.pill,
    ProtectionMethod.iud: l10n.spiral,
    ProtectionMethod.none: l10n.none,
    ProtectionMethod.other: l10n.other,
  };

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
    if (log?.sexualActivity != null) {
      _protection = log!.sexualActivity!.protectionMethod;
      _orgasm = log.sexualActivity!.orgasm;
      _noteController.text = log.sexualActivity!.note ?? '';
      _hasExistingEntry = true;
    }
    _initialProtection = _protection;
    _initialOrgasm = _orgasm;
    _initialNote = _noteController.text.trim();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return TrackerScaffold(
      title: l10n.sexualActivity,
      isDirty: _isDirty,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.protectionMethod,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.tp(context),
              ),
            ).animateSafe(context).fadeIn(duration: 400.ms),
            const SizedBox(height: 16),
            _buildProtectionChips(l10n),
            const SizedBox(height: 28),
            _buildOrgasmToggle(
              l10n,
            ).animateSafe(context).fadeIn(delay: 200.ms, duration: 400.ms),
            const SizedBox(height: 28),
            _buildNoteField(
              l10n,
            ).animateSafe(context).fadeIn(delay: 400.ms, duration: 400.ms),
          ],
        ),
      ),
      bottomBar: _buildSaveButton(l10n),
    );
  }

  Widget _buildProtectionChips(AppLocalizations l10n) {
    final labels = _protectionLabels(l10n);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: ProtectionMethod.values.asMap().entries.map((entry) {
        final i = entry.key;
        final method = entry.value;
        final isSelected = _protection == method;
        return ChoiceChip(
          label: Text(
            labels[method]!,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.tp(context),
            ),
          ),
          selected: isSelected,
          selectedColor: AppColors.moodRomantic,
          backgroundColor: AppColors.sf(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          onSelected: (_) => setState(() => _protection = method),
        ).animateSafe(context).fadeIn(delay: (i * 60).ms, duration: 300.ms);
      }).toList(),
    );
  }

  Widget _buildOrgasmToggle(AppLocalizations l10n) {
    return GlassCard(
      borderRadius: 20,
      blur: 0,
      opacity: 0.15,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            l10n.orgasm,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.tp(context),
            ),
          ),
          Switch.adaptive(
            value: _orgasm,
            activeThumbColor: AppColors.moodRomantic,
            onChanged: (v) => setState(() => _orgasm = v),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteField(AppLocalizations l10n) {
    return GlassCard(
      borderRadius: 20,
      blur: 0,
      opacity: 0.15,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.noteOptional,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.tp(context),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            maxLines: 3,
            // Dirty bayrağı dönünce PopScope tazelensin (her tuşta değil)
            onChanged: (_) {
              final dirty = _isDirty;
              if (dirty != _noteDirty) setState(() => _noteDirty = dirty);
            },
            style: TextStyle(color: AppColors.tp(context)),
            decoration: InputDecoration(
              hintText: l10n.addNoteHint,
              hintStyle: TextStyle(color: AppColors.ts(context)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.dv(context)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.moodRomantic,
                  width: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton(AppLocalizations l10n) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _saving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.moodRomantic,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              l10n.save,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        // Girilen kayıt geri alınamıyordu
        if (_hasExistingEntry)
          TextButton.icon(
            onPressed: _saving ? null : _delete,
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: Text(l10n.deleteRecord),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
          ),
      ],
    );
  }

  Future<void> _delete() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _saving = true);
    try {
      await ref
          .read(dailyLogProvider.notifier)
          .updateSexualActivity(_editDate, null);
      if (!mounted) return;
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
    final entry = SexualActivityEntry(
      protectionMethod: _protection,
      orgasm: _orgasm,
      note: _noteController.text.isEmpty ? null : _noteController.text,
    );
    setState(() => _saving = true);
    try {
      await ref
          .read(dailyLogProvider.notifier)
          .updateSexualActivity(_editDate, entry);
      if (!mounted) return;
      notifyTrackingRecordSaved();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.savedGeneric),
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
