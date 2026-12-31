import 'dart:convert';
import 'pilot.dart';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pointycastle/export.dart'
    show PBKDF2KeyDerivator, HMac, SHA256Digest, Pbkdf2Parameters;
import 'localisation.dart';

Uint8List deriveLockKey((String, Uint8List) input) {
  final k = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
    ..init(Pbkdf2Parameters(input.$2, 600000, 32));
  return k.process(Uint8List.fromList(utf8.encode(input.$1)));
}

class ShopLock {
  final File file;
  ShopLock(Directory dir) : file = File('${dir.path}/shop.lock');
  Pilot? identity;
  bool get enabled => fixedPilot || file.existsSync();
  Future<bool> unlockPilot(String code, String password) async {
    final account = Pilot.account(file.parent);
    final saved = account.existsSync();
    if (saved) {
      code = account.readAsStringSync();
    } else if (File('${file.parent.path}/shop.sqlite').existsSync()) {
      return false;
    }
    identity = saved ? await _authenticate(code, password) : Pilot.authenticate(code, password);
    if (identity == null) return false;
    if (!saved) {
      account.createSync(exclusive: true);
      account.writeAsStringSync(code, flush: true);
    }
    return true;
  }
  Future<Pilot?> _authenticate(String record, String password) async {
    if (!record.startsWith('p2.')) return Pilot.authenticate(record, password);
    final fields = record.split('.');
    if (fields.length != 3) return null;
    final bytes = base64Url.decode(fields.last);
    if (bytes.length != 48) return null;
    final profile = fields[1];
    final key = await compute(deriveLockKey,
        ('$profile:$password', bytes.sublist(0,16)));
    var diff = 0;
    for (var i = 0; i < 32; i++) {
      diff |= key[i] ^ bytes[i + 16];
    }
    return diff == 0 ? Pilot.fromProfile(profile) : null;
  }

  Future<void> changePilotPassword(String previous, String next) async {
    final account = Pilot.account(file.parent);
    if (!account.existsSync() || next.trim().length < 10 ||
        next.trim() != next || next == previous) throw const FormatException();
    final old = account.readAsStringSync();
    if (await _authenticate(old, previous) == null) throw const FormatException();
    final profile = old.startsWith('p2.') ? old.split('.')[1] : old.split('.').first;
    final rng = Random.secure();
    final salt = Uint8List.fromList(List.generate(16, (_) => rng.nextInt(256)));
    final key = await compute(deriveLockKey, ('$profile:$next', salt));
    final updated = 'p2.$profile.${base64UrlEncode([...salt,...key])}';
    final tmp = File('${account.path}.${rng.nextInt(1<<30)}.tmp');
    tmp.createSync(exclusive:true);
    try {
      tmp.writeAsStringSync(updated, flush:true);
      if (tmp.readAsStringSync() != updated || account.readAsStringSync() != old) {
        throw const FormatException();
      }
      tmp.renameSync(account.path);
    } finally {
      if (tmp.existsSync()) tmp.deleteSync();
    }
  }

  Future<bool> verify(String password) async {
    final record = file.readAsBytesSync();
    if (record.length != 48) return false;
    final hash =
        await compute(deriveLockKey, (password, record.sublist(0, 16)));
    var diff = 0;
    for (var i = 0; i < 32; i++) {
      diff |= hash[i] ^ record[i + 16];
    }
    return diff == 0;
  }

  Future<void> set(String password, {String? previous}) async {
    if (fixedPilot) {
      await changePilotPassword(previous ?? '', password);
      return;
    }
    if (password.trim().length < 10) throw const FormatException();
    final old = enabled ? file.readAsBytesSync() : null;
    if (old != null && (previous == null || !await verify(previous)))
      throw const FormatException();
    final rng = Random.secure();
    final salt = Uint8List.fromList(List.generate(16, (_) => rng.nextInt(256)));
    final key = await compute(deriveLockKey, (password, salt));
    final temp = File('${file.path}.new');
    temp.createSync(exclusive: true);
    try {
      temp.writeAsBytesSync([...salt, ...key], flush: true);
      if (!listEquals(old, enabled ? file.readAsBytesSync() : null))
        throw const FormatException();
      temp.renameSync(file.path);
    } finally {
      if (temp.existsSync()) temp.deleteSync();
    }
  }

  Future<bool> prompt(BuildContext context, {bool setup = false}) async {
    if (fixedPilot && setup && !Pilot.account(file.parent).existsSync()) return false;
    if (!enabled && !setup) return true;
    return await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (_) => _LockDialog(this, setup, enabled)) ??
        false;
  }
}

class _LockDialog extends StatefulWidget {
  final ShopLock lock;
  final bool setup, existing;
  const _LockDialog(this.lock, this.setup, this.existing);
  @override
  State<_LockDialog> createState() => _LockState();
}

class _LockState extends State<_LockDialog> {
  bool busy = false;
  final visible = <String>{};
  String code = '';
  String current = '', next = '', confirm = '', error = '';
  Future<void> submit() async {
    if (busy) return;
    if (widget.setup && (next.trim().length < 10 || next != confirm)) {
      setState(
          () => error = 'Use 10 or more characters and match both passwords.');
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      if (widget.setup) {
        await widget.lock.set(next, previous: current);
      } else if (!(fixedPilot ? await widget.lock.unlockPilot(code.trim(), current.trim()) : await widget.lock.verify(current))) {
        await Future<void>.delayed(const Duration(seconds: 1));
        throw const FormatException();
      }
      if (mounted) {
        setState(() => busy = false);
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted)
        setState(() {
          busy = false;
          error = 'Check your password and try again.';
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget field(String label, ValueChanged<String> changed,
            {bool last = false}) =>
        Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextField(
                textDirection: TextDirection.ltr,
                obscureText: !visible.contains(label),
                autofocus: label ==
                    (widget.existing
                        ? 'Password'
                        : 'New password (10+ characters)'),
                enableSuggestions: false,
                autocorrect: false,
                enabled: !busy,
                onChanged: changed,
                decoration: InputDecoration(
                    labelText: tr(context, label),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                        tooltip: tr(
                            context,
                            visible.contains(label)
                                ? 'Hide password'
                                : 'Show password'),
                        onPressed: busy
                            ? null
                            : () => setState(() {
                                  if (!visible.add(label))
                                    visible.remove(label);
                                }),
                        icon: Icon(visible.contains(label)
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined))),
                textInputAction:
                    last ? TextInputAction.done : TextInputAction.next,
                onSubmitted: last ? (_) => submit() : null));
    return PopScope(
        canPop: !busy,
        child: AlertDialog(
            icon: const Icon(Icons.lock_outline),
            title: Tr(widget.setup
                ? (widget.existing
                    ? 'Change shop password'
                    : 'Set shop password')
                : 'Unlock shop'),
            content: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (fixedPilot && !Pilot.account(widget.lock.file.parent).existsSync())
                TextField(
                  enabled: !busy, autocorrect: false, enableSuggestions: false,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: const {'ps':'د فعالولو کوډ', 'fa':'کد فعال‌سازی'}[LanguageScope.of(context)] ?? 'Activation code',
                    helperText: tr(context, 'Paste once'),
                    prefixIcon: const Icon(Icons.key)),
                  onChanged: (v) => code = v),
              if (widget.existing)
                field('Password', (v) => current = v, last: !widget.setup),
              if (widget.setup) ...[
                const Tr(
                    'Keep this password safe. It only locks this PC and cannot be recovered.'),
                field('New password (10+ characters)', (v) => next = v),
                field('Confirm password', (v) => confirm = v, last: true)
              ],
              if (error.isNotEmpty)
                Tr(error,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              if (busy) const LinearProgressIndicator()
            ])),
            actions: [
              TextButton(
                  onPressed: busy ? null : () => Navigator.pop(context, false),
                  child: const Tr('Cancel')),
              FilledButton(
                  onPressed: busy ? null : submit,
                  child: Tr(widget.setup ? 'Save' : 'Unlock shop'))
            ]));
  }
}
