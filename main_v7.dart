
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { await Firebase.initializeApp(); } catch (_) {}
  runApp(const App());
}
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
  int fuelLiters = 40, fuelKm = 400;
  double fuelPrice = 450;
  final brands = ['تويوتا','هيونداي','كيا','نيسان','شفروليه','فورد','جيب','دودج','جي إم سي','مرسيدس','بي إم دبليو','ميتسوبيشي','مازدا','هوندا','لكزس','لاند روفر','أودي','فولكس واجن','رينو','بيجو','شيري','إم جي','جيلي','هافال','بي واي دي','سوزوكي','إيسوزو','كاديلاك','سامند','أخرى'];
  final models = {
    'تويوتا': ['كورولا','كامري','هايلوكس','لاندكروزر','برادو','راف فور','يارس','أفالون','أخرى'],
    'هيونداي': ['إلنترا','سوناتا','توسان','أكسنت','سانتافي','كريتا','أزيرا','أخرى'],
    'كيا': ['سيراتو','سبورتج','سورينتو','ريو','أوبتيما','K5','سيلتوس','أخرى'],
    'نيسان': ['صني','ألتيما','باترول','أخرى'],
    'شفروليه': ['أوبترا','ماليبو','تاهو','أخرى'], 'فورد': ['إيدج','إكسبلورر','F-150','فيوجن','موستانج','أخرى'],'جيب': ['جراند شيروكي','شيروكي','رانجلر','كومباس','أخرى'],'دودج': ['جارجر','تشالنجر','دورانجو','أخرى'],'جي إم سي': ['يوكن','سييرا','أكاديا','تيرين','أخرى'],'مرسيدس': ['C200','E200','S500','GLE','أخرى'],'بي إم دبليو': ['320','520','X5','X6','أخرى'],'ميتسوبيشي': ['لانسر','باجيرو','أوتلاندر','L200','أخرى'],'مازدا': ['مازدا 3','مازدا 6','CX-5','أخرى'],'هوندا': ['أكورد','سيفيك','CR-V','أخرى'],'لكزس': ['ES','LX','RX','IS','أخرى'],'لاند روفر': ['رينج روفر','ديفندر','ديسكفري','أخرى'],'أودي': ['A4','A6','Q5','Q7','أخرى'],'فولكس واجن': ['جيتا','باسات','تيجوان','جولف','أخرى'],'رينو': ['داستر','لوجان','ميجان','أخرى'],'بيجو': ['405','206','3008','أخرى'],'شيري': ['تيجو','أريزو','أخرى'],'إم جي': ['MG5','MG6','ZS','HS','أخرى'],'جيلي': ['كولراي','إمجراند','أخرى'],'هافال': ['H6','جوليون','أخرى'],'بي واي دي': ['سونج','هان','أتو','أخرى'],'سوزوكي': ['سويفت','فيتارا','أخرى'],'إيسوزو': ['دي ماكس','MU-X','أخرى'],'كاديلاك': ['إسكاليد','CT5','أخرى'],'سامند': ['سامند','سورن','دنا','أخرى'],'أخرى': ['أخرى']};
  String? carColor;
  List<String> history = [], favs = [];
  double tripKm = 100, cons = 10;
  static const maintCost = {'تبديل الدهن':'35 - 60 ألف','فلتر الدهن':'10 - 20 ألف','البلكات':'40 - 90 ألف','البريك':'50 - 120 ألف','البطارية':'90 - 180 ألف','التايرات':'200 - 450 ألف','مي الراديتر':'25 - 50 ألف','فلتر الهوا':'15 - 35 ألف'};
  double mapLat = 32.616, mapLon = 44.024; int mapZoom = 14;
  String mapCat = 'ورشة تصليح';
  List<Map<String, dynamic>> places = [];
  bool mapLoading = false;
  final stt = SpeechToText(); final tts = FlutterTts();
  bool listening = false;
  List<List<String>> chat = [['bot','هلا بيك، أنا مساعدك. اسألني عن الدهن أو الصيانة أو السنوية، أو دوس المايك واحچي.']];

  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      brand = p.getString('brand'); carColor = p.getString('color');
    persona = p.getInt('persona') ?? 0;
    driverName = p.getString('driverName');
    username = p.getString('username'); phone = p.getString('phone');
    avatar64 = p.getString('avatar64');
    linked = p.getStringList('linked') ?? [];
    passengers = p.getStringList('passengers') ?? [];
    carLinked = p.getBool('carLinked') ?? false;
    voiceAlerts = p.getBool('voiceAlerts') ?? true;
    history = p.getStringList('history') ?? []; favs = p.getStringList('favs') ?? []; model = p.getString('model');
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
    Timer.periodic(const Duration(minutes: 30), (_) => checkAlerts());
    if (carLinked && brand != null && model != null) Future.delayed(const Duration(seconds: 2), welcome);
  }
  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    if (brand != null) p.setString('brand', brand!);
    if (carColor != null) p.setString('color', carColor!);
    p.setInt('persona', persona);
    if (driverName != null) p.setString('driverName', driverName!);
    if (username != null) p.setString('username', username!);
    if (phone != null) p.setString('phone', phone!);
    if (avatar64 != null) p.setString('avatar64', avatar64!);
    p.setStringList('linked', linked);
    cloudSave();
    p.setStringList('passengers', passengers);
    p.setBool('carLinked', carLinked); p.setBool('voiceAlerts', voiceAlerts); p.setStringList('history', history); p.setStringList('favs', favs);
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
  List<String> get healthReasons {
    final r = <String>[]; final o = odo ?? 0, y = year ?? 2020;
    if (o > 200000) r.add('العداد عالي، فوق 200 ألف كم');
    else if (o > 150000) r.add('العداد فوق 150 ألف كم');
    else if (o > 100000) r.add('العداد فوق 100 ألف كم');
    if (y < 2015) r.add('موديلها قديم، قبل 2015');
    else if (y < 2019) r.add('عمرها أكثر من 7 سنوات');
    for (final e in maint.entries) {
      if (e.value[1] < 500) r.add('${e.key} قرب كلش، باقي ${e.value[1]} كم');
      else if (e.value[1] < 1500) r.add('${e.key} قرب، باقي ${e.value[1]} كم');
    }
    if (r.isEmpty) r.add('ما كو شي مضوجها، وضعها زين');
    return r;
  }
  List<String> get alerts {
    final a = <String>[];
    for (final e in maint.entries) {
      if (e.value[1] < 1000) a.add('🔔 ${e.key} بعد ${e.value[1]} كم بس');
    }
    if (sanawiya != null) { final d = sanawiya!.difference(DateTime.now()).inDays;
      if (d < 60) a.add('🔔 السنوية تنتهي بعد $d يوم'); }
    if (ijaza != null) { final d = ijaza!.difference(DateTime.now()).inDays;
      if (d < 60) a.add('🔔 الإجازة تنتهي بعد $d يوم'); }
    if (a.isEmpty) a.add('ما عندك تنبيهات، كل شي تمام');
    return a;
  }
  static const tips = [
    'شيّك ضغط التايرات كل أسبوعين، يوفّر بنزين ويطوّل عمر التاير.',
    'لا تخلي البنزين ينزل جوّه الربع، يحمي طرمبة البنزين.',
    'بدّل فلتر الهوا ويا الدهن، المحرك يتنفس أحسن.',
    'بالصيف شيّك مي الراديتر قبل السفرات الطويلة.',
    'صوت صفير بالبريك يعني قرب يخلص، لا تأجله.',
  ];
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
    if (q.contains('دهن')) return 'الدهن باقيله ${maint['تبديل الدهن']![1]} كم بس. حضّر نفسك، لا تخليه يعبر موعده تره المحرك يزعل.';
    if (q.contains('صيانة') || q.contains('موعد')) return 'أقرب شغلة جايتك هي $nearest. خليها ببالك من هسه حتى ما تتفاجأ.';
    if (q.contains('سنوية')) return 'السنوية ${daysLeft(sanawiya)}.';
    if (q.contains('إجازة') || q.contains('اجازة')) return 'الإجازة ${daysLeft(ijaza)}.';
    if (q.contains('صحة')) return 'صحة سيارتك $health من 100.';
    if (q.contains('مصاريف') || q.contains('صرفت')) return 'مصاريفك المسجلة $totalExp دينار.';
    if (q.contains('بنزين')) return 'استهلاكك تقريباً ${(fuelKm / fuelLiters).toStringAsFixed(1)} كم باللتر.';
    if (q.contains('ورشة') || q.contains('فيتر')) return 'افتح تبويب الورش جوّه، واختار نوع الورشة، راح أفتحلك أقربها بالخريطة.';
    if (q.contains('بطارية')) return 'البطارية باقيلها ${maint['البطارية']![1]} كم، وكلفتها ${maintCost['البطارية']} دينار.';
    if (q.contains('بريك')) return 'البريك باقيله ${maint['البريك']![1]} كم، وكلفته ${maintCost['البريك']} دينار.';
    if (q.contains('تاير')) return 'التايرات باقيلها ${maint['التايرات']![1]} كم، وكلفتها ${maintCost['التايرات']} دينار.';
    if (q.contains('بلك')) return 'البلكات باقيلها ${maint['البلكات']![1]} كم، وكلفتها ${maintCost['البلكات']} دينار.';
    if (q.contains('يكلف') || q.contains('سعر') || q.contains('كلفة')) return 'الدهن ${maintCost['تبديل الدهن']}، والبريك ${maintCost['البريك']}، والبطارية ${maintCost['البطارية']} دينار تقريباً.';
    if (q.contains('علامة') || q.contains('چيك')) return 'علامة الدهن أو الحرارة الحمرا يعني وكّف فوراً. الچيك إنجن الصفرا افحصها كمبيوتر قريباً.';
    if (q.contains('نصيحة')) return tips[DateTime.now().day % tips.length];
    if (q.contains('تنبيه')) return alerts.join('، ');
    if (q.contains('اسمي') && driverName != null) return 'اسمك $driverName، شلون أنساك؟';
    if (q.contains('منو وياي') || q.contains('ركاب'))
      return passengers.isEmpty ? 'ما حافظ أسماء ركاب بعد، ضيفهم من شاشة المساعد.'
        : 'اللي يصعدون وياك: ${passengers.join('، ')}.';
    if (q.contains('سيارتي')) return 'سيارتك $brand $model $year، عدادها $odo كم.';
    if (q.contains('هلا') || q.contains('سلام')) return 'هلا والله، نورتني. شكو بسيارتك اليوم؟';
    return 'اسألني عن الدهن، الصيانة، السنوية، الصحة، المصاريف، البنزين، الأسعار، العلامات، أو اطلب نصيحة.';
  }
  String? driverName;
  List<String> passengers = [];
  bool carLinked = false, voiceAlerts = true;
  DateTime? lastTalk;
  String lastAlertSpoken = '';
  void nameDialog(String title, void Function(String) onOk) {
    final c = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: cardC, title: Text(title),
      content: TextField(controller: c, autofocus: true,
        decoration: const InputDecoration(hintText: 'اكتب الاسم')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        ElevatedButton(onPressed: () {
          if (c.text.trim().isNotEmpty) onOk(c.text.trim());
          Navigator.pop(context);
        }, style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
          child: const Text('حفظ')),
      ]));
  }
  void welcome() {
    final who = driverName ?? 'صاحبي';
    final msg = 'هلا $who، نورت السيارة. ${alerts.first}';
    setState(() => chat.add(['bot', msg]));
    speakAs(msg);
  }
  void checkAlerts({bool force = false}) {
    if (!voiceAlerts || alerts.isEmpty) return;
    final a = alerts.first;
    if (!a.startsWith('🔔')) return;
    if (!force && a == lastAlertSpoken) return;
    lastAlertSpoken = a;
    persona = (persona + 1) % personas.length;
    final msg = 'تنبيه من ${personas[persona]['name']}: $a';
    setState(() => chat.add(['bot', msg]));
    speakAs(msg);
    _save();
  }
  int persona = 0;
  static const personas = [
    {'name': 'علي', 'kind': 'رجال، صاحبك', 'pitch': 0.85, 'rate': 0.52,
     'hi': 'هلا والله، أنا علي، صاحبك بالسيارة. شكو ماكو؟ اسألني وأجاوبك عالطاير.'},
    {'name': 'زينب', 'kind': 'مرة، هادية', 'pitch': 1.25, 'rate': 0.48,
     'hi': 'هلا بيك، أنا زينب. على كيفك وياي، اسألني عن سيارتك وأرتّبلك الأمور.'},
    {'name': 'حسام', 'kind': 'رجال، يضحّك', 'pitch': 0.7, 'rate': 0.58,
     'hi': 'هااا، أنا حسام، الميكانيكي اللي يضحّك. سيارتك بأمان، بس لا تطلب مني أدفع عنك.'},
    {'name': 'نور', 'kind': 'مرة، سريعة', 'pitch': 1.45, 'rate': 0.56,
     'hi': 'هلا هلا، أنا نور. بسرعة بسرعة، شنو تريد تعرف عن سيارتك؟'},
    {'name': 'أبو جاسم', 'kind': 'رجال، خبير قديم', 'pitch': 0.6, 'rate': 0.44,
     'hi': 'السلام عليكم يابه، أنا أبو جاسم، صارلي عمر بالورش. اسمع كلامي وما تخسر.'},
    {'name': 'مريم', 'kind': 'مرة، ذكية', 'pitch': 1.1, 'rate': 0.5,
     'hi': 'هلا بيك، أنا مريم. أحب الأرقام والترتيب، اسألني وأحسبلك كل شي.'},
  ];
  static const jokes = [
    ' تره السيارة تحس، إذا دللتها تدللك.',
    ' ولا تخاف، أنا وياك خطوة بخطوة.',
    ' هاي سهلة، أصعب شي بالسيارة هو البنزين يخلص بنص الطريق.',
    ' سجّلها عندك حتى ما تنساها، اسم التطبيق ما تنساها أصلاً.',
    '',
  ];
  Future<void> speakAs(String text) async {
    final p = personas[persona];
    await tts.setLanguage('ar');
    await tts.setPitch(p['pitch'] as double);
    await tts.setSpeechRate(p['rate'] as double);
    try {
      final voices = await tts.getVoices as List;
      final ar = voices.where((v) => '${v['locale']}'.startsWith('ar')).toList();
      if (ar.isNotEmpty) {
        final female = (p['pitch'] as double) > 1.0;
        var pickV = ar.firstWhere(
          (v) => '${v['name']}'.toLowerCase().contains(female ? 'female' : 'male'),
          orElse: () => ar[persona % ar.length]);
        await tts.setVoice({'name': '${pickV['name']}', 'locale': '${pickV['locale']}'});
      }
    } catch (_) {}
    await tts.speak(text);
  }
  void choosePersona(int i) {
    setState(() { persona = i; chat.add(['bot', personas[i]['hi'] as String]); });
    _save();
    speakAs(personas[i]['hi'] as String);
  }
  String? username, phone, avatar64;
  List<String> linked = [];
  Future<void> cloudSave() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(u.uid).set({
        'username': username, 'driverName': driverName, 'phone': phone,
        'brand': brand, 'model': model, 'year': year, 'odo': odo,
        'carColor': carColor, 'passengers': passengers,
        'expenses': jsonEncode(expenses), 'history': history,
        'updated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }
  Future<void> cloudLoad() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    try {
      final d = await FirebaseFirestore.instance
          .collection('users').doc(u.uid).get();
      final m = d.data();
      if (m == null) { cloudSave(); return; }
      setState(() {
        username = m['username'] ?? username;
        driverName = m['driverName'] ?? driverName;
        phone = m['phone'] ?? phone;
        brand = m['brand'] ?? brand; model = m['model'] ?? model;
        year = m['year'] ?? year; odo = m['odo'] ?? odo;
        carColor = m['carColor'] ?? carColor;
        if (m['passengers'] != null) {
          passengers = List<String>.from(m['passengers']);
        }
        if (m['expenses'] != null) {
          expenses = (jsonDecode(m['expenses']) as List)
              .cast<Map<String, dynamic>>();
        }
        if (m['history'] != null) history = List<String>.from(m['history']);
      });
      _save();
    } catch (_) {}
  }
  void snack(String s) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(s)));
  Future<void> signInGoogle() async {
    try {
      final g = await GoogleSignIn().signIn();
      if (g == null) return;
      final auth = await g.authentication;
      await FirebaseAuth.instance.signInWithCredential(
        GoogleAuthProvider.credential(
          accessToken: auth.accessToken, idToken: auth.idToken));
      setState(() {
        if (!linked.contains('كوكل')) linked.add('كوكل');
        driverName ??= g.displayName;
        username ??= g.email.split('@').first;
      });
      _save();
      await cloudLoad();
      snack('دخلت بكوكل، وبياناتك تنحفظ سحابياً');
    } catch (e) { snack('ما صار الدخول بكوكل، جرّب مرة ثانية'); }
  }
  Future<void> signInPhone() async {
    nameDialog('رقمك بصيغة +9647xxxxxxxxx', (number) async {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: number,
        verificationCompleted: (cred) async {
          await FirebaseAuth.instance.signInWithCredential(cred);
          setState(() { phone = number;
            if (!linked.contains('رقم التلفون')) linked.add('رقم التلفون'); });
          _save(); cloudLoad();
        },
        verificationFailed: (_) => snack('ما وصل الكود، تأكد من الرقم'),
        codeSent: (id, _) {
          nameDialog('الكود اللي وصلك برسالة', (code) async {
            try {
              await FirebaseAuth.instance.signInWithCredential(
                PhoneAuthProvider.credential(
                  verificationId: id, smsCode: code));
              setState(() { phone = number;
                if (!linked.contains('رقم التلفون')) linked.add('رقم التلفون'); });
              _save(); cloudLoad();
              snack('دخلت برقمك، وبياناتك تنحفظ سحابياً');
            } catch (_) { snack('الكود غلط، جرّب مرة ثانية'); }
          });
        },
        codeAutoRetrievalTimeout: (_) {},
      );
    });
  }
  Future<void> pickAvatar() async {
    final img = await ImagePicker().pickImage(
      source: ImageSource.gallery, maxWidth: 400, imageQuality: 70);
    if (img == null) return;
    final bytes = await img.readAsBytes();
    setState(() => avatar64 = base64Encode(bytes));
    _save();
  }
  void linkAccount(String name) {
    if (linked.contains(name)) return;
    if (name == 'رقم التلفون') { signInPhone(); return; }
    if (name == 'كوكل') { signInGoogle(); return; }
    setState(() => linked.add(name));
    _save();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('ربط $name يجي بعد كوكل والتلفون')));
  }
  Widget profile() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('حسابي', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
    const SizedBox(height: 18),
    Center(child: GestureDetector(onTap: pickAvatar,
      child: CircleAvatar(radius: 55, backgroundColor: cardC,
        backgroundImage: avatar64 == null ? null
          : MemoryImage(base64Decode(avatar64!)),
        child: avatar64 == null
          ? const Icon(Icons.add_a_photo, color: gold, size: 40) : null))),
    const SizedBox(height: 8),
    const Center(child: Text('دوس الصورة واختار من الاستوديو',
      style: TextStyle(color: Colors.white60))),
    const SizedBox(height: 18),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('@${username ?? 'بدون يوزر نيم'}',
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: gold)),
      const SizedBox(height: 4),
      Text(driverName ?? 'اسم السايق ما محفوظ',
        style: const TextStyle(color: Colors.white60)),
      if (phone != null) Text(phone!, style: const TextStyle(color: Colors.white60)),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton(onPressed: () => nameDialog('يوزر نيمك الخاص، بدون مسافات',
          (v) { setState(() => username = v.replaceAll(' ', '_')); _save(); }),
          child: const Text('اختار يوزر نيم', style: TextStyle(color: gold))),
        OutlinedButton(onPressed: () => nameDialog('اسمك',
          (v) { setState(() => driverName = v); _save(); }),
          child: const Text('عدّل الاسم', style: TextStyle(color: gold))),
      ]),
    ])),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('ربط الحساب وحفظ البيانات',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('اربط حسابك حتى بياناتك تنحفظ وما تضيع من تبدل موبايلك.',
        style: TextStyle(color: Colors.white60)),
      const SizedBox(height: 12),
      ...[
        ['رقم التلفون', Icons.phone],
        ['كوكل', Icons.g_mobiledata],
        ['فيسبوك', Icons.facebook],
        ['إنستغرام', Icons.camera_alt],
        ['آبل', Icons.apple],
      ].map((a) => ListTile(contentPadding: EdgeInsets.zero,
        leading: Icon(a[1] as IconData, color: gold, size: 30),
        title: Text(a[0] as String),
        trailing: linked.contains(a[0])
          ? const Icon(Icons.check_circle, color: gold)
          : ElevatedButton(onPressed: () => linkAccount(a[0] as String),
              style: ElevatedButton.styleFrom(
                backgroundColor: gold, foregroundColor: Colors.black),
              child: const Text('اربط')))),
    ])),
  ]);

  Future<void> ask(String q, {bool voice = false}) async {
    var called = -1;
    for (var i = 0; i < personas.length; i++) {
      if (q.contains(personas[i]['name'] as String)) called = i;
    }
    final active = lastTalk != null &&
      DateTime.now().difference(lastTalk!).inMinutes < 2;
    if (voice && called < 0 && !active) return; // ساكتين، ما حد ناداهم
    if (called >= 0) {
      persona = called;
      q = q.replaceAll(personas[called]['name'] as String, '').trim();
      if (q.length < 3) q = 'هلا';
    }
    lastTalk = DateTime.now();
    var a = answer(q);
    if (persona == 0 || persona == 2) a += jokes[DateTime.now().second % jokes.length];
    setState(() => chat.addAll([['me', q], ['bot', a]]));
    await speakAs(a);
  }
  Future<void> mic() async {
    if (listening) { await stt.stop(); setState(() => listening = false); return; }
    if (await stt.initialize()) {
      setState(() => listening = true);
      stt.listen(localeId: 'ar_IQ', onResult: (r) {
        if (r.finalResult) { setState(() => listening = false); ask(r.recognizedWords, voice: true); }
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
    Row(children: [
      Expanded(child: ElevatedButton(onPressed: () => setState(() => tab = 1),
        style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
        child: const Text('صيانة'))),
      const SizedBox(width: 8),
      Expanded(child: ElevatedButton(onPressed: () => setState(() => tab = 2),
        style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
        child: const Text('مصروف'))),
      const SizedBox(width: 8),
      Expanded(child: ElevatedButton(onPressed: () => setState(() => tab = 3),
        style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black),
        child: const Text('ورشة قريبة'))),
    ]),
    const SizedBox(height: 14),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('ليش صحتها هيج؟', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      ...healthReasons.map((r) => Padding(padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [const Icon(Icons.info_outline, color: gold, size: 18),
          const SizedBox(width: 8), Expanded(child: Text(r))]))),
      const SizedBox(height: 6),
      OutlinedButton(onPressed: () => pick('لون سيارتك؟',
        ['أبيض','أسود','فضي','رمادي','أحمر','أزرق','ذهبي','أخرى'],
        (v) => setState(() => carColor = v)),
        child: Text('لونها: ${carColor ?? 'اختار'}', style: const TextStyle(color: gold))),
    ])),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('تنبيهاتك', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      ...alerts.map((a) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(a))),
    ])),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('نصيحة اليوم', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text(tips[DateTime.now().day % tips.length]),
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
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('علامات التحذير بالدشبول', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      ...const [
        ['🔴 دهن المحرك', 'وكّف فوراً، لا تمشي عليها'],
        ['🔴 حرارة المحرك', 'وكّف وخليها تبرد، شيّك المي'],
        ['🟠 چيك إنجن', 'خلل بالمحرك، افحصها كمبيوتر قريباً'],
        ['🔴 البطارية', 'الدينمو ما يشحن، روح لكهربائي'],
        ['🟠 ABS', 'نظام البريك المساعد بيه خلل'],
        ['🟠 ضغط التاير', 'تاير نازل، انفخه وشيّكه'],
      ].map((w) => Padding(padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [Expanded(child: Text(w[0],
          style: const TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: Text(w[1], style: const TextStyle(color: Colors.white60)))]))),
    ])),
    if (history.isNotEmpty) card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('سجل الصيانة المنجزة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      ...history.take(10).map((h) => Padding(padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [const Icon(Icons.check_circle, color: gold, size: 18),
          const SizedBox(width: 8), Expanded(child: Text(h))]))),
    ])),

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
        const SizedBox(height: 6),
        Text('الكلفة التقريبية: ${maintCost[e.key]} دينار', style: const TextStyle(color: Colors.white60)),
        const SizedBox(height: 10),
        Row(children: [
          ElevatedButton(onPressed: () { setState(() { maint[e.key]![1] = interval; history.insert(0, '${e.key}، عداد $odo كم، ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}'); }); _save(); },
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
      const Text('وين راحت فلوسك؟', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      Builder(builder: (_) {
        final byCat = <String, int>{};
        for (final e in expenses) byCat[e['name']] = (byCat[e['name']] ?? 0) + (e['amount'] as int);
        if (byCat.isEmpty) return const Text('سجّل أول مصروف حتى يطلع المخطط.',
          style: TextStyle(color: Colors.white60));
        final maxV = byCat.values.reduce((a, b) => a > b ? a : b);
        return Column(children: byCat.entries.map((e) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [Text(e.key), Text('${e.value} دينار')]),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: e.value / maxV, color: gold,
              backgroundColor: Colors.white12, minHeight: 12),
          ]))).toList());
      }),
    ])),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('حاسبة السفرة والبنزين', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      Text('مسافة السفرة: ${tripKm.round()} كم'),
      Slider(value: tripKm, min: 10, max: 1000, activeColor: gold,
        onChanged: (v) => setState(() => tripKm = v)),
      Text('استهلاك سيارتك: ${cons.toStringAsFixed(1)} لتر / 100 كم'),
      Slider(value: cons, min: 5, max: 20, activeColor: gold,
        onChanged: (v) => setState(() => cons = v)),
      Text('سعر اللتر: ${fuelPrice.round()} دينار'),
      Slider(value: fuelPrice, min: 300, max: 1000, activeColor: gold,
        onChanged: (v) => setState(() => fuelPrice = v)),
      const SizedBox(height: 6),
      Text('تحتاج ${(tripKm / 100 * cons).toStringAsFixed(1)} لتر، وكلفتها ${(tripKm / 100 * cons * fuelPrice).round()} دينار',
        style: const TextStyle(color: gold, fontSize: 17, fontWeight: FontWeight.bold)),
    ])),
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
      stepper('سعر اللتر', fuelPrice.round(), 'دينار', (v) => fuelPrice = v.clamp(100, 2000).toDouble()),
      stepper('مشيت بيهن', fuelKm, 'كم', (v) => fuelKm = v.clamp(50, 1500)),
      const SizedBox(height: 8),
      Text('الاستهلاك: ${(fuelKm / fuelLiters).toStringAsFixed(1)} كم باللتر، '
           'وكلفة التفويلة ${fuelLiters * fuelPrice} دينار',
        style: const TextStyle(color: gold)),
    ])),
  ]);

  static const cats = {
    'ورشة تصليح': 'node["shop"="car_repair"]',
    'بنچرجي': 'node["shop"="tyres"]',
    'محطة بنزين': 'node["amenity"="fuel"]',
    'غسل': 'node["amenity"="car_wash"]',
    'قطع غيار': 'node["shop"="car_parts"]',
  };
  Future<void> fetchPlaces() async {
    setState(() => mapLoading = true);
    try {
      final q = '[out:json];${cats[mapCat]}(around:6000,$mapLat,$mapLon);out body 40;';
      final client = HttpClient();
      final req = await client.postUrl(Uri.parse('https://overpass-api.de/api/interpreter'));
      req.headers.contentType = ContentType('application', 'x-www-form-urlencoded');
      req.write('data=${Uri.encodeQueryComponent(q)}');
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      final els = (jsonDecode(body)['elements'] as List).cast<Map<String, dynamic>>();
      setState(() => places = els.map((e) => {
        'name': (e['tags']?['name'] ?? mapCat).toString(),
        'lat': (e['lat'] as num).toDouble(), 'lon': (e['lon'] as num).toDouble(),
        'dist': ((sqrt(pow(((e['lat'] as num).toDouble() - mapLat) * 111, 2) + pow(((e['lon'] as num).toDouble() - mapLon) * 96, 2))) * 10).round() / 10,
      }).toList()..sort((a, b) => (a['dist'] as num).compareTo(b['dist'] as num)));
    } catch (_) { setState(() => places = []); }
    setState(() => mapLoading = false);
  }
  List<double> project(double lat, double lon) {
    final ws = 256.0 * pow(2, mapZoom);
    final x = (lon + 180) / 360 * ws;
    final s = sin(lat * pi / 180);
    final y = (0.5 - log((1 + s) / (1 - s)) / (4 * pi)) * ws;
    return [x, y];
  }
  Widget mapView() {
    return LayoutBuilder(builder: (c, box) {
      final w = box.maxWidth, h = 380.0;
      final center = project(mapLat, mapLon);
      final tx = (center[0] / 256).floor(), ty = (center[1] / 256).floor();
      final tiles = <Widget>[];
      for (var dx = -2; dx <= 2; dx++) {
        for (var dy = -2; dy <= 2; dy++) {
          tiles.add(Positioned(
            left: (tx + dx) * 256 - center[0] + w / 2,
            top: (ty + dy) * 256 - center[1] + h / 2,
            width: 256, height: 256,
            child: Image.network(
              'https://tile.openstreetmap.org/$mapZoom/${tx + dx}/${ty + dy}.png',
              fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: cardC))));
        }
      }
      final pins = places.map((p) {
        final pt = project(p['lat'], p['lon']);
        return Positioned(left: pt[0] - center[0] + w / 2 - 14,
          top: pt[1] - center[1] + h / 2 - 28,
          child: const Icon(Icons.location_on, color: gold, size: 28));
      }).toList();
      return GestureDetector(
        onPanUpdate: (d) {
          final ws = 256.0 * pow(2, mapZoom);
          setState(() {
            mapLon -= d.delta.dx / ws * 360;
            mapLat += d.delta.dy / ws * 360 * cos(mapLat * pi / 180);
          });
        },
        child: ClipRRect(borderRadius: BorderRadius.circular(20),
          child: SizedBox(height: h, child: Stack(children: [
            ...tiles, ...pins,
            const Center(child: Icon(Icons.add, color: Colors.white70)),
            Positioned(left: 10, bottom: 10, child: Column(children: [
              FloatingActionButton.small(heroTag: 'zin', backgroundColor: cardC,
                onPressed: () => setState(() => mapZoom = (mapZoom + 1).clamp(10, 18)),
                child: const Icon(Icons.add, color: gold)),
              const SizedBox(height: 8),
              FloatingActionButton.small(heroTag: 'zout', backgroundColor: cardC,
                onPressed: () => setState(() => mapZoom = (mapZoom - 1).clamp(10, 18)),
                child: const Icon(Icons.remove, color: gold)),
            ])),
          ]))));
    });
  }
  Widget workshops() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('الخريطة والورش', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
    const SizedBox(height: 6),
    const Text('حرّك الخريطة لمنطقتك، اختار النوع، ودوس ابحث هنا.',
      style: TextStyle(color: Colors.white60)),
    const SizedBox(height: 14),
    mapView(),
    const SizedBox(height: 12),
    Wrap(spacing: 8, runSpacing: 8, children: [
      for (final c in cats.keys)
        ChoiceChip(label: Text(c), selected: mapCat == c,
          selectedColor: gold, labelStyle: TextStyle(color: mapCat == c ? Colors.black : Colors.white),
          onSelected: (_) => setState(() => mapCat = c)),
    ]),
    const SizedBox(height: 12),
    ElevatedButton(onPressed: mapLoading ? null : fetchPlaces,
      style: ElevatedButton.styleFrom(backgroundColor: gold, foregroundColor: Colors.black,
        padding: const EdgeInsets.symmetric(vertical: 14)),
      child: Text(mapLoading ? 'دا أبحث...' : 'ابحث هنا')),
    const SizedBox(height: 14),
    if (!mapLoading && places.isEmpty)
      const Text('ما لگيت نتائج بعد، حرّك الخريطة ودوس ابحث هنا.',
        style: TextStyle(color: Colors.white60)),
    ...places.map((p) => card(ListTile(contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.location_on, color: gold, size: 30),
      title: Text(p['name'], style: const TextStyle(fontSize: 16)),
      subtitle: Text('$mapCat • يبعد ${p['dist']} كم تقريباً'),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(icon: Icon(favs.contains(p['name']) ? Icons.star : Icons.star_border, color: gold),
          onPressed: () { setState(() => favs.contains(p['name']) ? favs.remove(p['name']) : favs.add(p['name'])); _save(); }),
        const Icon(Icons.directions, color: gold)]),
      onTap: () => openMap('${p['lat']},${p['lon']}')))),
  ]);

  Widget assistant() => Column(children: [
    Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Wrap(spacing: 8, runSpacing: 8, children: [
        for (var i = 0; i < personas.length; i++)
          ChoiceChip(
            avatar: Icon((personas[i]['pitch'] as double) > 1.0 ? Icons.woman : Icons.man,
              size: 18, color: persona == i ? Colors.black : gold),
            label: Text('${personas[i]['name']} • ${personas[i]['kind']}'),
            selected: persona == i, selectedColor: gold,
            labelStyle: TextStyle(color: persona == i ? Colors.black : Colors.white),
            onSelected: (_) => choosePersona(i)),
      ])),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('السايق: ${driverName ?? 'ما محفوظ'}', style: const TextStyle(fontSize: 16)),
      const SizedBox(height: 4),
      Text('الركاب: ${passengers.isEmpty ? 'ما محفوظين' : passengers.join('، ')}',
        style: const TextStyle(color: Colors.white60)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, children: [
        OutlinedButton(onPressed: () => nameDialog('اسم السايق',
          (v) { setState(() => driverName = v); _save(); }),
          child: const Text('حفظ اسم السايق', style: TextStyle(color: gold))),
        OutlinedButton(onPressed: () => nameDialog('اسم راكب يصعد وياك',
          (v) { setState(() => passengers.add(v)); _save(); }),
          child: const Text('ضيف راكب', style: TextStyle(color: gold))),
        OutlinedButton(onPressed: () {
            setState(() => carLinked = !carLinked); _save();
            if (carLinked) welcome();
          },
          child: Text(carLinked ? 'السيارة مربوطة ✓' : 'اربط السيارة',
            style: const TextStyle(color: gold))),
        OutlinedButton(onPressed: () {
            setState(() => voiceAlerts = !voiceAlerts); _save();
          },
          child: Text(voiceAlerts ? 'تنبيه صوتي: شغال' : 'تنبيه صوتي: ساكت',
            style: const TextStyle(color: gold))),
      ]),
      const SizedBox(height: 6),
      const Text('نادِ واحد باسمه بالمايك، مثل: حسام شوكت الدهن؟ وغيرها يظلون ساكتين.',
        style: TextStyle(color: Colors.white60)),
    ])),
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
        : [dashboard(), maintenance(), money(), workshops(), assistant(), profile()][tab],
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
