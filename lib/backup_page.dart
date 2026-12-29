part of 'main.dart';

class BackupPage extends StatefulWidget {
  final ShopBackup backup;
  const BackupPage(this.backup, {super.key});
  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  ShopBackup get vault => widget.backup;
  bool working = false;
  String note = '';
  String stamp(DateTime time) => time.toLocal().toString().substring(0, 16);
  Future<void> run(Future<void> Function() task) async {
    if (working) return;
    if (vault.busy) {
      setState(() => note = 'Please wait…');
      return;
    }
    setState(() {
      working = true;
      note = '';
    });
    try {
      await task();
    } catch (_) {
      note =
          'Backup operation failed. Check the file, key and available space.';
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Future<void> preview(File file, [String? key]) async {
    if (vault.db.list('monitor').firstOrNull?['owner'] != null) {
      note = 'Stop sharing and wait for This PC only before restoring.';
      return;
    }
    final envelope = await vault.read(file, key);
    final data = envelope['data'];
    if (!mounted) return;
    final accepted = await stableDialog<bool>(
        context,
        (ctx) => AlertDialog(
                title: const Tr('Restore backup'),
                scrollable: true,
                content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['shop'].single['name'],
                          style: Theme.of(context).textTheme.titleLarge),
                      Text(stamp(DateTime.parse(envelope['time'])),
                          textDirection: TextDirection.ltr),
                      const Divider(),
                      for (final entry in const {
                        'customers': 'Customers',
                        'measurements': 'Measurements',
                        'orders': 'Orders',
                        'employees': 'Team',
                        'payments': 'Payments'
                      }.entries)
                        ListTile(
                            dense: true,
                            title: Tr(entry.value),
                            trailing: Text('${data[entry.key].length}')),
                      const Tr(
                          'This replaces all local records. A safety copy will be saved first. Reopen the shop afterwards.'),
                    ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Tr('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Tr('Restore backup'))
                ]));
    if (accepted != true || !mounted) return;
    await vault.restore(envelope);
    if (mounted) Navigator.pop(context, true);
  }

  Future<void> importFile() async {
    final path = TextEditingController(), key = TextEditingController();
    try {
      final ok = await stableDialog<bool>(
          context,
          (ctx) => AlertDialog(
                  title: const Tr('Open backup file'),
                  scrollable: true,
                  content: SizedBox(
                      width: 460,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Tr(
                            'In File Explorer, right-click the backup and copy its path. Use the recovery key from the original PC.'),
                        const SizedBox(height: 16),
                        TextField(
                            controller: path,
                            textDirection: TextDirection.ltr,
                            decoration: const InputDecoration(
                                label: Text('.dtbackup'))),
                        const SizedBox(height: 12),
                        TextField(
                            controller: key,
                            obscureText: true,
                            autocorrect: false,
                            enableSuggestions: false,
                            textDirection: TextDirection.ltr,
                            decoration: InputDecoration(
                                label: const Tr('Recovery key'),
                                hintText: tr(ctx, 'Optional on this PC'))),
                      ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Tr('Cancel')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Tr('Review backup'))
                  ]));
      if (ok == true && mounted) {
        final file = File(path.text.trim().replaceAll('"', ''));
        if (!file.path.endsWith('.dtbackup')) throw const FormatException();
        await preview(file, key.text.trim().isEmpty ? null : key.text);
      }
    } finally {
      path.dispose();
      key.dispose();
    }
  }

  Future<void> showKey() async {
    final code = vault.recoveryKey;
    await stableDialog<void>(
        context,
        (ctx) => AlertDialog(
                title: const Tr('Recovery key'),
                scrollable: true,
                content: SizedBox(
                    width: 440,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Tr(
                          'Store this key separately in a safe place. Anyone with the file and key can read all shop records.'),
                      const SizedBox(height: 16),
                      SelectableText(code,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(fontFamily: 'monospace'))
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Tr('Close'))
                ]));
  }

  @override
  Widget build(BuildContext context) {
    List<File> files = [];
    try {
      files = vault.files;
    } catch (_) {
      note =
          'Backup operation failed. Check the file, key and available space.';
    }
    final colors = Theme.of(context).colorScheme;
    return PopScope(
        canPop: !working,
        child: Scaffold(
            appBar: AppBar(title: const Tr('Backup & recovery')),
            body: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child:
                        ListView(padding: const EdgeInsets.all(20), children: [
                      Card(
                          color: colors.primaryContainer,
                          child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.shield_outlined, size: 32),
                                    const SizedBox(height: 12),
                                    Tr('Encrypted local backups',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                color:
                                                    colors.onPrimaryContainer)),
                                    const SizedBox(height: 6),
                                    const Tr(
                                        'On opening and every 15 minutes after changes while the shop is open.'),
                                    if (vault.last != null)
                                      Text(
                                          '${tr(context, "Last verified")}  ${stamp(vault.last!)}'),
                                    const SizedBox(height: 14),
                                    Wrap(spacing: 10, runSpacing: 8, children: [
                                      FilledButton.icon(
                                          icon: const Icon(Icons.save_outlined),
                                          onPressed: working
                                              ? null
                                              : () => run(() async {
                                                    await vault.save();
                                                    note = 'Backup verified';
                                                  }),
                                          label: const Tr('Back up now')),
                                      OutlinedButton.icon(
                                          icon: const Icon(
                                              Icons.folder_open_outlined),
                                          onPressed: working
                                              ? null
                                              : () => run(() async {
                                                    vault.folder.createSync(
                                                        recursive: true);
                                                    await Process.start(
                                                        'explorer.exe',
                                                        [
                                                          vault.folder.absolute
                                                              .path
                                                              .replaceAll(
                                                                  '/', '\\')
                                                        ],
                                                        mode: ProcessStartMode
                                                            .detached);
                                                  }),
                                          label: const Tr('Open folder')),
                                      OutlinedButton.icon(
                                          icon: const Icon(Icons.key),
                                          onPressed: working
                                              ? null
                                              : () => run(showKey),
                                          label: const Tr('Recovery key')),
                                    ])
                                  ]))),
                      if (working) const LinearProgressIndicator(),
                      if (note.isNotEmpty || vault.failed)
                        Card(
                            child: ListTile(
                                leading: Icon(note == 'Backup verified'
                                    ? Icons.check_circle
                                    : Icons.info_outline),
                                title:
                                    Tr(note.isEmpty ? 'Backup failed' : note))),
                      const Padding(
                          padding: EdgeInsets.all(14),
                          child: Tr(
                              'Copy a backup to a separate drive. Keep the recovery key elsewhere.')),
                      Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Tr('Backup history',
                                style: Theme.of(context).textTheme.titleMedium),
                            if (vault.db.hybrid)
                              const Tr(
                                  'Restore a copy in the separate local shop to protect cloud records.')
                            else
                              TextButton.icon(
                                  icon: const Icon(Icons.file_open_outlined),
                                  onPressed:
                                      working ? null : () => run(importFile),
                                  label: const Tr('Open backup file'))
                          ]),
                      for (final f in files)
                        Card(
                            child: ListTile(
                                leading: const Icon(Icons.lock_outline),
                                title: Text(stamp(f.lastModifiedSync()),
                                    textDirection: TextDirection.ltr),
                                subtitle: Tr(f.path.endsWith('auto.dtbackup')
                                    ? 'Automatic'
                                    : f.path.endsWith('safety.dtbackup')
                                        ? 'Safety copy'
                                        : 'Manual'),
                                trailing: vault.db.hybrid
                                    ? null
                                    : TextButton(
                                        onPressed: working
                                            ? null
                                            : () => run(() => preview(f)),
                                        child: const Tr('Restore backup'))))
                    ])))));
  }
}
