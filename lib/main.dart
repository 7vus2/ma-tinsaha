
import 'package:flutter/material.dart';

void main() => runApp(const MaTinsahaApp());

class MaTinsahaApp extends StatelessWidget {
  const MaTinsahaApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ما تنساها',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0B0D),
        colorScheme: const ColorScheme.dark(primary: Color(0xFFD4AF37)),
      ),
      home: const Directionality(textDirection: TextDirection.rtl, child: HomePage()),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String brand = 'تويوتا';
  String model = 'كورولا';
  int year = 2018;
  int odometer = 150000;
  int oilDueInKm = 1200;
  int expenses = 0;
  final brands = ['تويوتا','هيونداي','كيا','نيسان','أخرى'];
  final models = ['كورولا','إلنترا','سيراتو','سبورتج','توسان','أخرى'];

  int get health {
    var s = 100;
    if (odometer > 200000) s -= 18; else if (odometer > 150000) s -= 10;
    if (year < 2015) s -= 15; else if (year < 2019) s -= 7;
    if (oilDueInKm < 500) s -= 12;
    return s.clamp(35, 98);
  }

  void pick(String title, List<String> options, void Function(String) onPick) {
    showModalBottomSheet(context: context, builder: (_) => Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(shrinkWrap: true, children: [
        Padding(padding: const EdgeInsets.all(16), child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
        ...options.map((o) => ListTile(title: Text(o), onTap: () { onPick(o); Navigator.pop(context); })),
      ]),
    ));
  }

  Widget card(Widget child) => Container(
    width: double.infinity, padding: const EdgeInsets.all(18), margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(color: const Color(0xFF17171B), borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFD4AF37).withOpacity(.35))),
    child: child);

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4AF37);
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent, title: const Text('ما تنساها', style: TextStyle(color: gold, fontWeight: FontWeight.bold))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('سيارتك ما تنساها', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$brand $model $year', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('العداد: $odometer كم'),
          const SizedBox(height: 14),
          Row(children: [
            Text('صحة السيارة: $health/100', style: const TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: health / 100, color: gold, backgroundColor: Colors.white12, minHeight: 10),
        ])),
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('أقرب موعد', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('تبديل الدهن بعد $oilDueInKm كم'),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: () => setState(() => oilDueInKm = 5000),
            style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
            child: const Text('بدّلت الدهن')),
        ])),
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('سجّل شغلة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in {'بنزين': 25000, 'دهن': 45000, 'غسل': 10000, 'تصليح': 75000}.entries)
              ActionChip(label: Text('${e.key} ${e.value}'), onPressed: () => setState(() => expenses += e.value)),
          ]),
          const SizedBox(height: 10),
          Text('مصاريفك المسجلة: $expenses دينار'),
        ])),
        card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('بيانات سيارتك، بس اختيارات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ActionChip(label: Text('الشركة: $brand'), onPressed: () => pick('اختار الشركة', brands, (v) => setState(() => brand = v))),
            ActionChip(label: Text('الموديل: $model'), onPressed: () => pick('اختار الموديل', models, (v) => setState(() => model = v))),
            ActionChip(label: Text('السنة: $year'), onPressed: () => pick('اختار السنة', [for (var y = 2026; y >= 2008; y--) '$y'], (v) => setState(() => year = int.parse(v)))),
            ActionChip(label: Text('العداد: $odometer'), onPressed: () => pick('العداد تقريباً', ['50000','100000','150000','200000','250000','300000'], (v) => setState(() => odometer = int.parse(v)))),
          ]),
        ])),
        const Text('نسخة أولى مستقلة. المساعد الصوتي والخريطة والأسعار تنضاف تحديثات.', style: TextStyle(color: Colors.white54)),
      ]),
    );
  }
}
