import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'premium_service.dart';

/// Nazik, gizliliğe saygılı uygulama içi değerlendirme istemi.
///
/// Yalnızca Android/iOS'ta, kurulumdan en az [minDaysSinceInstall] gün sonra,
/// en az [minPositiveActions] geri-alınmamış kayıttan sonra ve son istemden
/// en az [cooldownDays] gün geçmişse (toplam en fazla [maxPrompts] kez)
/// yerel mağaza değerlendirme penceresini çağırır.
class ReviewService {
  ReviewService._();

  static const String _actionsKey = 'review_positive_actions';
  static const String _lastPromptKey = 'review_last_prompt_epoch';
  static const String _promptCountKey = 'review_prompt_count';

  static const int minPositiveActions = 5;
  static const int minDaysSinceInstall = 7;
  static const int cooldownDays = 90;
  static const int maxPrompts = 3;

  @visibleForTesting
  static bool shouldPrompt({
    required int actions,
    required int? trialStartEpochMs,
    required int? lastPromptEpochMs,
    required int promptCount,
    required DateTime now,
  }) {
    if (actions < minPositiveActions) return false;
    if (promptCount >= maxPrompts) return false;
    if (trialStartEpochMs != null) {
      final installedAt = DateTime.fromMillisecondsSinceEpoch(
        trialStartEpochMs,
      );
      if (now.difference(installedAt).inDays < minDaysSinceInstall) {
        return false;
      }
    }
    if (lastPromptEpochMs != null) {
      final last = DateTime.fromMillisecondsSinceEpoch(lastPromptEpochMs);
      if (now.difference(last).inDays < cooldownDays) return false;
    }
    return true;
  }

  static Future<void> recordPositiveActionAndMaybePrompt({
    DateTime? now,
    Future<void> Function()? requestReview,
  }) async {
    if (requestReview == null &&
        (kIsWeb || !(Platform.isAndroid || Platform.isIOS))) {
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final actions = (prefs.getInt(_actionsKey) ?? 0) + 1;
      await prefs.setInt(_actionsKey, actions);
      final current = now ?? DateTime.now();
      final ok = shouldPrompt(
        actions: actions,
        trialStartEpochMs: prefs.getInt(PremiumService.trialStartKey),
        lastPromptEpochMs: prefs.getInt(_lastPromptKey),
        promptCount: prefs.getInt(_promptCountKey) ?? 0,
        now: current,
      );
      if (!ok) return;
      if (requestReview != null) {
        await requestReview();
      } else {
        final review = InAppReview.instance;
        if (!await review.isAvailable()) return;
        await review.requestReview();
      }
      await prefs.setInt(_lastPromptKey, current.millisecondsSinceEpoch);
      await prefs.setInt(
        _promptCountKey,
        (prefs.getInt(_promptCountKey) ?? 0) + 1,
      );
    } catch (e) {
      debugPrint('[REVIEW] skipped: $e');
    }
  }
}
