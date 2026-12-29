import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:uuid/uuid.dart';

typedef RecordMap = Map<String, dynamic>;
typedef _Strings = Pointer<Pointer<Utf8>>;
typedef _Table = Pointer<_Strings>;

// Windows ships SQLite. Linux uses the same C API for CI tests.
class LocalShop {
  static final _lib = DynamicLibrary.open(
      Platform.isWindows ? 'winsqlite3.dll' : 'libsqlite3.so.0');
  static final _open = _lib.lookupFunction<
      Int32 Function(Pointer<Utf8>, Pointer<Pointer<Void>>),
      int Function(Pointer<Utf8>, Pointer<Pointer<Void>>)>('sqlite3_open');
  static final _close = _lib.lookupFunction<Int32 Function(Pointer<Void>),
      int Function(Pointer<Void>)>('sqlite3_close');
  static final _query = _lib.lookupFunction<
      Int32 Function(Pointer<Void>, Pointer<Utf8>, _Table, Pointer<Int32>,
          Pointer<Int32>, Pointer<Pointer<Utf8>>),
      int Function(Pointer<Void>, Pointer<Utf8>, _Table, Pointer<Int32>,
          Pointer<Int32>, Pointer<Pointer<Utf8>>)>('sqlite3_get_table');
  static final _free =
      _lib.lookupFunction<Void Function(_Strings), void Function(_Strings)>(
          'sqlite3_free_table');
  Pointer<Void> _db = nullptr;
  final String path;
  int changes = 0;
  bool get closed => _db == nullptr;
  LocalShop(this.path) {
    try {
      using((a) {
        final out = a<Pointer<Void>>();
        final rc = _open(path.toNativeUtf8(allocator: a), out);
        _db = out.value;
        if (rc != 0) throw StateError('Cannot open local shop');
      });
      // One operator per database. Keep the lock until leaving the shop.
      _sql('PRAGMA locking_mode=EXCLUSIVE');
      _sql('PRAGMA synchronous=FULL');
      _sql('BEGIN EXCLUSIVE');
      _sql(
          'CREATE TABLE IF NOT EXISTS records(kind TEXT NOT NULL,id TEXT NOT NULL,body TEXT NOT NULL,PRIMARY KEY(kind,id))');
      _sql('COMMIT');
    } catch (_) {
      close();
      rethrow;
    }
  }
  void close() {
    if (_db != nullptr) {
      _close(_db);
      _db = nullptr;
    }
  }

  List<String> _sql(String sql) => using((a) {
        if (_db == nullptr) throw StateError('Shop closed');
        final out = a<_Strings>(), n = a<Int32>(), columns = a<Int32>();
        final rc = _query(
            _db, sql.toNativeUtf8(allocator: a), out, n, columns, nullptr);
        try {
          if (rc != 0) throw StateError('Local database error $rc');
          return [
            for (int i = 1; i <= n.value; i++)
              out.value[i * columns.value].toDartString()
          ];
        } finally {
          if (out.value != nullptr) _free(out.value);
        }
      });
  void _transaction(void Function() write) {
    _sql('BEGIN IMMEDIATE');
    try {
      write();
      _sql('COMMIT');
    } catch (_) {
      _sql('ROLLBACK');
      rethrow;
    }
  }

  static String _quote(String s) => "'" + s.replaceAll("'", "''") + "'";
  static String get _now => DateTime.now().toUtc().toIso8601String();
  void _put(String kind, RecordMap row) {
    if (kind != 'monitor') changes++;
    final id = row['id'] as String;
    _sql(
        'INSERT OR REPLACE INTO records VALUES(${_quote(kind)},${_quote(id)},${_quote(jsonEncode(row))})');
  }

  List<RecordMap> list(String kind) => _sql(
          'SELECT body FROM records WHERE kind=${_quote(kind)} ORDER BY rowid DESC')
      .map((v) => jsonDecode(v) as RecordMap)
      .toList();
  RecordMap? _get(String kind, String id) {
    final s = _sql(
            'SELECT body FROM records WHERE kind=${_quote(kind)} AND id=${_quote(id)}')
        .firstOrNull;
    return s == null ? null : jsonDecode(s) as RecordMap;
  }

  static const tables = [
    'shop',
    'customers',
    'employees',
    'measurements',
    'orders',
    'jobs',
    'payments'
  ];
  RecordMap snapshot() {
    if (_sql('PRAGMA quick_check').single != 'ok')
      throw StateError('Database check failed');
    final kinds = _sql('SELECT DISTINCT kind FROM records');
    if (kinds.any((k) => k != 'monitor' && !tables.contains(k)))
      throw StateError('Unsupported data');
    return {for (final k in tables) k: list(k)};
  }

  static void validate(RecordMap data) {
    final ids = <String, Set<String>>{};
    for (final k in tables) {
      final seen = ids[k] = <String>{};
      for (final r in data[k] as List) {
        if (!seen.add(r['id'] as String)) throw const FormatException();
      }
    }
    final s = data['shop'].single;
    if (s['id'] != 'local' ||
        s['name'] is! String ||
        s['operator'] is! String ||
        s['currency'] is! String ||
        !['in', 'cm'].contains(s['unit'])) throw const FormatException();
    for (final k in ['measurements', 'orders']) {
      for (final r in data[k]) {
        if (!ids['customers']!.contains(r['customer_id']))
          throw const FormatException();
      }
    }
    for (final r in data['payments']) {
      if (!ids['orders']!.contains(r['order_id']) || r['amount'] is! num)
        throw const FormatException();
    }
    if (ids['orders']!.length != ids['jobs']!.length)
      throw const FormatException();
    for (final r in data['orders']) {
      if (!ids['jobs']!.contains(r['id']) ||
          r['price'] is! num ||
          r['number'] is! int ||
          r['employee_id'] != null &&
              !ids['employees']!.contains(r['employee_id']))
        throw const FormatException();
    }
  }

  void replaceFromSnapshot(RecordMap data) {
    validate(data);
    if (list('monitor').firstOrNull?['owner'] != null)
      throw StateError('Sharing active');
    _transaction(() {
      _sql('DELETE FROM records');
      for (final k in tables) {
        for (final row in (data[k] as List).reversed) {
          _put(k, row);
        }
      }
      if (jsonEncode(snapshot()) !=
          jsonEncode({for (final k in tables) k: data[k]}))
        throw StateError('Restore mismatch');
    });
  }

  RecordMap? get shop => _get('shop', 'local');
  void configure(
      String name, String operatorName, String currency, String unit) {
    if (shop != null) throw StateError('Already set up');
    _put('shop', {
      'id': 'local',
      'name': name,
      'operator': operatorName,
      'currency': currency,
      'unit': unit
    });
  }

  RecordMap save(String kind, RecordMap fields, [String? id]) {
    final row = <String, dynamic>{
      if (id != null)
        ..._get(kind, id)!
      else ...{'active': true, 'created_at': _now},
      ...fields,
      'id': id ?? const Uuid().v4()
    };
    _put(kind, row);
    return row;
  }

  List<RecordMap> measurements(String customer) =>
      list('measurements').where((m) => m['customer_id'] == customer).toList();
  List<RecordMap> get items => list('jobs')
      .map((j) => <String, dynamic>{
            'order_id': j['id'],
            'jobs': [j]
          })
      .toList();

  void createOrder(String id, String customer, RecordMap p) => _transaction(() {
        if (_get('orders', id) != null) return;
        final m = p['m'] == null ? null : _get('measurements', p['m']);
        if (_get('customers', customer) == null ||
            (p['m'] != null && m?['customer_id'] != customer))
          throw StateError('Invalid customer or fitting');
        final assigned = p['e'] != null;
        if (assigned && _get('employees', p['e']) == null)
          throw StateError('Unknown worker');
        final number = int.parse(
                _sql("SELECT count(*) FROM records WHERE kind='orders'")
                    .single) +
            1;
        _put('orders', {
          'id': id,
          'number': number,
          'simple': true,
          'created_at': _now,
          'customer_id': customer,
          'garment': p['g'],
          'quantity': p['q'],
          'due_date': p['d'],
          'price': p['p'],
          'fabric': p['f'],
          'notes': p['n'],
          'employee_id': p['e'],
          'snapshot': m,
          'status': assigned ? 'Assigned' : 'New'
        });
        _put('jobs', {
          'id': id,
          'state': assigned ? 'assigned' : 'new',
          'stage': assigned ? 'stitching' : 'whole',
          'employee_id': p['e'],
          'due_date': assigned ? p['d'] : null
        });
        if ((p['a'] as num) > 0) payment(id, id, p['a'], 'Cash');
      });
  void payment(String request, String id, num amount, String method) {
    if (_get('payments', request) != null) return;
    final price = _get('orders', id)!['price'] as num;
    final paid = list('payments')
        .where((p) => p['order_id'] == id)
        .fold<int>(0, (s, p) => s + ((p['amount'] as num) * 100).round());
    if (amount <= 0 || paid + (amount * 100).round() > (price * 100).round())
      throw StateError('Invalid payment');
    _put('payments', {
      'id': request,
      'order_id': id,
      'amount': amount,
      'method': method,
      'paid_at': _now
    });
  }

  void change(String id, String action, [RecordMap patch = const {}]) =>
      _transaction(() {
        final o = _get('orders', id)!, j = _get('jobs', id)!;
        if (['New', 'Assigned'].contains(o['status'])) {
          if (action == 'complete') {
            o['status'] = 'Ready';
            j['state'] = 'approved';
            j['job_history'] = [
              {
                'state': 'approved',
                'employee_id': j['employee_id'],
                'changed_at': _now
              }
            ];
          } else if (action == 'assign' &&
              _get('employees', patch['employee_id']) != null) {
            j.addAll(patch);
            o['employee_id'] = j['employee_id'];
            o['status'] = 'Assigned';
          } else if (action == 'cut' && j['state'] == 'new') {
            j['stage'] = 'stitching';
          } else {
            throw StateError('Invalid job change');
          }
          _put('jobs', j);
        } else if (o['status'] == 'Ready' && action == 'contact') {
          o['contacted_at'] = _now;
        } else if (o['status'] == 'Ready' && action == 'deliver') {
          o['status'] = 'Delivered';
        } else {
          throw StateError('Invalid order change');
        }
        _put('orders', o);
      });
}
