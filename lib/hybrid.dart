part of 'main.dart';

Directory _ownerFolder(String uid) => Directory(
    "${Platform.environment['LOCALAPPDATA']!}/Dot Academy/Dot Tailor/Owners/$uid");
File _ownerFile(String uid, String shop) =>
    File('${_ownerFolder(uid).path}/$shop/shop.sqlite');

// Only called after a network failure with a persisted, signed-in session.
List<RowData> _cachedMemberships(String uid) {
  final dir = _ownerFolder(uid);
  if (!dir.existsSync()) return [];
  final result = <RowData>[];
  for (final sub in dir.listSync(followLinks: false).whereType<Directory>()) {
    final id = sub.uri.pathSegments.where((s) => s.isNotEmpty).last;
    final file = _ownerFile(uid, id);
    if (!file.existsSync()) continue;
    LocalShop? db;
    try {
      db = LocalShop(file.path, cloud: id, account: uid);
      final s = db.shop;
      if (s != null && s['account'] == uid && s['cloud'] == id) {
        result.add({
          'shop_id': id,
          'shops': s,
          'role': 'owner',
          'name': s['operator']
        });
      }
    } catch (_) {
      continue;
    } finally {
      db?.close();
    }
  }
  return result;
}

Future<RecordMap> _exchange(SupabaseClient client, RecordMap args) async {
  if (client.auth.currentUser?.id != args['actor_id'])
    throw StateError('Account changed');
  final result = await client
      .rpc('owner_exchange', params: args)
      .timeout(const Duration(seconds: 10));
  if (client.auth.currentUser?.id != args['actor_id'])
    throw StateError('Account changed');
  return Map<String, dynamic>.from(result);
}

class _OwnerDesk extends StatefulWidget {
  final RowData member;
  final VoidCallback onSwitch;
  const _OwnerDesk({super.key, required this.member, required this.onSwitch});
  @override
  State<_OwnerDesk> createState() => _OwnerDeskState();
}

class _OwnerDeskState extends State<_OwnerDesk> {
  late final uid = api.auth.currentUser!.id;
  late final shop = widget.member['shop_id'] as String;
  LocalShop? db;
  bool blocked = false, opening = false;
  @override
  void initState() {
    super.initState();
    try {
      if (_ownerFile(uid, shop).existsSync()) {
        db = LocalShop(_ownerFile(uid, shop).path, cloud: shop, account: uid);
        final s = db!.shop;
        if (s == null) {
          db!.close();
          db = null;
        } else if (s['cloud'] != shop || s['account'] != uid) {
          blocked = true;
        }
      }
    } catch (_) {
      blocked = true;
    }
  }

  @override
  void dispose() {
    db?.close();
    super.dispose();
  }

  Future<void> enable() async {
    final yes = await stableDialog<bool>(
        context,
        (ctx) => AlertDialog(
                title: const Tr('Enable offline access'),
                content: const Tr(
                    'Save this shop on this Windows account. Use a trusted PC. Changes will sync when connected.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Tr('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Tr('Enable offline access'))
                ]));
    if (!mounted || yes != true) return;
    setState(() => opening = true);
    LocalShop? next;
    try {
      final file = _ownerFile(uid, shop);
      file.parent.createSync(recursive: true);
      next = LocalShop(file.path, cloud: shop, account: uid);
      if (!await next.exchange((args) => _exchange(api, args),
          canInstall: () => mounted)) return;
      if (mounted) {
        db = next;
        next = null;
      }
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Tr(
                'Could not download the shop. Check your connection and try again.')));
    } finally {
      next?.close();
      if (mounted) setState(() => opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (blocked)
      return Scaffold(
          body: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Tr(
            'Cannot open the local shop. Close other copies of Dot Tailor and try again.'),
        TextButton(onPressed: widget.onSwitch, child: const Tr('Switch shop'))
      ])));
    if (opening)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Workspace(
        key: ValueKey(db != null),
        member: widget.member,
        local: db,
        onEnableOffline: db == null ? enable : null,
        onSwitch: widget.onSwitch);
  }
}

extension _HybridDesk on _WorkspaceState {
  bool get hybrid => local?.hybrid == true;
  Future<void> syncDesk() async {
    final db = local!;
    if (!mounted || db.closed || db.exchanging || backup?.busy == true) return;
    final started = db.changes;
    try {
      final installed = await db.exchange((args) => _exchange(api, args),
          canInstall: () =>
              mounted && ModalRoute.of(context)?.isCurrent == true);
      if (!mounted || db.closed) return;
      syncLabel = installed ? 'Synced' : 'Pending sync';
      if (installed) {
        if (started != db.changes) {
          readDesktop(db);
          reportRows = null;
        }
        lastLoaded = DateTime.now();
      }
    } on SocketException {
      syncLabel = 'Offline';
    } on TimeoutException {
      syncLabel = 'Connection timed out';
    } on IncompleteSync {
      syncLabel = 'Sync conflict';
    } on PostgrestException catch (e) {
      if (!mounted) return;
      if (e.code == '42501') {
        error = 'Not authorized';
        syncLabel = 'Not authorized';
      } else {
        syncLabel = e.message.contains('Offline conflict')
            ? 'Sync conflict'
            : 'Pending sync';
      }
    } catch (e) {
      syncLabel = e is AuthRetryableFetchException ||
              e.toString().contains('SocketException')
          ? 'Offline'
          : 'Pending sync';
    }
    if (mounted) rebuildDesk();
  }

  void readDesktop(LocalShop db) {
    loadedSettings = db.shop!;
    customers = db
        .list('customers')
        .map((c) => <String, dynamic>{...c, 'name': c['full_name']})
        .toList();
    employees = db.list('employees');
    orders = db.list('orders');
    if (hybrid)
      orders
          .sort((a, b) => val(a, 'created_at').compareTo(val(b, 'created_at')));
    payments = db.list('payments');
    jobs = desktopJobs(db.items);
  }

  Widget connectionControl() {
    if (!hybrid && MediaQuery.sizeOf(context).width < 650)
      return IconButton(
          tooltip: tr(context, 'Enable offline access'),
          onPressed: busy ? null : widget.onEnableOffline,
          icon: const Icon(Icons.cloud_download_outlined));
    if (!hybrid)
      return TextButton.icon(
          onPressed: busy ? null : widget.onEnableOffline,
          icon: const Icon(Icons.cloud_download_outlined),
          label: const Tr('Enable offline access'));
    final n = local!.pending.length;
    final label = n > 0 && syncLabel == 'Synced' ? 'Pending sync' : syncLabel;
    return ActionChip(
        avatar: Icon(
            switch (label) {
              'Synced' => Icons.cloud_done_outlined,
              'Syncing' => Icons.sync,
              'Pending sync' => Icons.cloud_upload_outlined,
              'Offline' || 'Connection timed out' => Icons.cloud_off_outlined,
              _ => Icons.warning_amber_rounded,
            },
            color: label == 'Synced'
                ? Theme.of(context).colorScheme.primary
                : label == 'Syncing' || label == 'Pending sync'
                    ? null
                    : Theme.of(context).colorScheme.error,
            size: 18),
        label: Text('${tr(context, label)}${n == 0 ? "" : " · $n"}'),
        onPressed: busy
            ? null
            : () async {
                final retry = await stableDialog<bool>(
                    context,
                    (ctx) => AlertDialog(
                            title: Tr(label),
                            content: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(val(settings, 'name')),
                                  Text('${tr(ctx, "Pending sync")}  $n'),
                                  if (lastLoaded != null)
                                    Text(
                                        '${tr(ctx, "Last refreshed")}  ${lastLoaded.toString().substring(0, 16)}'),
                                  Tr(label == 'Sync conflict'
                                      ? 'A cloud record changed. Your edits are saved on this PC. Back up before resolving.'
                                      : 'Use this shop on your phone. Temporary L- numbers change after sync.')
                                ]),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Tr('Close')),
                              FilledButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Tr('Refresh'))
                            ]));
                if (mounted && retry == true) await refresh();
              });
  }
}
