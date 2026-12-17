import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:regl_takip/core/theme/app_colors.dart';
import 'package:regl_takip/core/theme/app_theme.dart';
import 'package:regl_takip/l10n/generated/app_localizations.dart';
import 'package:regl_takip/screens/decoy/decoy_notes_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

Widget _wrapDecoy({required Locale locale, required Brightness brightness}) {
  return MaterialApp(
    locale: locale,
    theme: brightness == Brightness.dark
        ? AppTheme.darkTheme
        : AppTheme.lightTheme,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: DecoyNotesScreen(onExitRequested: () {}),
  );
}

void main() {
  test('SnackBar banners and OutlinedButton clear WCAG AA contrast', () {
    expect(
      _contrastRatio(AppColors.successBanner, Colors.white),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(AppColors.warningBanner, Colors.white),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      _contrastRatio(AppColors.error, Colors.white),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      AppTheme.lightTheme.snackBarTheme.contentTextStyle?.color,
      Colors.white,
    );
    expect(
      AppTheme.darkTheme.snackBarTheme.contentTextStyle?.color,
      Colors.white,
    );

    final outlinedFg = AppTheme.lightTheme.outlinedButtonTheme.style
        ?.foregroundColor
        ?.resolve(<WidgetState>{});
    expect(outlinedFg, isNotNull);
    expect(
      _contrastRatio(outlinedFg!, AppColors.surface),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets('DecoyNotesScreen follows dark brightness', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      _wrapDecoy(locale: const Locale('tr'), brightness: Brightness.dark),
    );
    await tester.pumpAndSettle();

    final scaffoldContext = tester.element(find.byType(Scaffold));
    expect(Theme.of(scaffoldContext).brightness, Brightness.dark);
  });

  for (final entry in <String, String>{
    'pt': 'Lista de compras',
    'ar': 'قائمة التسوق',
    'hi': 'खरीदारी की सूची',
    'zh': '购物清单',
  }.entries) {
    testWidgets('DecoyNotesScreen seeds localized starter note for ${entry.key}', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        _wrapDecoy(locale: Locale(entry.key), brightness: Brightness.light),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining(entry.value), findsOneWidget);
      expect(find.textContaining('Shopping list'), findsNothing);
    });
  }
}
