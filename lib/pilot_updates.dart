import 'dart:convert';
import 'dart:io';

const installedPilot = '0.8.13';
const _repo = 'dotbydot46/dot-tailor';
const _branch = 'feature/windows-pilot-p01';

bool newerPilot(String version) {
  final parts = version.split('.');
  final current = installedPilot.split('.');
  if (parts.length != 3) return false;
  for (var i = 0; i < 3; i++) {
    final delta = int.parse(parts[i]) - int.parse(current[i]);
    if (delta != 0) return delta > 0;
  }
  return false;
}

typedef PilotBuild = ({String version, Uri url});
PilotBuild? selectPilot(List<dynamic> artifacts, int run) {
  final pattern = RegExp(r'^Dot-Tailor-P01-Windows-(\d{1,5}\.\d{1,5}\.\d{1,5})$');
  for (final a in artifacts) {
    final version = pattern.firstMatch(a['name'] as String)?.group(1);
    final id = a['id'];
    if (a['expired'] == false && version != null && id is int &&
        newerPilot(version)) {
      return (version:version, url:Uri.https('github.com',
          '/$_repo/actions/runs/$run/artifacts/$id'));
    }
  }
  return null;
}

// Only contact GitHub on request. Never send profile data or launch a binary.
Future<PilotBuild?> checkPilot() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  Future<Map> get(String path) async {
    final request = await client.getUrl(Uri.parse('https://api.github.com/repos/$_repo/actions/$path'));
    request.followRedirects = false;
    request.headers.set('User-Agent','Dot-Tailor-P01');
    final response = await request.close();
    if (response.statusCode != 200) throw const HttpException('Update check failed');
    return jsonDecode(await utf8.decoder.bind(response).join()) as Map;
  }
  try {
    final data = await get('workflows/windows.yml/runs?branch=${Uri.encodeQueryComponent(_branch)}&status=success&per_page=1');
    final run = data['workflow_runs'].first['id'] as int;
    final result = await get('runs/$run/artifacts');
    return selectPilot(result['artifacts'] as List, run);
  } finally {
    client.close(force:true);
  }
}
