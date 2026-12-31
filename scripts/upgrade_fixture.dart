import 'dart:convert';
import 'dart:io';
import '../lib/local_shop.dart';
import '../lib/shop_backup.dart';
import '../lib/pilot.dart';

// Run only on the disposable Windows runner, using each release's own library.
Future<void> main(List<String> args) async {
  if (Platform.environment['GITHUB_ACTIONS'] != 'true') throw StateError('CI only');
  final dir = Directory('${Platform.environment['LOCALAPPDATA']}/Dot Academy/Dot Tailor P01');
  final seed = args.single == 'seed';
  const code = 'WyJFeGFtcGxlIiwiT3duZXIiLCJleGFtcGxlIl0=.rNRklMMaZNul7Dv_dmh3jip5trSXuvAbvlsYDNtWXNI=';
  final account = Pilot.account(dir);
  final expected = File('${Platform.environment['RUNNER_TEMP']}/expected.json');
  final path = '${dir.path}/shop.sqlite';
  if (seed) {
    if (account.existsSync() || File(path).existsSync()) throw StateError('Not empty');
    dir.createSync(recursive:true);
    account.writeAsStringSync(code);
  }
  if (account.readAsStringSync() != code ||
      Pilot.authenticate(account.readAsStringSync(),'incorrect-test-pass') != null) {
    throw StateError('Login changed');
  }
  final pilot = Pilot.authenticate(account.readAsStringSync(),'example-password')!;
  final db = LocalShop(path,pilot:pilot);
  try {
    final vault = ShopBackup(db);
    if (seed) {
      db.configure(pilot.shop,pilot.operatorName,'AFN','in');
      final customer = db.save('customers',{'name':'نمونه','phone':'000000000'});
      final worker = db.save('employees',{'name':'Sample worker'});
      final fit = db.save('measurements',{'customer_id':customer['id'],'values':{'length':41.5,'chest':38}});
      db.createOrder('order-0001',customer['id'],{'m':fit['id'],'e':worker['id'],'g':'Suit','q':2,'d':'2027-01-15','p':2200,'a':500});
      db.payment('payment-02','order-0001',350,'Cash');
      await vault.save();
      expected.writeAsStringSync(jsonEncode(db.snapshot()));
    } else {
      final original = expected.readAsStringSync();
      if (jsonEncode(db.snapshot()) != original) throw StateError('Records changed');
      final files = vault.files;
      for (final kind in ['manual','upgrade']) {
        final f = files.firstWhere((f)=>f.path.endsWith('-$kind.dtbackup'));
        final verified = await vault.verify(f);
        if (jsonEncode(verified['data']) != original) throw StateError('Backup mismatch');
      }
      if (db.list('payments').length != 2 || db.shop!['operator'] != 'Owner') throw StateError('Missing data');
      print('All seven record groups, both payments, both backup types and login verified');
    }
  } finally {
    db.close();
  }
}
