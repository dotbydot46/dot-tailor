import 'dart:io';
import 'dart:convert';
import 'package:dot_tailor/shop_lock.dart';
import 'package:dot_tailor/shop_backup.dart';
import 'package:dot_tailor/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dot_tailor/pilot_updates.dart';
import 'package:dot_tailor/local_shop.dart';
import 'package:dot_tailor/pilot.dart';

void main() {
  test('Only newer unexpired P01 builds on GitHub', () {
    final files = [for (final v in ['0.8.12','0.8.13','0.8.14','0.10.0'])
      {'name':'Dot-Tailor-P01-Windows-$v','expired':v=='0.8.14','id':42}];
    expect(selectPilot(files.take(3).toList(), 1), isNull);
    expect(selectPilot(files, 1)!.url.host, 'github.com');
    expect(selectPilot(files, 1)!.version, '0.10.0');
  });
  if (fixedPilot) {
    testWidgets('Update and password controls appear after activation', (t) async {
      final dir = Directory.systemTemp.createTempSync('pilot-controls-');
      final db = LocalShop('${dir.path}/shop.sqlite');
      try {
        db.configure('Example','Owner','AFN','in');
        Pilot.account(dir).writeAsStringSync('fixture');
        await t.pumpWidget(MaterialApp(home: OfflineWelcome(directory:dir)));
        await t.pumpAndSettle();
        expect(find.text('Change shop password'), findsOneWidget);
        await t.pumpWidget(MaterialApp(home: BackupPage(ShopBackup(db))));
        await t.pumpAndSettle();
        expect(find.text('Updates & Backup'),findsOneWidget);
        expect(find.text('Check for updates'),findsOneWidget);
      } finally {
        db.close();
        dir.deleteSync(recursive:true);
      }
    });
  }
  // The Windows upgrade job runs twice over the same disposable shop.
  final stage = Platform.environment['P01_CHECK'];
  if (stage != null && Platform.environment['GITHUB_ACTIONS'] == 'true') {
    test('Installed profile password and migration', () async {
      final dir = Directory('${Platform.environment['LOCALAPPDATA']}/Dot Academy/Dot Tailor P01');
      final account = Pilot.account(dir);
      final original = account.readAsStringSync();
      final lock = ShopLock(dir);
      const initial = 'example-password';
      const changed = 'fictional-pass-2027';
      if (stage == 'change') {
        expect(await lock.unlockPilot('', initial),isTrue);
        await expectLater(lock.changePilotPassword('incorrect-password',changed),throwsFormatException);
        expect(account.readAsStringSync(),original);
        await lock.changePilotPassword(initial,changed);
      }
      expect(await lock.unlockPilot('',initial),isFalse);
      expect(await lock.unlockPilot('',changed),isTrue);
      final db = LocalShop('${dir.path}/shop.sqlite',pilot:lock.identity!);
      try {
        db.migratePilot();
        expect(db.schemaVersion,1);
        expect(db.shop!['operator'],'Owner');
        expect(jsonEncode(db.snapshot()), File('${Platform.environment['RUNNER_TEMP']}/expected.json').readAsStringSync());
        expect(account.readAsStringSync().contains(changed),isFalse);
      } finally {
        db.close();
      }
    },timeout:const Timeout(Duration(minutes: 5)));
  }
  test('Migration keeps records and can be repeated', () {
    final dir = Directory.systemTemp.createTempSync('migration-');
    final path = '${dir.path}/shop.sqlite';
    final pilot = Pilot.authenticate('WyJFeGFtcGxlIiwiT3duZXIiLCJleGFtcGxlIl0=.rNRklMMaZNul7Dv_dmh3jip5trSXuvAbvlsYDNtWXNI=', 'example-password')!;
    final old = LocalShop(path,pilot:pilot);
    old.configure('Example','Owner','AFN','in');
    old.save('customers',{'name':'sample'});
    final before = old.snapshot();
    expect(old.schemaVersion,0);
    old.close();
    for (var i = 0; i < 2; i++) {
      final db = LocalShop(path,pilot:pilot);
      db.migratePilot();
      expect(db.schemaVersion,1);
      expect(db.snapshot(),before);
      db.close();
    }
    dir.deleteSync(recursive:true);
  });
}
