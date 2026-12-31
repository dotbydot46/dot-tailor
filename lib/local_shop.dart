import 'dart:convert';
import 'pilot.dart';
import 'order_measurement.dart';
import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:uuid/uuid.dart';

typedef RecordMap = Map<String, dynamic>;
typedef _Strings = Pointer<Pointer<Utf8>>;
typedef _Table = Pointer<_Strings>;

// Windows ships SQLite. Linux uses the same C API for CI tests.
class IncompleteSync implements Exception {
  const IncompleteSync();
}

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
  final String? cloud;
  final String? account;
  bool get hybrid => cloud != null;
  final Pilot? pilot;
  LocalShop(this.path, {this.cloud, this.account, this.pilot}) {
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
  int get schemaVersion => int.parse(_sql('PRAGMA user_version').single);
  // P01 v0.8.12 used unversioned records. No row or identifier changes.
  void migratePilot() {
    if (pilot == null || hybrid) throw StateError('Expected a local pilot');
    _transaction(() {
      if (schemaVersion > 1) throw StateError('Newer shop format');
      if (schemaVersion == 0) {
        if (shop != null) validate(snapshot());
        _sql('PRAGMA user_version=1');
      }
    });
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
    if (kind == 'shop') pilot?.check(row);
    if (kind != 'monitor' && kind != 'outbox') changes++;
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
    if (kinds
        .any((k) => k != 'monitor' && k != 'outbox' && !tables.contains(k)))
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
          (r['number'] is! int &&
              !RegExp(r'^L-[A-F0-9]{8}$').hasMatch(r['number'].toString())) ||
          r['employee_id'] != null &&
              !ids['employees']!.contains(r['employee_id']))
        throw const FormatException();
    }
  }

  List<RecordMap> get pending => list('outbox').reversed.toList();

  void _enqueue(String kind, String target, RecordMap data,
      [RecordMap? before]) {
    if (!hybrid) return;
    _put('outbox', {
      'id': const Uuid().v4(),
      'kind': kind,
      'target': target,
      'data': data,
      'before': before
    });
  }

  bool exchanging = false;
  Future<bool> exchange(Future<RecordMap> Function(RecordMap) send,
      {bool Function()? canInstall}) async {
    if (!hybrid || exchanging || closed) return false;
    exchanging = true;
    try {
      final revision = changes;
      final queue = pending;
      final data =
          await send({'s': cloud, 'actor_id': account, 'edits': queue});
      if (closed || changes != revision || canInstall?.call() == false)
        return false;
      final settings = data['shop'].single;
      if (settings['cloud'] != cloud || settings['account'] != account)
        throw StateError('Wrong shop');
      final grouped = <String, List<dynamic>>{};
      for (final item in data.remove('items') as List) {
        (grouped[item['order_id']] ??= []).addAll(item['jobs']);
      }
      data['jobs'] = [
        for (final o in data['orders'])
          if (o['simple'] == true)
            <String, dynamic>{...grouped[o['id']]!.single as Map, 'id': o['id']}
          else
            <String, dynamic>{'id': o['id'], 'group': grouped[o['id']] ?? []}
      ];
      validate(data);
      final current = snapshot();
      // The owner API returns a full shop. It never hard-deletes business
      // records. An incomplete download must not clear the pending queue.
      for (final k in ['customers', 'employees', 'measurements', 'orders']) {
        final ids = {for (final row in data[k]) row['id']};
        if ((current[k] as List).any((row) => !ids.contains(row['id'])))
          throw const IncompleteSync();
      }
      // Advance payments can acquire a new ID on first sync. Require every
      // local payment to be represented once by order and exact amount.
      Map<(String, int), int> receipts(RecordMap source) {
        final counts = <(String, int), int>{};
        for (final p in source['payments']) {
          final key =
              (p['order_id'] as String, ((p['amount'] as num) * 100).round());
          counts[key] = (counts[key] ?? 0) + 1;
        }
        return counts;
      }

      final remote = receipts(data);
      for (final entry in receipts(current).entries) {
        if ((remote[entry.key] ?? 0) < entry.value)
          throw const IncompleteSync();
      }
      if (queue.isNotEmpty ||
          jsonEncode(current) !=
              jsonEncode({for (final k in tables) k: data[k]})) {
        _replace(data);
      }
      return true;
    } finally {
      exchanging = false;
    }
  }

  void replaceFromSnapshot(RecordMap data) {
    if (hybrid) throw StateError('Restore only into an independent shop');
    _replace(data);
  }

  void _replace(RecordMap data) {
    validate(data);
    pilot?.check(data['shop'].single as RecordMap);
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

  RecordMap? get shop {
    final row = _get('shop', 'local');
    if (row != null) pilot?.check(row);
    return row;
  }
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
    final old = id == null ? null : _get(kind, id);
    _transaction(() {
      _put(kind, row);
      _enqueue(kind, kind == 'shop' ? cloud ?? 'local' : row['id'], row, old);
    });
    return row;
  }

  List<RecordMap> measurements(String customer) =>
      list('measurements').where((m) => m['customer_id'] == customer).toList();
  List<RecordMap> get items => list('jobs')
      .map((j) => <String, dynamic>{
            'order_id': j['id'],
            'jobs': j['group'] ?? [j]
          })
      .toList();

  void createOrder(String id, String customer, RecordMap p) => _transaction(() {
        if (_get('orders', id) != null) return;
        final m = p['m'] == null ? null : _get('measurements', p['m']);
        if (_get('customers', customer) == null ||
            !usableFitting(m) ||
            m?['customer_id'] != customer)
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
          'number': hybrid ? 'L-${id.substring(0, 8).toUpperCase()}' : number,
          'simple': true,
          'created_at': _now,
          'customer_id': customer,
          'garment': p['g'],
          'quantity': p['q'],
          'due_date': p['d'],
          'price': p['p'],
          'fabric': p['f'],
          if (!hybrid && p['pieces'] is Map) 'pieces': p['pieces'],
          if (!hybrid && p['colour'] != null) 'colour': p['colour'],
          'notes': p['n'],
          'employee_id': p['e'],
          'snapshot': m,
          'status': assigned ? 'Assigned' : 'New'
        });
        _put('jobs', {
          'id': id,
          'state': assigned ? 'assigned' : 'new',
          'stage': hybrid
              ? 'whole'
              : assigned
                  ? 'stitching'
                  : 'whole',
          'employee_id': p['e'],
          'due_date': assigned || hybrid ? p['d'] : null
        });
        if ((p['a'] as num) > 0) _payment(id, id, p['a'], 'Cash', false);
        _enqueue('order', id, {'customer': customer, ...p});
      });
  void payment(String request, String id, num amount, String method,
          {int? expectedCents}) =>
      _transaction(() => _payment(request, id, amount, method, true,
          expectedCents: expectedCents));
  void _payment(
      String request, String id, num amount, String method, bool queue,
      {int? expectedCents}) {
    if (_get('payments', request) != null) return;
    final order = _get('orders', id)!;
    if (order['status'] == 'Cancelled') throw StateError('Cancelled order');
    final price = order['price'] as num;
    final paid = list('payments')
        .where((p) => p['order_id'] == id)
        .fold<int>(0, (s, p) => s + ((p['amount'] as num) * 100).round());
    if (expectedCents != null && (price * 100).round() - paid != expectedCents)
      throw StateError('Payment balance changed');
    if (!amount.isFinite ||
        amount <= 0 ||
        (amount * 100).round() / 100 != amount ||
        paid + (amount * 100).round() > (price * 100).round())
      throw StateError('Invalid payment');
    if (queue)
      _enqueue('pay', id, {
        'request': request,
        'amount': amount,
        'method': method,
        'balance': ((price * 100).round() - paid) / 100
      });
    _put('payments', {
      'id': request,
      'order_id': id,
      'amount': amount,
      'method': method,
      'paid_at': _now
    });
  }

  // Corrections and the original fitting are committed together, including in backups.
  void correct(String id, RecordMap expected, RecordMap patch) =>
      _transaction(() {
        if (hybrid) throw StateError('Cloud corrections require sync');
        final o = _get('orders', id)!, j = _get('jobs', id)!;
        final paid = list('payments')
            .where((p) => p['order_id'] == id)
            .fold<int>(0, (s, p) => s + ((p['amount'] as num) * 100).round());
        RecordMap version() => {
              for (final k in [
                'status',
                'price',
                'quantity',
                'due_date',
                'employee_id',
                'snapshot',
                'notes',
                'garment',
                if(o.containsKey('pieces')) 'pieces',
                if(o.containsKey('colour')) 'colour',
              ])
                k: o[k],
              'worker_due': j['due_date'],
              'paid': paid / 100
            };
        final prior = version();
        if (o['simple'] != true ||
            ![
              'New',
              'Assigned',
              'Cutting',
              'Stitching',
              'Trouser stitching',
              'Finishing',
              'Quality check'
            ].contains(o['status']) ||
            prior.keys.any((k) =>
                jsonEncode(prior[k]) != jsonEncode(expected[k]) &&
                prior[k] != expected[k])) throw StateError('Order changed');
        final kind = patch['kind'];
        if (kind == 'cancel') {
          final reason = (patch['reason'] as String).trim();
          if (reason.isEmpty || reason.length > 500)
            throw StateError('Reason required');
          o['status'] = 'Cancelled';
          j['state'] = 'cancelled';
        } else if (kind == 'reassign') {
          if (j['employee_id'] == null ||
              _get('employees', patch['employee_id'])?['active'] != true)
            throw StateError('Invalid assignment');
          o['employee_id'] = j['employee_id'] = patch['employee_id'];
          j['due_date'] = patch['worker_due'];
        } else if (kind == 'edit') {
          final qty = patch['quantity'] as int, price = patch['price'] as num;
          final due = patch['due_date'] as String;
          if (qty < 1 ||
              qty > 1000 ||
              !price.isFinite ||
              price < 0 ||
              (price * 100).round() < paid ||
              DateTime.tryParse(due) == null ||
              (j['employee_id'] != null &&
                  due != o['due_date'] &&
                  due.compareTo(j['due_date'] ?? '') < 0))
            throw StateError('Invalid correction');
          final fit = patch['fit'];
          if (fit != null) {
            final record = <String, dynamic>{
              'id': const Uuid().v4(),
              'customer_id': o['customer_id'],
              'garment': o['garment'],
              'created_at': _now,
              'unit': fit['unit'],
              'values': fit['values'],
              'notes': fit['notes']
            };
            if (!usableFitting(record)) throw StateError('Invalid fitting');
            _put('measurements', record);
            o['snapshot'] = record;
            o['notes'] = fit['notes'];
          }
          if (o['snapshot'] == null) throw StateError('Measurements required');
          // Replace the map so the correction history keeps the original cards.
          if (o['pieces'] is Map && qty < o['quantity']) {
            o['pieces'] = Map<String, dynamic>.from(o['pieces'])
              ..removeWhere((index, _) => int.parse(index) >= qty);
          }
          o.addAll({'quantity': qty, 'price': price, 'due_date': due});
        } else {
          throw StateError('Invalid correction');
        }
        o['corrections'] = [
          {
            'kind': kind,
            'reason': patch['reason'],
            'at': _now,
            'before': prior,
            'after': version()
          },
          ...?o['corrections'] as List?
        ];
        _put('jobs', j);
        _put('orders', o);
      });

  void change(String id, String action, [RecordMap patch = const {}]) =>
      _transaction(() {
        final o = _get('orders', id)!, j = _get('jobs', id)!;
        _enqueue(action, id, patch, j);
        if ([
          'New',
          'Assigned',
          'Cutting',
          'Stitching',
          'Trouser stitching',
          'Finishing',
          'Quality check'
        ].contains(o['status'])) {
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
