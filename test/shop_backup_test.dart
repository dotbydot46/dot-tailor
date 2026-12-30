import 'dart:typed_data';
import 'dart:io';
import 'dart:convert';
import 'package:dot_tailor/local_shop.dart';
import 'package:dot_tailor/shop_backup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dot_tailor/main.dart' show BackupPage;
import 'package:dot_tailor/localisation.dart';
import 'package:flutter/material.dart';

void main() {
  late Directory dir;
  late LocalShop db;
  late ShopBackup b;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('tailor-backup');
    db = LocalShop('${dir.path}/shop.sqlite');
    db.configure('خیاطي', 'Operator', 'AFN', 'cm');
    final c = db.save('customers',
        {'full_name': 'Test private name', 'phone': '0777777777'})['id'];
    final w = db.save('employees', {'name': 'Ali'})['id'];
    final m = db.save('measurements', {
      'customer_id': c,
      'unit': 'cm',
      'values': {'Chest': 34}
    })['id'];
    db.createOrder('first', c, {
      'g': 'Shirt',
      'p': 560,
      'q': 1,
      'a': 100,
      'e': w,
      'm': m,
      'n': 'Red',
      'd': '2027-04-02'
    });
    db.change('first', 'complete');
    b = ShopBackup.forTest(db, Uint8List(32));
  });
  tearDown(() {
    db.close();
    dir.deleteSync(recursive: true);
  });
  test(
      'encrypted restore after restart preserves order history and safety copy',
      () async {
    final before = db.snapshot();
    final file = await b.save(automatic: true);
    expect(latin1.decode(file.readAsBytesSync()),
        isNot(contains('Test private name')));
    db.change('first', 'deliver');
    final changed = db.snapshot();
    await b.restore(await b.read(file));
    expect(db.snapshot(), before);
    expect(
        (await b.read(b.files
            .singleWhere((f) => f.path.endsWith('safety.dtbackup'))))['data'],
        changed);
    db.close();
    db = LocalShop('${dir.path}/shop.sqlite');
    expect(db.snapshot(), before);
  });
  test('portable key, wrong key and damaged backup', () async {
    final f = await b.save();
    final other =
        ShopBackup.forTest(db, Uint8List.fromList(List.filled(32, 8)));
    expect((await other.read(f, b.recoveryKey))['data'], db.snapshot());
    await expectLater(other.read(f), throwsA(anything));
    final bytes = f.readAsBytesSync();
    bytes[bytes.length - 1] ^= 1;
    f.writeAsBytesSync(bytes);
    await expectLater(b.read(f), throwsA(anything));
    expect(db.list('orders').length, 1);
  });
  test('refuse malformed data and linked shops', () async {
    final before = db.snapshot();
    final snapshot = await b.read(await b.save());
    final invalid = db.snapshot()..['jobs'] = [];
    expect(() => db.replaceFromSnapshot(invalid), throwsFormatException);
    db.save('monitor', {
      'owner': 'me',
      'pending': {'private': true}
    });
    expect(db.snapshot(), before);
    await expectLater(b.restore(snapshot), throwsStateError);
    expect(db.snapshot(), before);
  });
  test('incomplete writes never replace shop', () async {
    final before = db.snapshot();
    final envelope = await b.read(await b.save());
    b.folder.renameSync('${dir.path}/moved');
    File(b.folder.path).createSync();
    await expectLater(b.restore(envelope), throwsA(anything));
    expect(db.snapshot(), before);
  });
  test('retention protects manual and safety copies', () async {
    final f = await b.save(automatic: true);
    final manual = await b.save();
    final old = DateTime.now().subtract(const Duration(days: 400));
    for (final file in [manual, f]) {
      file.setLastModifiedSync(old);
    }
    await b.save(automatic: true);
    expect(f.existsSync(), false);
    expect(manual.existsSync(), true);
  });
  test('export verifies a second copy and restores into an empty shop',
      () async {
    final usb = Directory('${dir.path}/USB')..createSync();
    final original = db.snapshot();
    expect(b.exportDue(DateTime.now()), isTrue);
    final file = await b.exportTo(usb);
    final reopened = ShopBackup(db);
    expect(reopened.exportDue(DateTime.now()), isFalse);
    expect(reopened.exportDue(b.lastExport!.add(const Duration(days: 7))), isTrue);
    expect(file.existsSync(), isTrue);
    expect(b.files, hasLength(1));
    expect(usb.listSync(recursive: true).whereType<File>(), hasLength(1));
    final second = LocalShop('${dir.path}/second.sqlite');
    try {
      final recovery =
          ShopBackup.forTest(second, Uint8List.fromList(List.filled(32, 9)));
      final read = await recovery.verify(file, b.recoveryKey);
      expect(second.shop, isNull);
      await recovery.restore(read);
      expect(second.snapshot(), original);
      expect(db.snapshot(), original);
      expect(recovery.needsBackup(DateTime.now()), isTrue);
      final raw = file.readAsBytesSync();
      file.writeAsBytesSync(raw.sublist(0, raw.length - 4));
      await expectLater(
          recovery.verify(file, b.recoveryKey), throwsA(anything));
      expect(second.snapshot(), original);
    } finally {
      second.close();
    }
  });
  test('drive failure leaves a verified local copy and permits retry',
      () async {
    final usb = Directory('${dir.path}/USB')..createSync();
    File('${usb.path}/Dot Tailor Backups').createSync();
    await expectLater(b.exportTo(usb), throwsA(anything));
    expect(b.exportDue(DateTime.now()), isTrue);
    expect(b.busy, isFalse);
    expect((await b.verify(b.files.single))['data'], db.snapshot());
    expect(b.needsBackup(b.last!), isFalse);
    final t = b.last!;
    expect(b.needsBackup(DateTime(t.year + 1, t.month, t.day)), isTrue);
    db.change('first', 'deliver');
    expect(b.needsBackup(t), isTrue);
  });
  for (final language in ['en', 'ps', 'fa']) {
    testWidgets('backup and recovery controls $language', (t) async {
      await t.binding.setSurfaceSize(const Size(430, 850));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.runAsync(() => b.save());
      await t.pumpWidget(LanguageScope(
          language: language,
          child: MaterialApp(
              home: Directionality(
                  textDirection:
                      language == 'en' ? TextDirection.ltr : TextDirection.rtl,
                  child: BackupPage(b)))));
      await t.pumpAndSettle();
      final export = find.text(translate(language, 'Save to USB or folder'));
      expect(export, findsOneWidget);
      await t.tap(export);
      await t.pumpAndSettle();
      expect(
          find.text(translate(language, 'Destination folder')), findsOneWidget);
      await t.tap(find.text(translate(language, 'Cancel')));
      await t.pumpAndSettle();
      expect(find.text(translate(language, 'Test recovery')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  test('Windows protected recovery key survives reopening', () async {
    final first = ShopBackup(db);
    final f = await first.save();
    final next = ShopBackup(db);
    expect((await next.read(f))['data'], db.snapshot());
    expect(next.recoveryKey, first.recoveryKey);
  }, skip: !Platform.isWindows);
}
