import 'dart:io';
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
