part of 'main.dart';

const _localNotice =
    'A separate shop for this Windows account. Mobile view is optional.';

class LocalEntry extends StatelessWidget {
  final Directory? directory;
  const LocalEntry({super.key, this.directory});
  Future<void> open(BuildContext context, {bool recover = false}) async {
    LocalShop? store;
    try {
      final folder = Platform.environment['LOCALAPPDATA'];
      if (directory == null && folder == null)
        throw StateError('Missing profile');
      final dir = directory ?? Directory('$folder/Dot Academy/Dot Tailor');
      dir.createSync(recursive: true);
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
