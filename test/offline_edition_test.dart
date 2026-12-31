import 'dart:io';
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/local_shop.dart';
import 'package:dot_tailor/localisation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  if (!offlineEdition) return;
  testWidgets('Offline entry works without Supabase in all languages',
      (t) async {
    await t.binding.setSurfaceSize(const Size(390, 600));
    addTearDown(() => t.binding.setSurfaceSize(null));
    for (final language in ['ps', 'fa', 'en']) {
      appLanguage.value = language;
      await t.pumpWidget(const DotTailor());
      await t.pumpAndSettle();
      expect(find.byType(OfflineWelcome), findsOneWidget);
      expect(find.byType(AuthGate), findsNothing);
      expect(find.text(translate(language, 'Open local shop')), findsOneWidget);
      expect(t.takeException(), isNull);
    }
  });
  testWidgets('Protected shop requires a password for both open and restore',
      (t) async {
    final dir = Directory.systemTemp.createTempSync('shop-lock-');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/shop.lock').writeAsStringSync('invalid');
    await t.pumpWidget(MaterialApp(home: OfflineWelcome(directory: dir)));
    await t.pumpAndSettle();
    expect(find.text('Password required'), findsOneWidget);
    for (final action in ['Unlock shop', 'Restore backup']) {
      await t.ensureVisible(find.text(action));
      await t.pumpAndSettle();
      await t.tap(find.text(action));
      await t.pumpAndSettle();
      expect(t.widget<TextField>(find.byType(TextField)).obscureText, isTrue);
      await t.tap(find.byTooltip('Show password'));
      await t.pumpAndSettle();
      expect(t.widget<TextField>(find.byType(TextField)).obscureText, isFalse);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(find.byType(Workspace), findsNothing);
      expect(File('${dir.path}/shop.sqlite').existsSync(), isFalse);
    }
  });
  testWidgets('Create and reopen a local shop with no login or monitor',
      (t) async {
    final dir = Directory.systemTemp.createTempSync('tailor-offline-test');
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      await t.binding.setSurfaceSize(const Size(1200, 800));
      await t.pumpWidget(MaterialApp(home: OfflineWelcome(directory: dir)));
      Future<void> tap(String title) async {
        await t.tap(find.text(title).last);
        await t.pumpAndSettle();
      }

      await tap('Open local shop');
      await t.enterText(find.byType(TextFormField).at(0), 'Sample shop');
      await t.enterText(find.byType(TextFormField).at(1), 'Operator');
      await tap('Save');
      for (var i = 0; i < 2; i++) {
        if (i == 1) await tap('Open local shop');
        expect(find.byType(Workspace), findsOneWidget);
        expect(find.text('Mobile view'), findsNothing);
        expect(find.byTooltip('This PC only'), findsOneWidget);
        await t.tap(find.byType(PopupMenuButton<String>).first);
        await t.pumpAndSettle();
        expect(find.text('Sign out'), findsNothing);
        await tap('Close shop');
        expect(find.byType(OfflineWelcome), findsOneWidget);
      }
      final saved = LocalShop('${dir.path}/shop.sqlite');
      try {
        expect(saved.shop!['name'], 'Sample shop');
        expect(saved.hybrid, isFalse);
      } finally {
        saved.close();
      }
    } finally {
      debugDefaultTargetPlatformOverride = null;
      await t.binding.setSurfaceSize(null);
      dir.deleteSync(recursive: true);
    }
  });
}
