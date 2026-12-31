import 'dart:io';
import 'package:dot_tailor/main.dart';
import 'package:dot_tailor/local_shop.dart';
import 'package:dot_tailor/pilot.dart';
import 'package:dot_tailor/shop_lock.dart';
import 'package:flutter/material.dart';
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
  if (!fixedPilot) return;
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
