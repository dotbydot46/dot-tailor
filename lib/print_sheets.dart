part of 'main.dart';

String _safe(Object? value) =>
    const HtmlEscape().convert(value?.toString() ?? '');
String _pair(String name, Object? value) =>
    '<div class="pair"><span>${_safe(name)}</span><strong dir="auto">${_safe(value)}</strong></div>';

String _paper(String lang, String shop, String title, String date, String body,
        {bool small = false}) =>
    '''
<!DOCTYPE html><html lang="${_safe(lang)}" dir="${lang == 'en' ? 'ltr' : 'rtl'}">
<meta charset="utf-8"><title>Dot Tailor · ${_safe(title)}</title>
<style>
@page{size:${small ? 'A5' : 'A4'} portrait;margin:10mm}
*{box-sizing:border-box}body{font:11pt/1.5 "Segoe UI",Tahoma,sans-serif;color:#172d3c;background:#e7eeee;margin:0;overflow-wrap:anywhere}
main,nav{max-width:${small ? '148' : '210'}mm;margin:18px auto;background:white;padding:10mm}
nav{padding:12px;text-align:center;background:none}button{padding:12px 24px;border:0;background:#106e68;color:white;font:inherit;border-radius:8px;cursor:pointer}
header,.pair{display:flex;align-items:center;justify-content:space-between;gap:8px}
header{border-bottom:2px solid #106e68;padding-bottom:8px}h1,h2{margin:0;font-size:17pt}h2{font-size:13pt;margin:12px 0 6px}small{color:#106e68;font-weight:bold}
.pair{border-bottom:1px solid #cedad8;padding:5px 0;break-inside:avoid}
.grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));column-gap:18px}
.design{display:flex;flex-wrap:wrap;gap:6px}.sample{width:23%;text-align:center;border:1px solid #cfdadb;break-inside:avoid;padding:4px;font-size:10pt}
img{display:block;width:64px;margin:auto}p{white-space:pre-wrap}table{border-collapse:collapse;width:100%}th,td{padding:7px;text-align:start;border-bottom:1px solid #aac4bf}tr{break-inside:avoid}
footer{border-top:1px solid #106e68;margin-top:20px;padding:8px 0;font-size:9pt}
@media print{nav{display:none}body{background:white;color:black}main{margin:0;padding:0;max-width:none}}
</style>
<nav><button onclick="window.print()">${_safe(translate(lang, 'Print or save PDF'))}</button></nav>
<main><header><div><small dir="ltr">DOT TAILOR</small><h1>${_safe(shop)}</h1></div><div><b>${_safe(title)}</b><br><bdi>${_safe(date)}</bdi></div></header>
$body<footer>${_safe(shop)} · Dot Tailor</footer></main></html>''';

Future<String> _sample(String key, String choice) async {
  final recorder = ui.PictureRecorder();
  StyleSketch(key, choice, const Color(0xff142f41))
      .paint(Canvas(recorder), const Size(240, 168));
  final picture = recorder.endRecording();
  final image = await picture.toImage(240, 168);
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes == null
        ? ''
        : '<img alt="" src="data:image/png;base64,${base64Encode(bytes.buffer.asUint8List())}">';
  } finally {
    image.dispose();
    picture.dispose();
  }
}

Future<String> orderPrintHtml(
    {required RowData order,
    required String shopName,
    required String lang,
    required String workerName,
    required String deadline,
    required bool receipt,
    required String customer,
    required String currency,
    required num paid}) async {
  String t(String key) => translate(lang, key);
  String cash(num n) => '$currency ${n.toStringAsFixed(2)}';
  final b = StringBuffer();
  b.write(_pair(t('Order'), '#${order["number"]}'));
  b.write(_pair(
      t('Garment'), '${t(val(order, "garment"))} × ${order["quantity"]}'));
  if (receipt) {
    final total = money(order['price']);
    b.write(_pair(t('Customer'), customer));
    b.write(_pair(t('Collection date'), val(order, 'due_date')));
    b.write(_pair(t('Total price'), cash(total)));
    b.write(_pair(t('Paid'), cash(paid)));
    b.write(_pair(t('Balance'), cash(total - paid)));
  } else {
    b.write(_pair(t('Employee'), t(workerName)));
    if (deadline.isNotEmpty && order['employee_id'] != null)
      b.write(_pair(t('Worker deadline'), deadline));
    final raw = order['snapshot'];
    final unit = raw is Map ? raw['unit']?.toString() ?? '' : '';
    final values = raw is Map ? raw['values'] : null;
    b.write('<h2>${_safe(t("Measurements"))} · ${_safe(t(unit))}</h2>');
    if (values is Map && values.isNotEmpty) {
      b.write('<div class="grid">');
      for (final e in values.entries) {
        b.write(_pair(measurementLabel(lang, e.key.toString()),
            productionMeasure(e.value, unit)));
      }
      b.write('</div>');
    } else {
      b.write(_safe(t('No measurements')));
    }
    final style = StyleNote.decode(val(order, 'notes'));
    final index = styleLanguage(lang);
    b.write('<div class="design">');
    for (final field in styleFields) {
      final choice = style.preferences[field.key];
      if (choice == null ||
          field.key == 'card_pattern' ||
          !field.choices.containsKey(choice)) continue;
      b.write(
          '<div class="sample">${await _sample(field.key, choice)}${_safe(field.labels[index])}<br><b>${_safe(field.choices[choice]![index])}</b></div>');
    }
    b.write('</div>');
    if (style.notes.trim().isNotEmpty)
      b.write(
          '<h2>${_safe(t("Instructions"))}</h2><p>${_safe(style.notes)}</p>');
  }
  return _paper(
      lang,
      shopName,
      t(receipt ? 'Customer receipt' : 'Worker sheet'),
      val(order, 'created_at').split('T').first,
      b.toString(),
      small: receipt);
}

String workListHtml(String lang, String shop, String date, List<RowData> orders,
    RowData? Function(RowData) jobFor, String Function(RowData) employeeName) {
  final b = StringBuffer('<table><thead><tr>');
  for (final key in [
    'Order',
    'Quantity',
    'Status',
    'Employee',
    'Worker deadline',
    'Collection date'
  ]) {
    b.write('<th>${_safe(translate(lang, key))}</th>');
  }
  b.write('</tr></thead><tbody>');
  for (final o in orders) {
    final j = jobFor(o);
    b.write('<tr>');
    for (final v in [
      o['number'],
      o['quantity'],
      translate(lang, deskStage(o, j)),
      o['employee_id'] == null ? '—' : employeeName(o),
      j == null || j['employee_id'] == null ? '—' : j['due_date'],
      o['due_date']
    ]) {
      b.write('<td><bdi>${_safe(v)}</bdi></td>');
    }
    b.write('</tr>');
  }
  b.write('</tbody></table>');
  return _paper(
      lang, shop, translate(lang, 'Daily work list'), date, b.toString());
}

// One local preview, no persistent HTML file or external resources.
Future<void> openPrintPreview(String html) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final path = '/${const Uuid().v4()}';
  final host = '127.0.0.1:${server.port}';
  var consumed = false;
  final timer =
      Timer(const Duration(seconds: 45), () => server.close(force: true));
  server.listen((request) async {
    final response = request.response;
    if (consumed ||
        request.method != 'GET' ||
        request.headers.value('host') != host ||
        request.uri.path != path) {
      response.statusCode = 404;
      await response.close();
      return;
    }
    consumed = true;
    response.headers
      ..contentType = ContentType.html
      ..set('Cache-Control', 'no-store')
      ..set('Referrer-Policy', 'no-referrer')
      ..set('Content-Security-Policy',
          "default-src 'none'; style-src 'unsafe-inline'; img-src data:; script-src 'unsafe-inline'; frame-ancestors 'none'");
    try {
      response.write(html);
      await response.close();
    } finally {
      timer.cancel();
      await server.close(force: true);
    }
  });
  try {
    final result = await Process.run(
        'rundll32.exe', ['url.dll,FileProtocolHandler', 'http://$host$path']);
    if (result.exitCode != 0) throw StateError('Print preview');
  } catch (_) {
    timer.cancel();
    await server.close(force: true);
    rethrow;
  }
}
