import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:regl_takip/core/utils/date_only.dart';
import 'package:regl_takip/core/utils/statistics_summary.dart';
import 'package:regl_takip/l10n/generated/app_localizations.dart';
import 'package:regl_takip/models/user_profile.dart';
import 'package:regl_takip/providers/providers.dart';
import 'package:regl_takip/screens/settings/settings_screen.dart';
import 'package:regl_takip/services/hive_service.dart';
import 'package:regl_takip/services/purchase_verifier.dart';
import 'package:regl_takip/services/widget_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('UserProfileNotifier serialization & Settings regressions', () {
    late Directory tempDir;
    late HiveService service;
    final key = List<int>.generate(32, (i) => i);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tempDir = await Directory.systemTemp.createTemp('audit_bugfix_');
      Hive.init(tempDir.path);
      HiveService().resetForTesting();
      service = HiveService();
      await service.init(
        encryptionKey: key,
        manageHivePath: false,
        assumeEncrypted: true,
      );
    });

    tearDown(() async {
      await Hive.close();
      await tempDir.delete(recursive: true);
    });

    test(
      'concurrent saveProfile(pinEnabled: true) and saveProfile(biometricEnabled: true) keep both enabled',
      () async {
        await service.saveUserProfile(UserProfile(onboardingCompleted: true));
        final notifier = UserProfileNotifier(service);

        await Future.wait([
          notifier.saveProfile(pinEnabled: true),
          notifier.saveProfile(biometricEnabled: true),
        ]);

        expect(notifier.state?.pinEnabled, isTrue);
        expect(notifier.state?.biometricEnabled, isTrue);
        expect(service.getUserProfile()?.pinEnabled, isTrue);
        expect(service.getUserProfile()?.biometricEnabled, isTrue);
      },
    );

    for (final leadDays in const [4, 6]) {
      testWidgets(
        'SettingsScreen renders without DropdownButton assertion when periodReminderLeadDays=$leadDays',
        (tester) async {
          await tester.runAsync(
            () => service.saveUserProfile(
              UserProfile(
                onboardingCompleted: true,
                periodReminderLeadDays: leadDays,
              ),
            ),
          );
          tester.view.physicalSize = const Size(400, 4000);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            const ProviderScope(
              child: MaterialApp(
                locale: Locale('tr'),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                home: SettingsScreen(),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 500));

          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('Statistics, Widget, and PurchaseVerifier regressions', () {
    test('ovulationMarkersForRange returns exact calendar midnight matching addDays', () {
      final start = DateTime(2026, 3, 25);
      final markers = ovulationMarkersForRange(
        periodStarts: [start],
        cycleLength: 28,
        rangeStart: DateTime(2026, 3, 1),
        rangeEnd: DateTime(2026, 5, 1),
      );
      expect(markers, hasLength(1));
      final expected = addDays(start, 14);
      expect(markers.single, expected);
      expect(markers.single.hour, 0);
      expect(markers.single.minute, 0);
    });

    test('WidgetService provides all required translation keys for every supported locale', () {
      const requiredKeys = [
        'daysLate',
        'notes',
        'day',
        'daysLeft',
        'today',
        'week',
        'pill',
        'breakWeek',
        'nextPeriod',
        'ovulation',
        'fertile',
        'periodStarted',
      ];
      const expectedLocales = {
        'tr',
        'en',
        'es',
        'de',
        'fr',
        'ru',
        'pt',
        'ar',
        'hi',
        'zh',
      };
      expect(WidgetService.supportedLocales, containsAll(expectedLocales));
      for (final locale in expectedLocales) {
        for (final key in requiredKeys) {
          expect(
            WidgetService.hasTranslation(locale, key),
            isTrue,
            reason: 'Missing $key for locale $locale',
          );
        }
      }
    });

    test('PurchaseVerifier.isValidEndpoint requires HTTPS with a non-empty host', () {
      expect(PurchaseVerifier.isValidEndpoint(''), isFalse);
      expect(PurchaseVerifier.isValidEndpoint('   '), isFalse);
      expect(PurchaseVerifier.isValidEndpoint('https://'), isFalse);
      expect(PurchaseVerifier.isValidEndpoint('http://billing.example.com/verify'), isFalse);
      expect(PurchaseVerifier.isValidEndpoint('https://billing.example.com/verify'), isTrue);
      expect(PurchaseVerifier.isValidEndpoint('  https://billing.example.com/verify  '), isTrue);
    });
  });
}
