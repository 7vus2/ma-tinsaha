
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const App());
const gold = Color(0xFFD4AF37);
const bg = Color(0xFF0B0B0D);
const cardC = Color(0xFF17171B);

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext c) => MaterialApp(
    title: 'ما تنساها', debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: bg,
      colorScheme: const ColorScheme.dark(primary: gold)),
    home: const Directionality(textDirection: TextDirection.rtl, child: Home()));
}

class Home extends StatefulWidget { const Home({super.key});
  @override State<Home> createState() => _HomeState(); }

class _HomeState extends State<Home> {
  int tab = 0;
  String? brand, model; int? year, odo;
  bool loaded = false;
  // maintenance: name -> [intervalKm, dueInKm]
  Map<String, List<int>> maint = {
    'تبديل الدهن': [5000, 1200], 'فلتر الدهن': [10000, 6200],
    'البلكات': [30000, 18000], 'البريك': [20000, 4500],
    'البطارية': [40000, 9000], 'التايرات': [50000, 22000],
    'مي الراديتر': [40000, 15000], 'فلتر الهوا': [15000, 3000],
  };
  DateTime? sanawiya, ijaza;
  List<Map<String, dynamic>> expenses = [];
  int fuelLiters = 40, fuelPrice = 450, fuelKm = 400;
  final brands = ['تويوتا','هيونداي','كيا','نيسان','شفروليه','أخرى'];
  final models = {
    'تويوتا': ['كورولا','كامري','هايلوكس','لاندكروزر','أخرى'],
    'هيونداي': ['إلنترا','سوناتا','توسان','أكسنت','أخرى'],
    'كيا': ['سيراتو','سبورتج','سورينتو','ريو','أخرى'],
    'نيسان': ['صني','ألتيما','باترول','أخرى'],
    'شفروليه': ['أوبترا','ماليبو','تاهو','أخرى'], 'أخرى': ['أخرى']};
  final stt = SpeechToText(); final tts = FlutterTts();
  bool listening = false;
  List<List<String>> chat = [['bot','هلا بيك، أنا مساعدك. اسألني عن الدهن أو الصيانة أو السنوية، أو دوس المايك واحچي.']];

  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      brand = p.getString('brand'); model = p.getString('model');
      year = p.getInt('year'); odo = p.getInt('odo');
      final m = p.getString('maint');
      if (m != null) maint = (jsonDecode(m) as Map).map((k, v) =>
          MapEntry(k, (v as List).map((e) => e as int).toList()));
      final s = p.getString('sanawiya'); if (s != null) sanawiya = DateTime.parse(s);
      final i = p.getString('ijaza'); if (i != null) ijaza = DateTime.parse(i);
      final e = p.getString('expenses');
      if (e != null) expenses = (jsonDecode(e) as List).cast<Map<String, dynamic>>();
      loaded = true;
    });
  }
  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    if (brand != null) p.setString('brand', brand!);
    if (model != null) p.setString('model', model!);
    if (year != null) p.setInt('year', year!);
    if (odo != null) p.setInt('odo', odo!);
    p.setString('maint', jsonEncode(maint));
    if (sanawiya != null) p.setString('sanawiya', sanawiya!.toIso8601String());
    if (ijaza != null) p.setString('ijaza', ijaza!.toIso8601String());
    p.setString('expenses', jsonEncode(expenses));
  }

  int get health {
    var s = 100; final o = odo ?? 0, y = year ?? 2020;
    if (o > 200000) s -= 18; else if (o > 150000) s -= 10; else if (o > 100000) s -= 5;
    if (y < 2015) s -= 15; else if (y < 2019) s -= 7;
    for (final v in maint.values) { if (v[1] < 500) s -= 6; else if (v[1] < 1500) s -= 3; }
    return s.clamp(30, 98);
  }
  String get nearest {
    final e = maint.entries.reduce((a, b) => a.value[1] < b.value[1] ? a : b);
    return '${e.key} بعد ${e.value[1]} كم';
  }
  int get totalExp => expenses.fold(0, (a, e) => a + (e['amount'] as int));

  void pick(String t, List<String> opts, void Function(String) f) {
    showModalBottomSheet(context: context, builder: (_) => Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(shrinkWrap: true, children: [
        Padding(padding: const EdgeInsets.all(16),
          child: Text(t, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
        ...opts.map((o) => ListTile(title: Text(o),
          onTap: () { f(o); _save(); Navigator.pop(context); })),
      ])));
  }
  Widget card(Widget ch) => Container(width: double.infinity,
    padding: const EdgeInsets.all(18), margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(color: cardC, borderRadius: BorderRadius.circular(20),
      border: Border.all(color: gold.withOpacity(.35))), child: ch);
  Widget bigBtn(String label, VoidCallback f) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: OutlinedButton(onPressed: f, style: OutlinedButton.styleFrom(
      foregroundColor: Colors.white, side: const BorderSide(color: gold),
      padding: const EdgeInsets.symmetric(vertical: 16)),
      child: Align(alignment: Alignment.centerRight,
        child: Text(label, style: const TextStyle(fontSize: 17)))));

  Future<void> pickDate(bool isSanawiya) async {
    final d = await showDatePicker(context: context,
      initialDate: DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now(), lastDate: DateTime(2040));
    if (d != null) { setState(() => isSanawiya ? sanawiya = d : ijaza = d); _save(); }
  }
  String daysLeft(DateTime? d) {
    if (d == null) return 'ما محدد، دوس حتى تختار التاريخ';
    final n = d.difference(DateTime.now()).inDays;
    return 'تنتهي ${d.year}/${d.month}/${d.day}، باقي $n يوم';
  }

  String answer(String q) {
    if (q.contains('دهن')) return 'تبديل الدهن بعد ${maint['تبديل الدهن']![1]} كم.';
    if (q.contains('صيانة') || q.contains('موعد')) return 'أقرب موعد عندك: $nearest.';
    if (q.contains('سنوية')) return 'السنوية ${daysLeft(sanawiya)}.';
    if (q.contains('إجازة') || q.contains('اجازة')) return 'الإجازة ${daysLeft(ijaza)}.';
    if (q.contains('صحة')) return 'صحة سيارتك $health من 100.';
    if (q.contains('مصاريف') || q.contains('صرفت')) return 'مصاريفك المسجلة $totalExp دينار.';
    if (q.contains('بنزين')) return 'استهلاكك تقريباً ${(fuelKm / fuelLiters).toStringAsFixed(1)} كم باللتر.';
    if (q.contains('ورشة') || q.contains('فيتر')) return 'افتح تبويب الورش جوّه، واختار نوع الورشة، راح أفتحلك أقربها بالخريطة.';
    return 'اسألني عن الدهن، الصيانة، السنوية، الإجازة، الصحة، المصاريف، أو البنزين.';
  }
  Future<void> ask(String q) async {
    final a = answer(q);
    setState(() => chat.addAll([['me', q], ['bot', a]]));
    await tts.setLanguage('ar'); await tts.speak(a);
  }
  Future<void> mic() async {
    if (listening) { await stt.stop(); setState(() => listening = false); return; }
    if (await stt.initialize()) {
      setState(() => listening = true);
      stt.listen(localeId: 'ar_IQ', onResult: (r) {
        if (r.finalResult) { setState(() => listening = false); ask(r.recognizedWords); }
      });
    }
  }
  Future<void> openMap(String q) async {
    final uri = Uri.parse('https://www.google.com/maps/search/${Uri.encodeComponent(q)}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget setup() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('شنو سيارتك؟', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
    const SizedBox(height: 6),
    const Text('جاوب باختيارات، بدون كتابة. تنحفظ عندك.', style: TextStyle(color: Colors.white60)),
    const SizedBox(height: 16),
    bigBtn('الشركة: ${brand ?? 'اختار'}',
      () => pick('شركة سيارتك؟', brands, (v) => setState(() { brand = v; model = null; }))),
    if (brand != null) bigBtn('الموديل: ${model ?? 'اختار'}',
      () => pick('موديلها؟', models[brand]!, (v) => setState(() => model = v))),
    if (model != null) bigBtn('السنة: ${year ?? 'اختار'}',
      () => pick('يا سنة؟', [for (var y = 2026; y >= 2008; y--) '$y'],
        (v) => setState(() => year = int.parse(v)))),
    if (year != null) bigBtn('العداد تقريباً: ${odo ?? 'اختار'}',
      () => pick('عدادها شكد تقريباً؟', ['50000','100000','150000','200000','250000','300000'],
        (v) => setState(() => odo = int.parse(v)))),
  ]);

  Widget dashboard() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('سيارتك ما تنساها', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
    const SizedBox(height: 16),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$brand $model $year', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8), Text('العداد: $odo كم'),
      const SizedBox(height: 14),
      Text('صحة السيارة: $health/100',
        style: const TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      LinearProgressIndicator(value: health / 100, color: gold,
        backgroundColor: Colors.white12, minHeight: 10),
    ])),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('أقرب موعد صيانة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6), Text(nearest, style: const TextStyle(color: gold, fontSize: 17)),
    ])),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('أوراقك', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      ListTile(contentPadding: EdgeInsets.zero, title: const Text('السنوية'),
        subtitle: Text(daysLeft(sanawiya)), trailing: const Icon(Icons.calendar_month, color: gold),
        onTap: () => pickDate(true)),
      ListTile(contentPadding: EdgeInsets.zero, title: const Text('إجازة السوق'),
        subtitle: Text(daysLeft(ijaza)), trailing: const Icon(Icons.calendar_month, color: gold),
        onTap: () => pickDate(false)),
    ])),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('مصاريفك', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6), Text('المجموع المسجل: $totalExp دينار'),
    ])),
    TextButton(onPressed: () => setState(() { brand = model = null; year = odo = null; }),
      child: const Text('غيّر سيارتي', style: TextStyle(color: gold))),
  ]);

  Widget maintenance() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('الصيانة والمواعيد', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
    const SizedBox(height: 16),
    ...maint.entries.map((e) {
      final due = e.value[1], interval = e.value[0];
      final warn = due < 1000;
      return card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(e.key, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text('بعد $due كم', style: TextStyle(color: warn ? Colors.redAccent : gold,
            fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: (1 - due / interval).clamp(0, 1),
          color: warn ? Colors.redAccent : gold, backgroundColor: Colors.white12, minHeight: 8),
        const SizedBox(height: 10),
        Row(children: [
          ElevatedButton(onPressed: () { setState(() => maint[e.key]![1] = interval); _save(); },
            style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
            child: const Text('سوّيتها')),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: () => pick('باقيلها شكد؟',
            ['500','1000','2000','3000','5000','10000','20000'],
            (v) => setState(() => maint[e.key]![1] = int.parse(v))),
            child: const Text('عدّل الباقي')),
        ]),
      ]));
    }),
  ]);

  Widget stepper(String label, int val, String unit, void Function(int) f) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text('$label: $val $unit'),
      Row(children: [
        IconButton(onPressed: () => setState(() => f(val - (val >= 1000 ? 500 : val >= 100 ? 50 : 5))),
          icon: const Icon(Icons.remove_circle_outline, color: gold)),
        IconButton(onPressed: () => setState(() => f(val + (val >= 1000 ? 500 : val >= 100 ? 50 : 5))),
          icon: const Icon(Icons.add_circle_outline, color: gold)),
      ]),
    ]);

  Widget money() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('المصاريف والبنزين', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
    const SizedBox(height: 16),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('سجّل شغلة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final e in {'بنزين':25000,'دهن':45000,'غسل':10000,'تصليح':75000,'إطارات':150000}.entries)
          ActionChip(label: Text('${e.key} ${e.value}'), onPressed: () {
            setState(() => expenses.insert(0, {'name': e.key, 'amount': e.value,
              'date': DateTime.now().toIso8601String().substring(0, 10)})); _save(); }),
      ]),
      const SizedBox(height: 12),
      Text('المجموع: $totalExp دينار', style: const TextStyle(color: gold, fontSize: 17)),
      const Divider(height: 28),
      ...expenses.take(15).map((e) => ListTile(contentPadding: EdgeInsets.zero,
        title: Text(e['name']), subtitle: Text(e['date']),
        trailing: Text('${e['amount']} دينار'))),
    ])),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('حساب البنزين', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      stepper('اللترات', fuelLiters, 'لتر', (v) => fuelLiters = v.clamp(5, 100)),
      stepper('سعر اللتر', fuelPrice, 'دينار', (v) => fuelPrice = v.clamp(100, 2000)),
      stepper('مشيت بيهن', fuelKm, 'كم', (v) => fuelKm = v.clamp(50, 1500)),
      const SizedBox(height: 8),
      Text('الاستهلاك: ${(fuelKm / fuelLiters).toStringAsFixed(1)} كم باللتر، '
           'وكلفة التفويلة ${fuelLiters * fuelPrice} دينار',
        style: const TextStyle(color: gold)),
    ])),
  ]);

  Widget workshops() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('الورش والخدمات القريبة', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
    const SizedBox(height: 6),
    const Text('اختار النوع، وأفتحلك أقربها على الخريطة.', style: TextStyle(color: Colors.white60)),
    const SizedBox(height: 16),
    for (final w in [
      ['ورشة تصليح سيارات', Icons.build], ['تبديل دهن', Icons.oil_barrel],
      ['بنچرجي وإطارات', Icons.tire_repair], ['كهربائي سيارات', Icons.electric_bolt],
      ['محطة بنزين', Icons.local_gas_station], ['غسل سيارات', Icons.local_car_wash],
      ['قطع غيار سيارات', Icons.settings], ['سحب سيارات ونش', Icons.local_shipping],
    ]) card(ListTile(contentPadding: EdgeInsets.zero,
        leading: Icon(w[1] as IconData, color: gold, size: 30),
        title: Text(w[0] as String, style: const TextStyle(fontSize: 17)),
        trailing: const Icon(Icons.map, color: gold),
        onTap: () => openMap('${w[0]} قريب مني'))),
  ]);

  Widget assistant() => Column(children: [
    Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
      for (final m in chat) Align(
        alignment: m[0] == 'me' ? Alignment.centerLeft : Alignment.centerRight,
        child: Container(margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          constraints: const BoxConstraints(maxWidth: 300),
          decoration: BoxDecoration(
            color: m[0] == 'me' ? gold : cardC, borderRadius: BorderRadius.circular(18)),
          child: Text(m[1], style: TextStyle(
            color: m[0] == 'me' ? Colors.black : Colors.white, fontSize: 16)))),
    ])),
    Padding(padding: const EdgeInsets.all(12), child: Wrap(spacing: 8, runSpacing: 8, children: [
      for (final q in ['شوكت الدهن؟','أقرب صيانة؟','السنوية شوكت تنتهي؟','صحة سيارتي؟','شكد صرفت؟'])
        ActionChip(label: Text(q), onPressed: () => ask(q)),
    ])),
    Padding(padding: const EdgeInsets.only(bottom: 20), child: FloatingActionButton.large(
      onPressed: mic, backgroundColor: listening ? Colors.redAccent : gold,
      child: Icon(listening ? Icons.stop : Icons.mic, color: Colors.black, size: 36))),
  ]);

  @override
  Widget build(BuildContext c) {
    if (!loaded) return const Scaffold(body: Center(child: CircularProgressIndicator(color: gold)));
    final setupDone = brand != null && model != null && year != null && odo != null;
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent,
        title: const Text('ما تنساها', style: TextStyle(color: gold, fontWeight: FontWeight.bold))),
      body: !setupDone ? setup()
        : [dashboard(), maintenance(), money(), workshops(), assistant()][tab],
      bottomNavigationBar: setupDone ? NavigationBar(
        backgroundColor: cardC, selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.build), label: 'صيانة'),
          NavigationDestination(icon: Icon(Icons.payments), label: 'مصاريف'),
          NavigationDestination(icon: Icon(Icons.map), label: 'ورش'),
          NavigationDestination(icon: Icon(Icons.mic), label: 'المساعد'),
        ]) : null,
    );
  }
}
