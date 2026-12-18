import 'package:flutter_test/flutter_test.dart';
import 'package:regl_takip/services/premium_service.dart';
import 'package:regl_takip/services/review_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final baseNow = DateTime(2026, 12, 18);
  final tenDaysAgo = baseNow
      .subtract(const Duration(days: 10))
      .millisecondsSinceEpoch;

  test('prompts only after min actions, install age, and cooldown', () {
    expect(
      ReviewService.shouldPrompt(
        actions: 4,
        trialStartEpochMs: tenDaysAgo,
        lastPromptEpochMs: null,
        promptCount: 0,
        now: baseNow,
      ),
      isFalse,
    );
    expect(
      ReviewService.shouldPrompt(
        actions: 5,
        trialStartEpochMs: baseNow
            .subtract(const Duration(days: 3))
            .millisecondsSinceEpoch,
        lastPromptEpochMs: null,
        promptCount: 0,
        now: baseNow,
      ),
      isFalse,
    );
    expect(
      ReviewService.shouldPrompt(
        actions: 5,
        trialStartEpochMs: tenDaysAgo,
        lastPromptEpochMs: null,
        promptCount: 0,
        now: baseNow,
      ),
      isTrue,
    );
    expect(
      ReviewService.shouldPrompt(
        actions: 10,
        trialStartEpochMs: tenDaysAgo,
        lastPromptEpochMs: baseNow
            .subtract(const Duration(days: 30))
            .millisecondsSinceEpoch,
        promptCount: 1,
        now: baseNow,
      ),
      isFalse,
    );
    expect(
      ReviewService.shouldPrompt(
        actions: 10,
        trialStartEpochMs: tenDaysAgo,
        lastPromptEpochMs: baseNow
            .subtract(const Duration(days: 100))
            .millisecondsSinceEpoch,
        promptCount: 3,
        now: baseNow,
      ),
      isFalse,
    );
  });

  test('recordPositiveActionAndMaybePrompt fires on 5th action once', () async {
    SharedPreferences.setMockInitialValues({
      PremiumService.trialStartKey: tenDaysAgo,
    });
    var calls = 0;
    for (var i = 0; i < 6; i++) {
      await ReviewService.recordPositiveActionAndMaybePrompt(
        now: baseNow,
        requestReview: () async => calls++,
      );
    }
    expect(calls, 1);
  });
}
