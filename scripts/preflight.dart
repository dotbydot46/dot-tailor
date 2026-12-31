import 'dart:io';
import 'dart:convert';
import '../lib/local_shop.dart';
import '../lib/shop_backup.dart';

Future<void> main() async {
  final base = Platform.environment['LOCALAPPDATA']!;
  final folder = Directory('$base/Dot Academy/Dot Tailor P01');
  final file = File('${folder.path}/shop.sqlite');
  if (!file.existsSync()) return;
  final account = File('${folder.path}/pilot.account');
  if (!account.existsSync() || account.lengthSync() == 0 || file.lengthSync() == 0) {
    throw StateError('Incomplete profile');
  }
  final db = LocalShop(file.path);
  try {
    if (db.schemaVersion > 1 || db.shop == null) throw StateError('Unsupported shop');
    final backup = await ShopBackup(db).beforeUpdate();
    // Keep the original login and Windows-protected recovery key in place.
    for (final input in [account, File('${folder.path}/backup.key')]) {
      final copy = input.copySync('${backup.path}.${input.uri.pathSegments.last}');
      if (base64Encode(input.readAsBytesSync()) != base64Encode(copy.readAsBytesSync())) {
        throw StateError('Profile copy failed');
      }
    }
  } finally {
    db.close();
  }
}
