import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'package:ffi/ffi.dart';
import 'package:pointycastle/export.dart';
import 'local_shop.dart';
import 'package:uuid/uuid.dart';

final class _Blob extends Struct {
  @Uint32()
  external int length;
  external Pointer<Uint8> bytes;
}

typedef _Native = Int32 Function(Pointer<_Blob>, Pointer<Void>, Pointer<Void>,
    Pointer<Void>, Pointer<Void>, Uint32, Pointer<_Blob>);
typedef _Protect = int Function(Pointer<_Blob>, Pointer<Void>, Pointer<Void>,
    Pointer<Void>, Pointer<Void>, int, Pointer<_Blob>);

// DPAPI is scoped to the signed-in Windows user. Never save the raw key.
Uint8List _protect(Uint8List bytes, bool wrap) => using((a) {
      final fn = DynamicLibrary.open('crypt32.dll')
          .lookupFunction<_Native, _Protect>(
              wrap ? 'CryptProtectData' : 'CryptUnprotectData');
      final free = DynamicLibrary.open('kernel32.dll').lookupFunction<
          Pointer<Void> Function(Pointer<Void>),
          Pointer<Void> Function(Pointer<Void>)>('LocalFree');
      final src = a<_Blob>(), dest = a<_Blob>();
      src.ref.length = bytes.length;
      src.ref.bytes = a<Uint8>(bytes.length);
      src.ref.bytes.asTypedList(bytes.length).setAll(0, bytes);
      try {
        if (fn(src, nullptr, nullptr, nullptr, nullptr, 1, dest) == 0)
          throw StateError('Windows key protection failed');
        return Uint8List.fromList(dest.ref.bytes.asTypedList(dest.ref.length));
      } finally {
        src.ref.bytes.asTypedList(bytes.length).fillRange(0, bytes.length, 0);
        if (dest.ref.bytes != nullptr) {
          dest.ref.bytes
              .asTypedList(dest.ref.length)
              .fillRange(0, dest.ref.length, 0);
          free(dest.ref.bytes.cast());
        }
      }
    });

Uint8List _random(int size) {
  final rng = Random.secure();
  return Uint8List.fromList(List.generate(size, (_) => rng.nextInt(256)));
}

final _header = Uint8List.fromList(utf8.encode('DOTTAILOR1'));
Uint8List _crypt(bool encrypt, Uint8List key, Uint8List nonce, Uint8List body) {
  if (key.length != 32) throw const FormatException();
  final cipher = GCMBlockCipher(AESEngine())
    ..init(encrypt, AEADParameters(KeyParameter(key), 128, nonce, _header));
  return cipher.process(body);
}

RecordMap _decode(String path, Uint8List key) {
  final file = File(path);
  if (file.lengthSync() > 256 * 1024 * 1024) throw const FormatException();
  final raw = file.readAsBytesSync();
  final start = _header.length;
  if (raw.length < start + 28 ||
      ascii.decode(raw.sublist(0, start)) != 'DOTTAILOR1')
    throw const FormatException();
  final plain = _crypt(
      false, key, raw.sublist(start, start + 12), raw.sublist(start + 12));
  final result = jsonDecode(utf8.decode(gzip.decode(plain))) as RecordMap;
  DateTime.parse(result['time']);
  LocalShop.validate(result['data']);
  return result;
}

void _write(String path, Uint8List key, RecordMap envelope) {
  final nonce = _random(12);
  final plain = jsonEncode(envelope);
  final body = Uint8List.fromList(gzip.encode(utf8.encode(plain)));
  final tmp = File('$path.partial');
  try {
    tmp.writeAsBytesSync(
        [..._header, ...nonce, ..._crypt(true, key, nonce, body)],
        flush: true);
    if (jsonEncode(_decode(tmp.path, key)) != plain)
      throw StateError('Verification failed');
    tmp.renameSync(path);
  } finally {
    if (tmp.existsSync()) tmp.deleteSync();
  }
}

Future<void> _workerWrite(String path, Uint8List key, RecordMap data) =>
    Isolate.run(() => _write(path, key, data));
Future<RecordMap> _workerRead(String path, Uint8List key) =>
    Isolate.run(() => _decode(path, key));

// A recovery test uses exactly the SQLite restore path without touching the shop.
RecordMap _trial(String path, Uint8List key) {
  final envelope = _decode(path, key);
  final scratch = LocalShop(':memory:');
  try {
    scratch.replaceFromSnapshot(envelope['data']);
    return envelope;
  } finally {
    scratch.close();
  }
}

Future<RecordMap> _workerTrial(String path, Uint8List key) =>
    Isolate.run(() => _trial(path, key));

// Include both removable media and USB disks reported as fixed drives.
List<String> backupDrives() {
  if (!Platform.isWindows) return [];
  final kernel = DynamicLibrary.open('kernel32.dll');
  final mask = kernel
      .lookupFunction<Uint32 Function(), int Function()>('GetLogicalDrives')();
  final kind = kernel.lookupFunction<Uint32 Function(Pointer<Utf16>),
      int Function(Pointer<Utf16>)>('GetDriveTypeW');
  return using((a) {
    final result = <String>[];
    for (var i = 0; i < 26; i++) {
      if (mask & (1 << i) == 0) continue;
      final root = '${String.fromCharCode(65 + i)}:\\';
      if ([2, 3].contains(kind(root.toNativeUtf16(allocator: a))))
        result.add(root);
    }
    return result;
  });
}

class ShopBackup {
  final LocalShop db;
  final Uint8List? _testKey;
  ShopBackup(this.db) : _testKey = null;
  ShopBackup.forTest(this.db, Uint8List key) : _testKey = key;
  Directory get folder => Directory('${File(db.path).parent.path}/Backups');
  Uint8List get _key {
    if (_testKey != null) return _testKey;
    final file = File('${File(db.path).parent.path}/backup.key');
    if (!file.existsSync()) {
      final tmp = File('${file.path}.partial');
      tmp.writeAsBytesSync(_protect(_random(32), true), flush: true);
      tmp.renameSync(file.path);
    }
    final key = _protect(file.readAsBytesSync(), false);
    if (key.length != 32) throw const FormatException();
    return key;
  }

  String get recoveryKey => base64UrlEncode(_key);
  List<File> get files => !folder.existsSync()
      ? []
      : (folder
          .listSync(followLinks: false)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dtbackup'))
          .toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync())));
  bool busy = false;
  bool failed = false;
  int saved = -1;
  DateTime? last;
  File get _exportStamp => File('${db.path}.last-export');
  late DateTime? lastExport = _readExportStamp();
  DateTime? _readExportStamp() {
    try {
      return DateTime.tryParse(_exportStamp.readAsStringSync())?.toLocal();
    } on IOException {
      return null;
    }
  }

  bool exportDue(DateTime now) {
    final stamp = lastExport;
    return stamp == null ||
        stamp.isAfter(now) ||
        now.difference(stamp) >= const Duration(days: 7);
  }

  bool needsBackup(DateTime now) {
    final t = last;
    return failed ||
        saved != db.changes ||
        t == null ||
        now.year != t.year ||
        now.month != t.month ||
        now.day != t.day;
  }

  Future<RecordMap> verify(File file, [String? code]) async {
    if (busy) throw StateError('Backup in progress');
    busy = true;
    try {
      return await _workerTrial(
          file.path, code == null ? _key : base64Url.decode(code.trim()));
    } finally {
      busy = false;
    }
  }

  Future<RecordMap> read(File file, [String? code]) => _workerRead(
      file.path, code == null ? _key : base64Url.decode(code.trim()));

  Future<File> _save(String kind) async {
    folder.createSync(recursive: true);
    final now = DateTime.now();
    final path =
        '${folder.path}/DotTailor-${now.toIso8601String().replaceAll(':', '-')}-$kind.dtbackup';
    final revision = db.changes;
    final data = db.snapshot();
    LocalShop.validate(data);
    await _workerWrite(path, _key, {
      'time': now.toUtc().toIso8601String(),
      'data': data,
      if (db.hybrid) 'pendingCount': db.pending.length
    });
    saved = revision;
    last = now;
    return File(path);
  }

  Future<File> beforeUpdate() async {
    if (busy) throw StateError('Backup in progress');
    busy = true;
    try {
      final file = await _save('upgrade');
      final restored = await _workerTrial(file.path, _key);
      if (jsonEncode(restored['data']) != jsonEncode(db.snapshot())) {
        throw StateError('Update backup mismatch');
      }
      return file;
    } finally {
      busy = false;
    }
  }

  Future<File> save({bool automatic = false}) async {
    if (busy) throw StateError('Backup in progress');
    busy = true;
    try {
      final file = await _save(automatic ? 'auto' : 'manual');
      if (automatic) prune(files, DateTime.now());
      failed = false;
      return file;
    } catch (_) {
      failed = true;
      rethrow;
    } finally {
      busy = false;
    }
  }

  // Keep the verified local copy even if the destination is disconnected.
  Future<File> exportTo(Directory destination) async {
    if (busy) throw StateError('Backup in progress');
    busy = true;
    try {
      if (!destination.existsSync())
        throw const FileSystemException('Missing destination');
      final local = await _save('manual');
      failed = false;
      final target = Directory('${destination.path}/Dot Tailor Backups');
      target.createSync();
      final name = local.uri.pathSegments.last
          .replaceFirst('-manual.dtbackup', '-${const Uuid().v4()}.dtbackup');
      final output = File('${target.path}/$name');
      final partial = File('${output.path}.partial');
      try {
        await local.copy(partial.path);
        await _workerTrial(partial.path, _key);
        final copy = await partial.rename(output.path);
        final verified = DateTime.now();
        lastExport = verified;
        try {
          _exportStamp.writeAsStringSync(verified.toUtc().toIso8601String(),
              flush: true);
        } on IOException {
          // The copy is verified. If the reminder cannot persist, show it next launch.
        }
        return copy;
      } finally {
        if (partial.existsSync()) partial.deleteSync();
      }
    } finally {
      busy = false;
    }
  }

  // Only rotate generated automatic files. Preserve all manual and safety copies.
  static void prune(List<File> latestFirst, DateTime now) {
    final days = <String>{}, weeks = <int>{}, months = <String>{};
    for (final f in latestFirst) {
      if (!RegExp(r'^DotTailor-\d{4}-\d\d-\d\dT[\d.-]+-auto\.dtbackup$')
          .hasMatch(f.uri.pathSegments.last)) continue;
      final t = f.lastModifiedSync();
      final age = now.difference(t);
      if (age.inHours < 24) continue;
      final day = DateTime.utc(t.year, t.month, t.day);
      final week =
          day.subtract(Duration(days: t.weekday - 1)).millisecondsSinceEpoch;
      if (age.inDays < 30 && days.add(day.toIso8601String())) continue;
      if (age.inDays < 91 && weeks.add(week)) continue;
      if ((now.year - t.year) * 12 + now.month - t.month < 12 &&
          months.add('${t.year}-${t.month}')) continue;
      f.deleteSync();
    }
  }

  Future<void> restore(RecordMap envelope) async {
    if (busy || db.hybrid || db.list('monitor').firstOrNull?['owner'] != null)
      throw StateError('Unavailable');
    busy = true;
    try {
      LocalShop.validate(envelope['data']);
      final revision = db.changes;
      if (db.shop != null) {
        await _save('safety');
      } else if (db.snapshot().values.any((v) => (v as List).isNotEmpty)) {
        throw StateError('Incomplete shop');
      }
      if (db.closed || db.changes != revision) throw StateError('Shop changed');
      // Restore as an independent local shop. Never replay operations or
      // associate the recovered copy with a signed-in cloud account.
      final data = RecordMap.from(envelope['data']);
      final settings = RecordMap.from(data['shop'].single)
        ..remove('cloud')
        ..remove('account');
      data['shop'] = [settings];
      db.replaceFromSnapshot(data);
      saved = -1;
    } finally {
      busy = false;
    }
  }
}
