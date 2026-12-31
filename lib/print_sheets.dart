part of 'main.dart';

String _safe(Object? value) =>
    const HtmlEscape().convert(value?.toString() ?? '');
String _pair(String name, Object? value) =>
    '<div class="pair"><span>${_safe(name)}</span><strong dir="auto">${_safe(value)}</strong></div>';

String _paper(
    String lang, String shop, String title, String date, String body) {
  return '''
<!DOCTYPE html><html lang="${_safe(lang)}" dir="${lang == 'en' ? 'ltr' : 'rtl'}">
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Dot Tailor · ${_safe(title)}</title>
<style id="paper">@page{size:A4 portrait;margin:12mm}</style>
<style>
*{box-sizing:border-box}body{font:11pt/1.5 "Segoe UI",Tahoma,sans-serif;color:#142e3c;background:#ecf1f3;margin:0;overflow-wrap:anywhere;font-variant-numeric:tabular-nums}
main,nav{max-width:210mm;margin:auto}main{margin:20px auto;background:white;padding:12mm;box-shadow:0 5px 26px #1232}
nav{position:sticky;top:0;padding:12px 20px;background:#102c3a;color:white;display:flex;align-items:center;flex-wrap:wrap;gap:12px;z-index:1}
nav strong{margin-inline-end:auto}button,select{padding:10px 16px;border:0;background:#087869;color:white;font:inherit;border-radius:8px;cursor:pointer}select{background:white;color:#142e3c}
header,.pair,footer,.ticket{display:flex;align-items:center;justify-content:space-between;gap:10px;break-inside:avoid}
header{border-bottom:2px solid #106e68;padding-bottom:10px;break-after:avoid}h1,h2{margin:0;line-height:1.35;font-size:17pt}h2{font-size:12pt;margin:14px 0 7px;break-after:avoid}
small{color:#106e68;font-weight:700;letter-spacing:1.2px;font-size:9pt}
header div:last-child{text-align:end;flex-shrink:0}header bdi{display:block;font-size:17pt;font-weight:bold;line-height:1.2}
table{border-collapse:collapse;width:100%}thead{display:table-header-group}th,td{padding:8px 5px;text-align:start;border-bottom:1px solid #aac4bf;overflow-wrap:anywhere}th{border-bottom:2px solid #164a46}tbody tr:nth-child(even){background:#eff6f5}td:first-child,td:nth-last-child(2){font-weight:bold}td:nth-last-child(-n+2){white-space:nowrap}td:nth-child(2),td:nth-child(5){max-width:34mm}tr{break-inside:avoid}
footer{border-top:1px dashed #728b90;margin-top:16px;padding-top:8px;font-size:9pt}
@media print{nav{display:none}body{background:white;color:black}main{margin:0;padding:0;max-width:none;box-shadow:none}.pair span,footer,small,.total .pair:last-child{color:black}}
</style>
<body data-size="A4"><nav><strong>${_safe(title)}</strong><bdi>A4</bdi><span>${_safe(translate(lang, 'Portrait · 100%'))}</span><button onclick="window.print()">${_safe(translate(lang, 'Print or save PDF'))}</button></nav>
<main><article class="sheet">
<header><div><small dir="ltr">● ● ● &nbsp; DOT TAILOR</small><h1>${_safe(shop)}</h1></div>
<div><b>${_safe(title)}</b><bdi dir="ltr">${_safe(date)}</bdi></div></header>
$body<footer><span>${_safe(shop)}</span><bdi dir="ltr">Dot Tailor</bdi></footer></article></main></body></html>''';
}

String _cards(
    String lang, String title, String number, String cards, bool both) {
  final size = both ? 'A4 portrait' : 'A5 landscape';
  return '''
<!doctype html><html lang="${_safe(lang)}" dir="${lang == 'en' ? 'ltr' : 'rtl'}">
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Dot Tailor · ${_safe(title)} ${_safe(number)}</title>
<style>
@page{size:$size;margin:8mm}
*{box-sizing:border-box}
body{margin:0;background:#e9eff2;color:#142e3c;font:10pt/1.3 "Segoe UI",Tahoma,sans-serif;font-variant-numeric:tabular-nums}
nav{position:sticky;top:0;z-index:1;display:flex;align-items:center;flex-wrap:wrap;gap:12px;background:#122e3e;color:white;padding:12px 4vw}
nav strong{margin-inline-end:auto}button{font:inherit;font-weight:600;color:white;background:#087869;border:none;border-radius:8px;padding:12px 18px;cursor:pointer}
aside{background:#fff3d5;color:#683c09;padding:12px;text-align:center}
main{width:210mm;margin:16px auto;background:white;padding:8mm;box-shadow:0 5px 18px #15283820}
article{width:193mm;margin:auto;overflow-wrap:anywhere}
.card{display:flow-root}
header,.pair,.ticket,.sign,footer{display:flex;align-items:center;justify-content:space-between;gap:2mm;break-inside:avoid}
header{border-bottom:1.5pt solid #16675f;padding-bottom:1.5mm;break-after:avoid}
h1,h2,p{margin:0}h1{font-size:15pt}h2{font-size:10pt;margin:1.7mm 0 1mm;break-after:avoid}
header small{font-size:8pt;letter-spacing:1px;font-weight:bold;color:#16675f}header div:last-child{text-align:end;max-width:47%}
header bdi{display:block;font-size:16pt;font-weight:700}
.facts,.grid,.design,.total{display:grid;gap:0 3mm}
.facts{grid-template-columns:repeat(4,minmax(0,1fr));border-bottom:1px solid #99abab;padding:1.5mm 0}
.facts>*{display:block;min-width:0}
.facts span,.ticket strong,.sample span,.total span{display:block;font-size:9pt;color:#405666;font-weight:400}
.ticket bdi{font-weight:bold}
.grid,.design{grid-template-columns:repeat(4,minmax(0,1fr))}
.grid .pair{padding:.75mm 0;border-bottom:1px solid #b7c5c9;line-height:1.17;font-size:9pt}
.grid strong{font-size:12pt;flex-shrink:0;max-width:55%}
.design{gap:1mm 2mm}
.sample{display:flex;gap:1.4mm;align-items:center;padding:.7mm;border:1px solid #bfcdcf;border-radius:1.5mm;font-size:9pt;line-height:1.2;break-inside:avoid}
.sample img{flex:none;width:11mm;height:8mm;object-fit:contain}
.sample b{display:block}
p{white-space:pre-wrap;orphans:2;widows:2}
.sign{gap:10mm;margin-top:2mm;font-size:9pt}
.sign div{flex:1;border-bottom:1px solid #56636c;padding-bottom:3mm}
.receipt .card{padding:5mm 3mm;font-size:12pt}
.receipt header{padding-bottom:4mm}
.receipt h1,.receipt header bdi{font-size:20pt}
.receipt .facts{grid-template-columns:repeat(2,minmax(0,1fr));gap:5mm 10mm;padding:6mm 0;border:0}
.receipt .pair{display:block}
.receipt span{font-size:10pt;margin-bottom:1mm}
.total{grid-template-columns:repeat(3,minmax(0,1fr));padding:5mm;border:1pt solid #16675f;border-radius:2mm;break-inside:avoid}
.total .pair:last-child{border-inline-start:1px solid #93aaa7;padding-inline-start:4mm;font-size:14pt}
.receipt p{margin-top:6mm;font-size:10pt}
footer{margin-top:6mm;border-top:1px solid #9daeb3;padding-top:2mm;font-size:9pt}
button:hover{background:#066458}button:focus-visible{outline:3px solid white;outline-offset:3px}
.total .pair:last-child strong{font-weight:800}
.ticket{border-inline-start:2pt solid #16675f;padding-inline-start:2mm}
.both:not(.long) .receipt::after{content:"";position:absolute;inset-inline:0;bottom:-.35mm;height:.7mm;border-inline:6mm solid #222}
.both:not(.long) .receipt{position:relative;height:140.5mm;border-bottom:1px dashed #555}
.both:not(.long) .sheet{padding-top:7mm}
.long .receipt+.sheet,.long .sheet+.sheet,body:not(.both) .sheet+.sheet{break-before:page}
.both:not(.long) .sheet:nth-child(odd){break-before:page;height:140.5mm;border-bottom:1px dashed #555}
.long .receipt+.sheet{margin-top:0}
@media screen{article{min-height:131mm}.long .receipt+.sheet{border-top:3mm solid #e9eff2;padding-top:5mm}}
@media print{body{color:black;background:white}nav,aside{display:none}main{padding:0;margin:0;box-shadow:none;width:194mm}article *{color:black!important;border-color:#777!important}}
</style>
<body class="${both ? 'both' : ''} long">
<nav><strong>${_safe(title)} · <bdi dir="ltr">${_safe(number)}</bdi></strong><bdi dir="ltr">${both ? 'A4 · 2 × A5' : 'A5'}</bdi><span>${_safe(translate(lang, both ? 'Portrait · 100%' : 'Landscape · 100%'))}</span>
<button onclick="window.print()">${_safe(translate(lang, 'Print or save PDF'))}</button></nav>
<aside hidden>${_safe(translate(lang, 'Extra pages needed. Check the preview before printing.'))}</aside>
<main>$cards</main>
<script>
function checkFit(){
 const cards=Array.from(document.querySelectorAll('.card'));
 const limit=131*96/25.4;
 for(const card of cards){
   card.style.zoom='1';
   if(card.getBoundingClientRect().height>limit) card.style.zoom='0.94';
 }
 const long=cards.some(card=>card.getBoundingClientRect().height>limit);
 document.body.classList.toggle('long',long);
 document.querySelector('aside').hidden=!long;
}
window.addEventListener('beforeprint',checkFit);
window.addEventListener('load',checkFit);
checkFit();
</script></body></html>''';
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
    String pilotOperator = '',
    required String lang,
    required String workerName,
    required String deadline,
    required bool receipt,
    bool both = false,
    required String customer,
    required String currency,
    required num paid}) async {
  String t(String key) => translate(lang, key);
  String cash(num n) => '$currency ${n.toStringAsFixed(2)}';
  final number = '#${order["number"]}';
  final stamp = DateTime.tryParse(val(order, 'created_at'))?.toLocal();
  final date = stamp?.toIso8601String().split('T').first ?? '';
  final source=order;
  final count=pieceCount(source);
  final samples=<(String,String),Future<String>>{};
  Future<String> card(bool receipt,[int piece=0]) async {
    final order=receipt?source:pieceAt(source,piece);
    final b = StringBuffer();
    final title = t(receipt ? 'Customer receipt' : 'Worker sheet')+(!receipt&&count>1?' · ${piece+1}/$count':'');
    b.write(
        '<article class="${receipt ? 'receipt' : 'sheet'}"><div class="card"><header><div><small dir="ltr">● ● ● &nbsp; DOT TAILOR</small><h1>${_safe(shopName)}</h1></div><div><b>${_safe(title)}</b><bdi dir="ltr">${_safe(number)}</bdi></div></header><div class="facts">');
    if (date.isNotEmpty) b.write(_pair(t('Order date'), date));
    b.write(_pair(
        t('Garment'), '${t(val(order, "garment"))} × ${!receipt&&count>1?1:order["quantity"]}'));
    if ((!receipt || count==1)&&val(order, 'colour').isNotEmpty)
      b.write(_pair(t('Fabric colour'), val(order, 'colour')));
    if (receipt) {
      final total = money(order['price']);
      b.write(_pair(t('Customer'), customer));
      b.write(_pair(t('Collection date'), val(order, 'due_date')));
      b.write('</div><div class="total">');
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
      b.write('</div>');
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
            '<div class="sample">${await samples.putIfAbsent((field.key,choice),()=>_sample(field.key,choice))}<div><span>${_safe(field.labels[index])}</span><b>${_safe(field.choices[choice]![index])}</b></div></div>');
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
    if (receipt)
      b.write(
          '<footer><b>${_safe(shopName)}${fixedPilot ? ' · ${_safe(pilotOperator)}' : ''}</b><bdi dir="ltr">Dot Tailor ${_safe(number)}</bdi></footer>');
    b.write('</div></article>');
    return b.toString();
  }

  final output=StringBuffer();
  if(both||receipt)output.write(await card(true));
  if(both||!receipt){
    for(var i=0;i<count;i++){output.write(await card(false,i));}
  }
  final cards=output.toString();
  return _cards(
      lang,
      t(both
          ? 'Print both'
          : receipt
              ? 'Customer receipt'
              : 'Worker sheet'),
      number,
      cards,
      both);
}

String workListHtml(String lang, String shop, String date, List<RowData> orders,
    RowData? Function(RowData) jobFor, String Function(RowData) employeeName) {
  final b = StringBuffer('<table><thead><tr>');
  for (final key in [
    'Order',
    'Garment',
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
      translate(lang, val(o, 'garment')),
      o['quantity'],
      translate(lang, deskStage(o, j)),
      o['employee_id'] == null
          ? translate(lang, 'Unassigned')
          : employeeName(o),
      o['employee_id'] == null || j == null || j['employee_id'] == null
          ? '—'
          : j['due_date'],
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
