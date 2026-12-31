part of 'main.dart';

const _localNotice = offlineEdition
    ? 'No account or internet needed. Records stay on this PC. Save a backup to a separate drive.'
    : 'A separate shop for this Windows account. Mobile view is optional.';

class OfflineWelcome extends StatelessWidget {
  final Directory? directory;
  const OfflineWelcome({super.key, this.directory});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final entry = LocalEntry(directory: directory);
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
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const ColoredBox(
                                    color: dotNavy,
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
                                          Icon(Icons.computer_outlined,
                                              color: colors.primary, size: 32),
                                          const SizedBox(height: 10),
                                          Tr('Offline edition',
                                              textAlign: TextAlign.center,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleLarge),
                                          const SizedBox(height: 10),
                                          const Tr(_localNotice,
                                              textAlign: TextAlign.center),
                                          const SizedBox(height: 24),
                                          FilledButton.icon(
                                              onPressed: () =>
                                                  entry.open(context),
                                              icon: const Icon(
                                                  Icons.storefront_outlined),
                                              label:
                                                  const Tr('Open local shop')),
                                          const SizedBox(height: 10),
                                          OutlinedButton.icon(
                                              onPressed: () => entry
                                                  .open(context, recover: true),
                                              icon: const Icon(Icons.restore),
                                              label:
                                                  const Tr('Restore backup')),
                                          TextButton.icon(
                                              onPressed: () => entry
                                                  .open(context, setup: true),
                                              icon: const Icon(
                                                  Icons.lock_outline),
                                              label: const Tr('Shop password')),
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
  Future<void> open(BuildContext context,
      {bool recover = false, bool setup = false}) async {
    LocalShop? store;
    try {
      final folder = Platform.environment['LOCALAPPDATA'];
      if (directory == null && folder == null)
        throw StateError('Missing profile');
      final dir = directory ??
          Directory(
              '$folder/Dot Academy/${offlineEdition ? 'Dot Tailor Offline' : 'Dot Tailor'}');
      dir.createSync(recursive: true);
      if (offlineEdition || setup) {
        if (!await ShopLock(dir).prompt(context, setup: setup) ||
            !context.mounted) return;
        if (setup) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Tr('Password saved')));
          return;
        }
      }
      final db = store = LocalShop('${dir.path}/shop.sqlite');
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
