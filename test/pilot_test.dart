import 'dart:io';
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/local_shop.dart';
import 'package:dot_tailor/pilot.dart';
import 'package:dot_tailor/shop_lock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter_test/flutter_test.dart';

void main() {
  const code = 'WyJFeGFtcGxlIiwiT3duZXIiLCJleGFtcGxlIl0=.rNRklMMaZNul7Dv_dmh3jip5trSXuvAbvlsYDNtWXNI=';
  test('Account and password are bound to a single profile', () {
    expect(Pilot.authenticate(code, 'wrong-password'), isNull);
    expect(Pilot.authenticate('A${code.substring(1)}', 'example-password'), isNull);
    final pilot = Pilot.authenticate(code, 'example-password')!;
    expect(pilot.operatorName, 'Owner');
    expect(pilot.shop, 'Example');
    final dir = Directory.systemTemp.createTempSync('p01-');
    final db = LocalShop('${dir.path}/shop.sqlite', pilot: pilot);
    try {
      db.configure('Example', 'Owner', 'AFN', 'in');
      for (final key in ['name', 'operator']) {
        expect(() => db.save('shop', {key:'Changed'}, 'local'), throwsFormatException);
        final data = db.snapshot();
        data['shop'].single[key] = 'Changed';
        expect(() => db.replaceFromSnapshot(data), throwsFormatException);
      }
      expect(db.shop!['name'], 'Example');
      expect(db.shop!['operator'], 'Owner');
    } finally {
      db.close();
      dir.deleteSync(recursive: true);
    }
  });
  test('First activation persists only after successful login', () async {
    final dir = Directory.systemTemp.createTempSync('p01-credentials-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final lock = ShopLock(dir);
    expect(await lock.unlockPilot(code, 'wrong-password'), isFalse);
    expect(Pilot.account(dir).existsSync(), isFalse);
    expect(await lock.unlockPilot(code, 'example-password'), isTrue);
    final reopened = ShopLock(dir);
    expect(await reopened.unlockPilot('', 'wrong-password'), isFalse);
    expect(await reopened.unlockPilot('', 'example-password'), isTrue);
    expect(reopened.identity!.shop, 'Example');
    expect(Pilot.account(dir).readAsStringSync(), code);
    Pilot.account(dir).deleteSync();
    File('${dir.path}/shop.sqlite').createSync();
    expect(await reopened.unlockPilot(code, 'example-password'), isFalse);
  });
  if (!fixedPilot) return;
  testWidgets('Open, lock, and reopen the same shop without setup', (t) async {
    final dir = Directory.systemTemp.createTempSync('p01-open-');
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await t.binding.setSurfaceSize(const Size(1200, 800));
    try {
      await t.pumpWidget(MaterialApp(home: OfflineWelcome(directory: dir)));
      await t.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await t.tap(find.text('Unlock shop'));
        await t.pumpAndSettle();
        expect(find.byType(TextField), findsNWidgets(i == 0 ? 2 : 1));
        if (i == 0) await t.enterText(find.byType(TextField).first, code);
        await t.enterText(find.byType(TextField).last, 'example-password');
        await t.tap(find.widgetWithText(FilledButton, 'Unlock shop').last);
        await t.pumpAndSettle();
        expect(find.byType(Workspace), findsOneWidget);
        expect(find.text('Create local shop'), findsNothing);
        if (Platform.isWindows) {
          await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 2)));
          await t.pumpAndSettle();
        }
        await t.tap(find.byTooltip('Lock shop'));
        await t.pumpAndSettle();
        expect(find.byType(Workspace), findsNothing);
      }
      final saved = LocalShop('${dir.path}/shop.sqlite');
      try {
        expect(saved.shop!['name'], 'Example');
        expect(saved.shop!['operator'], 'Owner');
      } finally {
        saved.close();
      }
    } finally {
      debugDefaultTargetPlatformOverride = null;
      await t.binding.setSurfaceSize(null);
      dir.deleteSync(recursive: true);
    }
  });
  testWidgets('Fresh and restored shops require activation even without lock file', (t) async {
    final dir = Directory.systemTemp.createTempSync('activation-');
    addTearDown(() => dir.deleteSync(recursive: true));
    expect(ShopLock(dir).enabled, isTrue);
    await t.pumpWidget(MaterialApp(home: OfflineWelcome(directory: dir)));
    await t.pumpAndSettle();
    expect(find.text('Set shop password'), findsNothing);
    for (final action in ['Unlock shop', 'Restore backup']) {
      await t.ensureVisible(find.text(action));
      await t.pumpAndSettle();
      await t.tap(find.text(action));
      await t.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.text('Activation code'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(find.byType(Workspace), findsNothing);
      expect(File('${dir.path}/shop.sqlite').existsSync(), isFalse);
    }
  });
}
