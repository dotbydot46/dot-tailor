part of 'main.dart';

String _safe(Object? value) =>
    const HtmlEscape().convert(value?.toString() ?? '');
String _pair(String name, Object? value) =>
    '<div class="pair"><span>${_safe(name)}</span><strong dir="auto">${_safe(value)}</strong></div>';

String _paper(String lang, String shop, String title, String date, String body,
    {bool small = false, String number = ''}) {
  final isOrder = number.isNotEmpty;
  final format = small
      ? '<select aria-label="A4 / A5" dir="ltr" onchange="document.getElementById(\'paper\').textContent=\'@page{size:\'+this.value+\' portrait;margin:12mm}\';document.body.dataset.size=this.value"><option>A4</option><option>A5</option></select>'
      : '<bdi>A4</bdi>';
  return '''
<!DOCTYPE html><html lang="${_safe(lang)}" dir="${lang == 'en' ? 'ltr' : 'rtl'}">
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Dot Tailor · ${_safe(title)} ${_safe(number)}</title>
<style id="paper">@page{size:A4 portrait;margin:12mm}</style>
<style>
*{box-sizing:border-box}body{font:11pt/1.5 "Segoe UI",Tahoma,sans-serif;color:#142e3c;background:#ecf1f3;margin:0;overflow-wrap:anywhere;font-variant-numeric:tabular-nums}
main,nav{max-width:210mm;margin:auto}main{margin:20px auto;background:white;padding:12mm;box-shadow:0 5px 26px #1232}
body[data-size=A5] main{max-width:148mm}nav{position:sticky;top:0;padding:12px 20px;background:#102c3a;color:white;display:flex;align-items:center;flex-wrap:wrap;gap:12px;z-index:1}
nav strong{margin-inline-end:auto}button,select{padding:10px 16px;border:0;background:#087869;color:white;font:inherit;border-radius:8px;cursor:pointer}select{background:white;color:#142e3c}
header,.pair,footer,.ticket{display:flex;align-items:center;justify-content:space-between;gap:10px;break-inside:avoid}
header{border-bottom:2px solid #106e68;padding-bottom:10px;break-after:avoid}h1,h2{margin:0;line-height:1.35;font-size:17pt}h2{font-size:12pt;margin:14px 0 7px;break-after:avoid}
small{color:#106e68;font-weight:700;letter-spacing:1.2px;font-size:9pt}
header div:last-child{text-align:end;flex-shrink:0}header bdi{display:block;font-size:17pt;font-weight:bold;line-height:1.2}
.ticket{padding:12px 0;border-bottom:1px solid #95aaa8}.ticket bdi{font-weight:700;font-size:13pt}
.pair{border-bottom:1px solid #d1dbdb;padding:7px 0}.pair span,footer{color:#405666}
.pair strong{text-align:end;min-width:0}
.grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));column-gap:16px}
.grid .pair{padding:4px 2px;font-size:10pt;line-height:1.35}.grid strong{font-size:14pt;flex-shrink:0}
.design{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:6px}
.sample{text-align:center;border:1px solid #bdcdcd;break-inside:avoid;padding:5px;font-size:9pt;line-height:1.35;border-radius:6px}
.sample b{display:block;font-size:10pt}img{display:block;width:65px;height:auto;margin:0 auto 3px}
p{white-space:pre-wrap;margin:5px 0;orphans:3;widows:3}
.total{border:2px solid #106e68;padding:6px 12px;margin-top:14px;break-inside:avoid;border-radius:8px}
.total .pair:last-child{border-bottom:0;font-size:14pt;font-weight:bold;color:#065e56}
.sign{display:flex;gap:24px;margin-top:24px;break-inside:avoid}.sign div{flex:1;border-bottom:1px solid #556e79;padding-bottom:20px;font-size:10pt}
table{border-collapse:collapse;width:100%}th,td{padding:7px;text-align:start;border-bottom:1px solid #aac4bf}tr{break-inside:avoid}
footer{border-top:1px dashed #728b90;margin-top:16px;padding-top:8px;font-size:9pt}
.receipt{max-width:124mm;margin:auto}.receipt .pair{padding:9px 0}.receipt footer{margin-top:22px}
@media screen and (max-width:610px){main{padding:16px}.grid,.design{grid-template-columns:repeat(2,minmax(0,1fr))}header div:last-child{flex-shrink:1}}
@media print{nav{display:none}body{background:white;color:black}main,body[data-size=A5] main{margin:0;padding:0;max-width:none;box-shadow:none}.pair span,footer,small,.total .pair:last-child{color:black}}
</style>
<body data-size="A4"><nav><strong>${_safe(title)}</strong>$format<button onclick="window.print()">${_safe(translate(lang, 'Print or save PDF'))}</button></nav>
<main><article class="${small ? 'receipt' : 'sheet'}">
<header><div><small dir="ltr">● ● ● &nbsp; DOT TAILOR</small><h1>${_safe(shop)}</h1></div>
<div><b>${_safe(title)}</b>${isOrder ? '<bdi dir="ltr">${_safe(number)}</bdi>' : '<bdi dir="ltr">${_safe(date)}</bdi>'}</div></header>
$body<footer><span>${_safe(shop)}</span><bdi dir="ltr">Dot Tailor ${_safe(number)}</bdi></footer></article></main></body></html>''';
}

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
  final number = '#${order["number"]}';
  final stamp = DateTime.tryParse(val(order, 'created_at'))?.toLocal();
  final date = stamp?.toIso8601String().split('T').first ?? '';
  if (date.isNotEmpty) b.write(_pair(t('Order date'), date));
  b.write(_pair(
      t('Garment'), '${t(val(order, "garment"))} × ${order["quantity"]}'));
  if (receipt) {
    final total = money(order['price']);
    b.write(_pair(t('Customer'), customer));
    b.write(_pair(t('Collection date'), val(order, 'due_date')));
    b.write('<div class="total">');
    b.write(_pair(t('Total price'), cash(total)));
    b.write(_pair(t('Paid'), cash(paid)));
    final cents = (total * 100).round() - (paid * 100).round();
    b.write(_pair(
        t(cents == 0
            ? 'Paid in full'
            : cents < 0
                ? 'Credit'
                : 'Balance'),
        cash(cents.abs() / 100)));
    b.write(
        '</div><p>${_safe(t("Please bring this receipt when collecting your order."))}</p>');
  } else {
    b.write(_pair(t('Employee'),
        order['employee_id'] == null ? t('Unassigned') : workerName));
    if (deadline.isNotEmpty && order['employee_id'] != null)
      b.write(
          '<div class="ticket"><strong>${_safe(t("Worker deadline"))}</strong><bdi dir="ltr">${_safe(deadline)}</bdi></div>');
    final raw = order['snapshot'];
    final unit = raw is Map ? raw['unit']?.toString() ?? '' : '';
    final values = raw is Map ? raw['values'] : null;
    b.write(
        '<h2>${_safe(t("Measurements"))}${unit.isEmpty ? '' : ' · ${_safe(t(unit))}'}</h2>');
    if (values is Map && values.isNotEmpty) {
      b.write('<div class="grid">');
      final keys = {
        for (final f in tailorFields)
          if (values.containsKey(f.first)) f.first,
        ...values.keys
      };
      for (final key in keys) {
        b.write(_pair(measurementLabel(lang, key.toString()),
            productionMeasure(values[key], unit)));
      }
      b.write('</div>');
    } else {
      b.write(_safe(t('No measurements')));
    }
    final style = StyleNote.decode(val(order, 'notes'));
    final index = styleLanguage(lang);
    final sketches = StringBuffer();
    for (final field in styleFields) {
      final choice = style.preferences[field.key];
      if (choice == null ||
          field.key == 'card_pattern' ||
          !field.choices.containsKey(choice)) continue;
      sketches.write(
          '<div class="sample">${await _sample(field.key, choice)}${_safe(field.labels[index])}<br><b>${_safe(field.choices[choice]![index])}</b></div>');
    }
    if (sketches.isNotEmpty)
      b.write(
          '<h2>${_safe(t("Selected designs"))}</h2><div class="design">$sketches</div>');
    if (style.notes.trim().isNotEmpty)
      b.write(
          '<h2>${_safe(t("Instructions"))}</h2><p>${_safe(style.notes)}</p>');
    b.write(
        '<div class="sign"><div>${_safe(t("Returned on"))}</div><div>${_safe(t("Checked by"))}</div></div>');
  }
  return _paper(lang, shopName,
      t(receipt ? 'Customer receipt' : 'Worker sheet'), date, b.toString(),
      small: receipt, number: number);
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
