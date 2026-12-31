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

  PilotBuild? available;
  String updateStatus = '';
  Future<void> update() async {
    final build = available;
    try {
      if (build == null) {
        available = await checkPilot().timeout(const Duration(seconds: 20));
        updateStatus = available == null ? 'No newer build found' : 'Update available';
      } else {
        await vault.beforeUpdate();
        if (!mounted) return;
        final explorer = '${Platform.environment['SystemRoot']}\\explorer.exe';
        await Process.start(explorer, [build.url.toString()], mode: ProcessStartMode.detached);
        updateStatus = 'Backup verified. Close Dot Tailor before installing.';
      }
    } catch (_) {
      updateStatus = build == null ? 'Cannot check for updates. Try again online.' : 'Update stopped. Check backup and browser.';
    }
  }

  Widget updateCard() => Card(child: Padding(
    padding: const EdgeInsets.all(20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.system_update_alt), const SizedBox(width: 12),
        Expanded(child: Text('Dot Tailor P01  ·  v$installedPilot',
          style: Theme.of(context).textTheme.titleMedium)),
      ]),
      const SizedBox(height: 10),
      const Tr('Install over the current version using the same Windows account.'),
      if (updateStatus.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8),
        child: Text([tr(context, updateStatus), if (available != null) 'v${available!.version}'].join('  '))),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: working ? null : () => run(update),
        icon: Icon(available == null ? Icons.refresh : Icons.open_in_new),
        label: Tr(available == null ? 'Check for updates' : 'Back up and open download')),
    ])));

  Future<void> preview(File file, [String? key]) async {
    final envelope = await vault.verify(file, key);
    final linked = vault.db.list('monitor').firstOrNull?['owner'] != null;
    final canRestore = !vault.db.hybrid && !linked;
    final data = envelope['data'];
    if (!mounted) return;
    final accepted = await stableDialog<bool>(
        context,
        (ctx) => AlertDialog(
                title: const Tr('Recovery test passed'),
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
                      if (envelope['pendingCount'] != null) ...[
                        Text(
                            "${tr(ctx, 'Pending sync')} · ${envelope['pendingCount']}"),
                        const Tr(
                            'Recovered records stay local. They will not sync automatically.')
                      ],
                      if (linked)
                        const Tr(
                            'Stop sharing and wait for This PC only before restoring.'),
                      if (vault.db.hybrid)
                        const Tr(
                            'Restore a copy in the separate local shop to protect cloud records.'),
                      const Tr('Your shop has not changed.'),
                    ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Tr('Close')),
                  if (canRestore)
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Tr('Restore backup'))
                ]));
    if (accepted != true || !mounted) return;
    final confirm = await stableDialog<bool>(
        context,
        (ctx) => AlertDialog(
                title: const Tr('Restore backup'),
                scrollable: true,
                content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          "${data['shop'].single['name']} · ${stamp(DateTime.parse(envelope['time']))}"),
                      const SizedBox(height: 12),
                      if (vault.db.shop != null) ...[
                        Text(val(vault.db.shop!, 'name'),
                            style: Theme.of(ctx).textTheme.titleMedium),
                        const Tr(
                            'This replaces all local records. A safety copy will be saved first. Reopen the shop afterwards.')
                      ] else
                        const Tr('Restore as a local shop on this PC?')
                    ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Tr('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Tr('Restore backup'))
                ]));
    if (confirm != true || !mounted) return;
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

  Future<void> exportBackup() async {
    final path = TextEditingController();
    try {
      final drives = backupDrives();
      final selected = await stableDialog<bool>(
          context,
          (ctx) => AlertDialog(
                  title: const Tr('Save to USB or folder'),
                  scrollable: true,
                  content: SizedBox(
                      width: 440,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Tr(
                                'Select a drive or paste an existing folder path. Keep the recovery key separately.'),
                            const SizedBox(height: 14),
                            Wrap(spacing: 8, runSpacing: 6, children: [
                              for (final drive in drives)
                                OutlinedButton.icon(
                                    onPressed: () => path.text = drive,
                                    icon: const Icon(Icons.storage_outlined),
                                    label: Text(drive,
                                        textDirection: TextDirection.ltr))
                            ]),
                            const SizedBox(height: 14),
                            TextField(
                                controller: path,
                                textDirection: TextDirection.ltr,
                                decoration: const InputDecoration(
                                    label: Tr('Destination folder')))
                          ])),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Tr('Cancel')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Tr('Save'))
                  ]));
      if (selected != true || !mounted) return;
      final folder = path.text.trim().replaceAll('"', '');
      if (folder.isEmpty || !Directory(folder).isAbsolute)
        throw const FormatException();
      final output = await vault.exportTo(Directory(folder));
      note = 'Backup verified';
      if (mounted)
        await stableDialog<void>(
            context,
            (ctx) => AlertDialog(
                    title: const Tr('Backup verified'),
                    scrollable: true,
                    content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText(output.absolute.path,
                              textDirection: TextDirection.ltr),
                          const SizedBox(height: 12),
                          const Tr(
                              'Store this key separately in a safe place. Anyone with the file and key can read all shop records.')
                        ]),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Tr('Close'))
                    ]));
    } finally {
      path.dispose();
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
    final configured = vault.db.shop != null;
    final pending = vault.db.hybrid ? vault.db.pending.length : 0;
    return PopScope(
        canPop: !working,
        child: Scaffold(
            appBar: AppBar(title: const Tr(fixedPilot ? 'Updates & Backup' : 'Backup & recovery')),
            body: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child:
                        ListView(padding: const EdgeInsets.all(20), children: [
                      if (fixedPilot && configured) updateCard(),
                      if (configured)
                        Card(
                            color: colors.primaryContainer,
                            child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.shield_outlined,
                                          size: 32),
                                      const SizedBox(height: 12),
                                      Tr('Encrypted local backups',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge
                                              ?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: colors
                                                      .onPrimaryContainer)),
                                      const SizedBox(height: 6),
                                      const Tr(
                                          'On opening and every 15 minutes after changes while the shop is open.'),
                                      if (vault.last != null)
                                        Text(
                                            '${tr(context, "Last verified")}  ${stamp(vault.last!)}'),
                                      if (vault.lastExport != null)
                                        Text(
                                            '${tr(context, "Last exported copy")}  ${stamp(vault.lastExport!)}'),
                                      if (vault.db.hybrid)
                                        Text(
                                            "${tr(context, 'Pending sync')} · $pending"),
                                      if (vault.last != null &&
                                          vault.saved != vault.db.changes)
                                        const Tr('Changes since last backup'),
                                      const SizedBox(height: 14),
                                      Wrap(
                                          spacing: 10,
                                          runSpacing: 8,
                                          children: [
                                            FilledButton.icon(
                                                icon: const Icon(
                                                    Icons.save_outlined),
                                                onPressed: working
                                                    ? null
                                                    : () => run(() async {
                                                          await vault.save();
                                                          note =
                                                              'Backup verified';
                                                        }),
                                                label: const Tr('Back up now')),
                                            OutlinedButton.icon(
                                                icon: const Icon(
                                                    Icons.usb_rounded),
                                                onPressed: working
                                                    ? null
                                                    : () => run(exportBackup),
                                                label: const Tr(
                                                    'Save to USB or folder')),
                                            OutlinedButton.icon(
                                                icon: const Icon(
                                                    Icons.folder_open_outlined),
                                                onPressed: working
                                                    ? null
                                                    : () => run(() async {
                                                          vault.folder
                                                              .createSync(
                                                                  recursive:
                                                                      true);
                                                          await Process.start(
                                                              'explorer.exe',
                                                              [
                                                                vault
                                                                    .folder
                                                                    .absolute
                                                                    .path
                                                                    .replaceAll(
                                                                        '/',
                                                                        '\\')
                                                              ],
                                                              mode:
                                                                  ProcessStartMode
                                                                      .detached);
                                                        }),
                                                label: const Tr('Open folder')),
                                            OutlinedButton.icon(
                                                icon: const Icon(Icons.key),
                                                onPressed: working
                                                    ? null
                                                    : () => run(showKey),
                                                label:
                                                    const Tr('Recovery key')),
                                          ])
                                    ]))),
                      if (working && ModalRoute.of(context)?.isCurrent == true)
                        const LinearProgressIndicator(),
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
                                  'Restore a copy in the separate local shop to protect cloud records.'),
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
                                subtitle: Tr(f.path.endsWith('-upgrade.dtbackup') ? 'Before update' : f.path.endsWith('auto.dtbackup')
                                    ? 'Automatic'
                                    : f.path.endsWith('safety.dtbackup')
                                        ? 'Safety copy'
                                        : 'Manual'),
                                trailing: TextButton(
                                    onPressed: working
                                        ? null
                                        : () => run(() => preview(f)),
                                    child: const Tr('Test recovery'))))
                    ])))));
  }
}
