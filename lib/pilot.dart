import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:pointycastle/digests/sha256.dart';

const fixedPilot = bool.fromEnvironment('DOT_FIXED_PILOT');

class Pilot {
  final String shop, operatorName;
  const Pilot._(this.shop, this.operatorName);

  static File account(Directory dir) => File('${dir.path}/pilot.account');

  // The distributed build contains neither the activation text nor the
  // generated high-entropy passcode. Bind them to each other on every open.
  static Pilot? authenticate(String activation, String password) {
    final parts = activation.split('.');
    if (parts.length != 2 || activation.length > 512 ||
        password.length < 12 || password.length > 128) return null;
    final code = parts.first;
    final expected = base64Url.decode(parts.last);
    if (expected.length != 32) return null;
    final digest = SHA256Digest().process(
        Uint8List.fromList(utf8.encode('$code:$password')));
    var diff = 0;
    for (var i = 0; i < digest.length; i++) {
      diff |= digest[i] ^ expected[i];
    }
    if (diff != 0) return null;
    return fromProfile(code);
  }

  static Pilot fromProfile(String code) {
    final data = jsonDecode(utf8.decode(base64Url.decode(code))) as List;
    return Pilot._(data[0] as String, data[1] as String);
  }

  void check(Map<String, dynamic> row) {
    if (row['name'] != shop || row['operator'] != operatorName ||
        row['id'] != 'local') {
      throw const FormatException('Different pilot identity');
    }
  }
}
