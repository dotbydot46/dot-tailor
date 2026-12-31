part of 'main.dart';

const _localNotice = fixedPilot ? 'This PC only' : offlineEdition
    ? 'No account or internet needed. Records stay on this PC. Save a backup to a separate drive.'
    : 'A separate shop for this Windows account. Mobile view is optional.';

class OfflineWelcome extends StatefulWidget {
  final Directory? directory;
  const OfflineWelcome({super.key, this.directory});

  @override
  State<OfflineWelcome> createState() => _OfflineWelcomeState();
}

class _OfflineWelcomeState extends State<OfflineWelcome> {
  bool opening = false;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final entry = LocalEntry(directory: widget.directory);
    final canChange = !fixedPilot || (entry.shopDirectory != null &&
        Pilot.account(entry.shopDirectory!).existsSync());
    final protected =
        entry.shopDirectory != null && ShopLock(entry.shopDirectory!).enabled;
    Future<void> open({bool recover = false, bool setup = false}) async {
      if (opening) return;
      setState(() => opening = true);
      try {
        await entry.open(context, recover: recover, setup: setup);
      } finally {
        if (mounted) setState(() => opening = false);
      }
    }

    return Scaffold(
        body: SafeArea(
            child: Column(children: [
      const Align(
          alignment: AlignmentDirectional.topEnd,
          child: Padding(padding: EdgeInsets.all(16), child: LanguageMenu())),
      Expanded(
          child: Center(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const DecoratedBox(
                                    decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                            colors: [
                                          dotNavy,
                                          Color(0xff125751)
                                        ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight)),
                                    child: Padding(
                                        padding:
                                            EdgeInsets.symmetric(vertical: 32),
                                        child: Center(
                                            child: DotBrandLogo(
                                                product: 'Tailor',
                                                width: 220,
                                                height: 56,
                                                onDark: true)))),
                                Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Tr('Offline edition',
                                              textAlign: TextAlign.center,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleLarge),
                                          const SizedBox(height: 10),
                                          const Tr(_localNotice,
                                              textAlign: TextAlign.center),
                                          const SizedBox(height: 20),
                                          Container(
                                              decoration: BoxDecoration(
                                                  color: protected
                                                      ? colors.primaryContainer
                                                      : colors
                                                          .surfaceContainerHigh,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          12)),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: 12,
                                                      horizontal: 14),
                                              child: Row(children: [
                                                Icon(
                                                    protected
                                                        ? Icons
                                                            .verified_user_outlined
                                                        : Icons
                                                            .lock_open_outlined,
                                                    color: protected
                                                        ? colors
                                                            .onPrimaryContainer
                                                        : colors
                                                            .onSurfaceVariant),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                    child: Tr(
                                                        protected
                                                            ? 'Password required'
                                                            : 'Shop is unlocked',
                                                        style: Theme.of(context)
                                                            .textTheme
                                                            .titleSmall)),
                                              ])),
                                          const SizedBox(height: 14),
                                          FilledButton.icon(
                                              onPressed:
                                                  opening ? null : () => open(),
                                              icon: Icon(protected
                                                  ? Icons.lock_outline
                                                  : Icons.storefront_outlined),
                                              label: Tr(protected
                                                  ? 'Unlock shop'
                                                  : 'Open local shop')),
                                          if (canChange) const SizedBox(height: 10),
                                          if (canChange) OutlinedButton.icon(
                                              onPressed: opening
                                                  ? null
                                                  : () => open(setup: true),
                                              icon: const Icon(Icons.password),
                                              label: Tr(protected
                                                  ? 'Change shop password'
                                                  : 'Set shop password')),
                                          TextButton.icon(
                                              onPressed: opening
                                                  ? null
                                                  : () => open(recover: true),
                                              icon: const Icon(Icons.restore),
                                              label:
                                                  const Tr('Restore backup')),
                                        ]))
                              ])))))),
      const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: DotAcademyFooter()),
    ])));
  }
}

class LocalEntry extends StatelessWidget {
  final Directory? directory;
  const LocalEntry({super.key, this.directory});
  Directory? get shopDirectory {
    final folder = Platform.environment['LOCALAPPDATA'];
    return directory ??
        (folder == null
            ? null
            : Directory(
                '$folder/Dot Academy/${fixedPilot ? 'Dot Tailor P01' : offlineEdition ? 'Dot Tailor Offline' : 'Dot Tailor'}'));
  }

  Future<void> open(BuildContext context,
      {bool recover = false, bool setup = false}) async {
    LocalShop? store;
    try {
      final dir = shopDirectory;
      if (dir == null) throw StateError('Missing profile');
      dir.createSync(recursive: true);
      final lock = ShopLock(dir);
      if (fixedPilot || offlineEdition || setup) {
        if (!await lock.prompt(context, setup: setup) ||
            !context.mounted) return;
        if (setup) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Tr('Password saved')));
          return;
        }
      }
      final pilot = lock.identity;
      if (fixedPilot && pilot == null) return;
      final db = store = LocalShop('${dir.path}/shop.sqlite', pilot: pilot);
      if (pilot != null) db.migratePilot();
      if (pilot != null && db.shop == null) {
        db.configure(pilot.shop, pilot.operatorName, 'AFN', 'in');
      }
      if (recover) {
        final route =
            MaterialPageRoute<bool>(builder: (_) => BackupPage(ShopBackup(db)));
        final restored = await Navigator.of(context).push(route);
        await route.completed;
        if (restored != true || !context.mounted) return;
      }
      if (db.shop == null) {
        final d = await editFields(context, 'Create local shop', [
          const Field('shop', 'Shop name'),
          const Field('name', 'Your name'),
          const Field('currency', 'Currency', 'AFN'),
          const Field('unit', 'Measurement unit', 'in', ['in', 'cm'])
        ]);
        if (d == null || !context.mounted) return;
        db.configure(
            d['shop']!, d['name']!, d['currency']!.toUpperCase(), d['unit']!);
      }
      if (!context.mounted) return;
      final shop = db.shop!;
      final route = MaterialPageRoute<void>(
          builder: (ctx) => Workspace(
              local: db,
              member: {
                'shop_id': 'local',
                'name': shop['operator'],
                'role': 'owner',
                'shops': shop
              },
              onSwitch: () => Navigator.pop(ctx)));
      await Navigator.of(context).push(route);
      await route.completed;
    } catch (_) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Tr(
                'Cannot open the local shop. Close other copies of Dot Tailor and try again.')));
    } finally {
      store?.close();
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(children: [
        OutlinedButton.icon(
            onPressed: () => open(context),
            icon: const Icon(Icons.computer_outlined),
            label: const Tr('Open local shop')),
        if (Platform.isWindows)
          TextButton.icon(
              onPressed: () => open(context, recover: true),
              icon: const Icon(Icons.restore_rounded),
              label: const Tr('Restore backup')),
        const SizedBox(height: 6),
        Tr(_localNotice,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall)
      ]));
}
