
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { await Firebase.initializeApp(); } catch (_) {}
  runApp(const App());
}
const gold = Color(0xFF38BDF8);
final nightN = ValueNotifier<bool>(true);
bool get night => nightN.value;
Color get bg => night ? const Color(0xFF050510) : const Color(0xFFE8F6FF);
Color get cardC => night ? const Color(0xFF10102A) : const Color(0xFFFFFFFF);
Color get ink => night ? Colors.white : const Color(0xFF0B1E3A);
Color get muted => night ? Colors.white60 : const Color(0xFF47617F);
const carChannel = MethodChannel('ma_tinsaha/car');

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext c) => ValueListenableBuilder<bool>(
    valueListenable: nightN,
    builder: (_, n, __) => MaterialApp(
      title: 'ما تنساها', debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: n ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme(
          brightness: n ? Brightness.dark : Brightness.light,
          primary: gold, onPrimary: Colors.black,
          secondary: const Color(0xFF6366F1), onSecondary: Colors.white,
          error: Colors.redAccent, onError: Colors.white,
          surface: cardC, onSurface: ink),
        textTheme: TextTheme(bodyMedium: TextStyle(color: ink),
          bodyLarge: TextStyle(color: ink), titleMedium: TextStyle(color: ink)),
        appBarTheme: AppBarTheme(backgroundColor: Colors.transparent,
          foregroundColor: ink, elevation: 0)),
      home: const Directionality(
        textDirection: TextDirection.rtl, child: Home())));
}

class Home extends StatefulWidget { const Home({super.key});
  @override State<Home> createState() => _HomeState(); }

class _HomeState extends State<Home> {
  int tab = 0;
  String? brand, model, brandEn; int? year, odo;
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
  Map<String, dynamic>? navTarget;
  List<List<double>> route = [];
  List<Map<String, dynamic>> navSteps = [];
  int navStep = 0, navEta = 0, speedKmh = 0;
  double navDist = 0;
  StreamSubscription<Position>? navSub;
  MapLibreMapController? mapCtl;
  bool tilt3d = false, nightMap = true, followMe = false, rerouting = false;
  List<Map<String, dynamic>> reports = [], altRoutes = [];
  String weatherText = '', speedLimit = '', carIcon = '🚗';
  List<Map<String, dynamic>> places = [];
  bool mapLoading = false;
  final stt = SpeechToText(); final tts = FlutterTts();
  bool listening = false;
  String geminiKey = '', dialect = 'العراقية';
  List<String> garage = [];
  String? doc64;
  Map<int, List<List<String>>> personaChats = {};
  final chatCtl = TextEditingController();
  final notif = FlutterLocalNotificationsPlugin();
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
      geminiKey = p.getString('geminiKey') ?? '';
      dialect = p.getString('dialect') ?? 'العراقية';
      garage = p.getStringList('garage') ?? [];
      doc64 = p.getString('doc64');
      final pc = p.getString('personaChats');
      if (pc != null) {
        personaChats = (jsonDecode(pc) as Map).map((k, v) => MapEntry(
          int.parse(k), (v as List).map((m) =>
            (m as List).map((e) => '$e').toList()).toList()));
        if (personaChats[persona] != null) chat = personaChats[persona]!;
      }
      bio = p.getString('bio'); city = p.getString('city');
      cover64 = p.getString('cover64');
      garageCover64 = p.getString('garageCover64');
      myPosts = p.getInt('myPosts') ?? 0;
      final c5 = p.getString('cars5');
      if (c5 != null) cars5 = (jsonDecode(c5) as List)
        .cast<Map<String, dynamic>>();
      parkedLat = p.getDouble('parkedLat');
      parkedLon = p.getDouble('parkedLon');
      wallpaper64 = p.getString('wallpaper64');
      carBtName = p.getString('carBtName');
      convoyCode = p.getString('convoyCode');
      autoTheme = p.getBool('autoTheme') ?? true;
      nightN.value = p.getBool('night') ?? true;
      docs64 = p.getStringList('docs64') ?? [];
      trips = p.getStringList('trips') ?? [];
      applyAutoTheme();
      loaded = true;
    });
    try {
      await notif.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher')));
      await notif.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    } catch (_) {}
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
    p.setString('geminiKey', geminiKey);
    p.setString('dialect', dialect);
    p.setStringList('garage', garage);
    if (doc64 != null) p.setString('doc64', doc64!);
    personaChats[persona] = chat;
    if (bio != null) p.setString('bio', bio!);
    if (city != null) p.setString('city', city!);
    if (cover64 != null) p.setString('cover64', cover64!);
    if (garageCover64 != null) p.setString('garageCover64', garageCover64!);
    p.setInt('myPosts', myPosts);
    p.setString('cars5', jsonEncode(cars5));
    if (parkedLat != null) p.setDouble('parkedLat', parkedLat!);
    if (parkedLon != null) p.setDouble('parkedLon', parkedLon!);
    if (wallpaper64 != null) p.setString('wallpaper64', wallpaper64!);
    if (carBtName != null) p.setString('carBtName', carBtName!);
    if (convoyCode != null) p.setString('convoyCode', convoyCode!);
    p.setBool('autoTheme', autoTheme); p.setBool('night', nightN.value);
    p.setStringList('docs64', docs64); p.setStringList('trips', trips);
    p.setString('personaChats', jsonEncode(
      personaChats.map((k, v) => MapEntry('$k', v))));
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
    decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: night
          ? [const Color(0xFF1B1B45).withOpacity(.92),
             const Color(0xFF07071C).withOpacity(.96)]
          : [Colors.white.withOpacity(.78),
             const Color(0xFFDFF3FF).withOpacity(.72)]),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [BoxShadow(color: gold.withOpacity(night ? .14 : .22),
        blurRadius: 22, offset: const Offset(0, 8))],
      border: Border.all(color: gold.withOpacity(.45))), child: ch);
  Widget bigBtn(String label, VoidCallback f) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: OutlinedButton(onPressed: f, style: OutlinedButton.styleFrom(
      foregroundColor: ink, side: const BorderSide(color: gold),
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
    notif.show(1, 'ما تنساها', a, const NotificationDetails(
      android: AndroidNotificationDetails('alerts', 'تنبيهات السيارة',
        importance: Importance.high, priority: Priority.high)));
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
    personaChats[persona] = chat;
    setState(() {
      persona = i;
      chat = personaChats[i] ??
        [['bot', personas[i]['hi'] as String]];
    });
    _save();
    speakAs(personas[i]['hi'] as String);
  }
  String? username, phone, avatar64, bio, city, cover64, garageCover64;
  int myPosts = 0, followers = 0, following = 0;
  List<Map<String, dynamic>> cars5 = [];
  double? parkedLat, parkedLon;
  String? wallpaper64, carBtName, convoyCode;
  bool autoTheme = true;
  List<String> docs64 = [], trips = [];
  Set<String> preBuy = {};
  DateTime? tripStart;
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
        'bio': bio, 'city': city, 'cars5': jsonEncode(cars5),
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
  Future<void> pickPhoto(void Function(String) f) async {
    final img = await ImagePicker().pickImage(
      source: ImageSource.gallery, maxWidth: 1000, imageQuality: 78);
    if (img == null) return;
    f(base64Encode(await img.readAsBytes()));
    _save();
  }
  Widget statBox(String n, String label) => Expanded(child: Column(children: [
    Text(n, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    Text(label, style: TextStyle(color: muted)),
  ]));
  Widget profile() => DefaultTabController(length: 3,
    child: ListView(padding: const EdgeInsets.all(16), children: [
    Stack(clipBehavior: Clip.none, children: [
      GestureDetector(onTap: () => pickPhoto((v) =>
          setState(() => cover64 = v)),
        child: ClipRRect(borderRadius: BorderRadius.circular(22),
          child: cover64 != null
            ? Image.memory(base64Decode(cover64!), height: 170,
                width: double.infinity, fit: BoxFit.cover)
            : Container(height: 170, width: double.infinity,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3A2E12), Color(0xFF141414)])),
                child: const Center(child: Text('دوس وحط صورة غلاف من الاستوديو',
                  style: TextStyle(color: gold)))))),
      Positioned(bottom: -45, right: 18, child: GestureDetector(
        onTap: pickAvatar,
        child: CircleAvatar(radius: 48, backgroundColor: cardC,
          backgroundImage: avatar64 == null ? null
            : MemoryImage(base64Decode(avatar64!)),
          child: avatar64 == null
            ? const Icon(Icons.add_a_photo, color: gold, size: 34) : null))),
    ]),
    const SizedBox(height: 55),
    Text(driverName ?? 'اسمك', style: const TextStyle(
      fontSize: 24, fontWeight: FontWeight.bold)),
    Text('@${username ?? 'username'}',
      style: const TextStyle(color: gold, fontSize: 16)),
    if (bio != null) Padding(padding: const EdgeInsets.only(top: 6),
      child: Text(bio!, style: const TextStyle(fontSize: 16))),
    Padding(padding: const EdgeInsets.only(top: 4),
      child: Text('${city ?? 'مدينتك'} • $brand $model $year',
        style: TextStyle(color: muted))),
    const SizedBox(height: 16),
    card(Row(children: [
      statBox('$myPosts', 'منشور'),
      statBox('$followers', 'متابِع'),
      statBox('$following', 'أتابع'),
      statBox('${cars5.length + 1}/5', 'سيارة'),
    ])),
    Row(children: [
      Expanded(child: ElevatedButton(onPressed: () {
        nameDialog('النبذة عنك', (v) { setState(() => bio = v); _save(); });
      }, style: ElevatedButton.styleFrom(backgroundColor: gold,
        foregroundColor: Colors.black), child: const Text('عدّل الملف'))),
      const SizedBox(width: 8),
      Expanded(child: OutlinedButton(onPressed: () => launchUrl(Uri.parse(
        'https://wa.me/?text=${Uri.encodeComponent('تابعني بتطبيق ما تنساها: @${username ?? ''}')}'),
        mode: LaunchMode.externalApplication),
        child: const Text('مشاركة الحساب', style: TextStyle(color: gold)))),
    ]),
    const SizedBox(height: 8),
    Wrap(spacing: 8, runSpacing: 8, children: [
      OutlinedButton(onPressed: () => nameDialog('يوزر نيمك، بدون مسافات',
        (v) { setState(() => username = v.replaceAll(' ', '_')); _save(); }),
        child: const Text('اليوزر نيم', style: TextStyle(color: gold))),
      OutlinedButton(onPressed: () => nameDialog('اسمك',
        (v) { setState(() => driverName = v); _save(); }),
        child: const Text('الاسم', style: TextStyle(color: gold))),
      OutlinedButton(onPressed: () => nameDialog('مدينتك',
        (v) { setState(() => city = v); _save(); }),
        child: const Text('المدينة', style: TextStyle(color: gold))),
    ]),
    const SizedBox(height: 14),
    const TabBar(indicatorColor: gold, labelColor: gold, tabs: [
      Tab(icon: Icon(Icons.grid_on), text: 'منشوراتي'),
      Tab(icon: Icon(Icons.garage), text: 'سياراتي'),
      Tab(icon: Icon(Icons.bookmark), text: 'المحفوظة'),
    ]),
    SizedBox(height: 260, child: TabBarView(children: [
      GridView.count(crossAxisCount: 3, mainAxisSpacing: 4, crossAxisSpacing: 4,
        padding: const EdgeInsets.only(top: 10),
        children: [
          for (final ph in [cover64, garageCover64, doc64,
              ...cars5.map((c) => c['photo'] as String?)])
            if (ph != null) ClipRRect(borderRadius: BorderRadius.circular(10),
              child: Image.memory(base64Decode(ph), fit: BoxFit.cover)),
          InkWell(onTap: () => openPage('مجتمع السيارات', communityPage()),
            child: Container(decoration: BoxDecoration(color: cardC,
              borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.add, color: gold, size: 36))),
        ]),
      ListView(padding: const EdgeInsets.only(top: 10), children: [
        ListTile(leading: const Icon(Icons.directions_car, color: gold),
          title: Text('$brand $model $year'),
          subtitle: const Text('السيارة الرئيسية')),
        ...cars5.map((c) => ListTile(
          leading: const Icon(Icons.directions_car, color: gold),
          title: Text('${c['name']}'))),
        TextButton(onPressed: () => openPage('المرآب الشخصي', garagePage()),
          child: const Text('افتح المرآب', style: TextStyle(color: gold))),
      ]),
      ListView(padding: const EdgeInsets.only(top: 10), children: [
        if (favs.isEmpty) const Text('ما عندك أماكن محفوظة بعد.',
          style: TextStyle(color: muted)),
        ...favs.map((f) => ListTile(
          leading: const Icon(Icons.star, color: gold), title: Text(f))),
      ]),
    ])),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('الإعدادات', style: TextStyle(
        fontSize: 19, fontWeight: FontWeight.bold)),
      ListTile(contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.lock, color: gold),
        title: const Text('الخصوصية'),
        subtitle: const Text('بياناتك تنحفظ بحسابك بس')),
      SwitchListTile(contentPadding: EdgeInsets.zero,
        secondary: const Icon(Icons.notifications, color: gold),
        title: const Text('الإشعارات الصوتية'), value: voiceAlerts,
        activeColor: gold,
        onChanged: (v) { setState(() => voiceAlerts = v); _save(); }),
      ListTile(contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.language, color: gold),
        title: Text('لهجة المساعد: $dialect'),
        onTap: () => pick('لهجة المساعد',
          ['العراقية','الخليجية','المصرية','الشامية','الفصحى'],
          (v) => setState(() => dialect = v))),
      SwitchListTile(contentPadding: EdgeInsets.zero,
        secondary: const Icon(Icons.dark_mode, color: gold),
        title: const Text('الخريطة الليلية'), value: nightMap,
        activeColor: gold,
        onChanged: (v) { setState(() => nightMap = v); _save(); }),
      ListTile(contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.help, color: gold),
        title: const Text('المساعدة'),
        subtitle: const Text('اسأل أي مساعد، يجاوبك بالكتابة والصوت')),
      ListTile(contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.logout, color: Colors.redAccent),
        title: const Text('تسجيل الخروج'),
        onTap: () async {
          await FirebaseAuth.instance.signOut();
          setState(() => linked = []);
          _save(); snack('سجلت خروج، بياناتك محفوظة بموبايلك');
        }),
    ])),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('ربط الحساب وحفظ البيانات', style: TextStyle(
        fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      const Text('اربط حسابك حتى بياناتك تنحفظ وما تضيع من تبدل موبايلك.',
        style: TextStyle(color: muted)),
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
  ]));

  Widget garagePage() => StatefulBuilder(builder: (ctx, setS) =>
    ListView(padding: const EdgeInsets.all(16), children: [
      GestureDetector(onTap: () => pickPhoto((v) =>
          setS(() => garageCover64 = v)),
        child: ClipRRect(borderRadius: BorderRadius.circular(22),
          child: garageCover64 != null
            ? Image.memory(base64Decode(garageCover64!), height: 190,
                width: double.infinity, fit: BoxFit.cover)
            : Container(height: 190, width: double.infinity,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3A2E12), Color(0xFF141414)])),
                child: const Center(child: Text(
                  'دوس وحط صورة سيارتك غلاف للمرآب من الاستوديو',
                  style: TextStyle(color: gold), textAlign: TextAlign.center))))),
      const SizedBox(height: 16),
      Text('مرآبك: ${cars5.length + 1} من 5 سيارات', style: const TextStyle(
        fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      card(Row(children: [
        const Icon(Icons.star, color: gold, size: 30),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$brand $model $year', style: const TextStyle(
              fontSize: 18, fontWeight: FontWeight.bold)),
            Text('الرئيسية • $odo كم • سجل الصيانة ${history.length} عملية',
              style: TextStyle(color: muted)),
          ])),
      ])),
      for (var i = 0; i < cars5.length; i++)
        card(Row(children: [
          GestureDetector(onTap: () => pickPhoto((v) =>
              setS(() => cars5[i]['photo'] = v)),
            child: CircleAvatar(radius: 30, backgroundColor: cardC,
              backgroundImage: cars5[i]['photo'] == null ? null
                : MemoryImage(base64Decode(cars5[i]['photo'] as String)),
              child: cars5[i]['photo'] == null
                ? const Icon(Icons.add_a_photo, color: gold) : null)),
          const SizedBox(width: 12),
          Expanded(child: Text('${cars5[i]['name']}',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
          IconButton(icon: const Icon(Icons.delete, color: Colors.redAccent),
            onPressed: () { setS(() => cars5.removeAt(i)); _save(); }),
        ])),
      for (var i = cars5.length + 1; i < 5; i++)
        card(Row(children: [
          const Icon(Icons.directions_car_outlined, color: Colors.white38, size: 30),
          const SizedBox(width: 12),
          Expanded(child: Text('خانة فارغة ${i + 1}',
            style: const TextStyle(color: Colors.white38))),
          OutlinedButton(onPressed: () =>
            pickBrand((ar, en) => pickModel(en, (m) {
              setS(() => cars5.add(
                {'name': '$ar $m', 'photo': null}));
              _save();
            })), child: const Text('ضيف سيارة',
              style: TextStyle(color: gold))),
        ])),
      if (cars5.length + 1 >= 5)
        const Padding(padding: EdgeInsets.only(bottom: 12),
          child: Text('المرآب ممتلئ، 5 سيارات هو الحد لكل مستخدم.',
            style: TextStyle(color: gold))),
      OutlinedButton.icon(onPressed: () =>
        pickPhoto((v) => setS(() => doc64 = v)),
        icon: const Icon(Icons.badge, color: gold),
        label: const Text('صوّر السنوية أو الإجازة واحفظها',
          style: TextStyle(color: gold))),
      if (doc64 != null) Padding(padding: const EdgeInsets.only(top: 12),
        child: ClipRRect(borderRadius: BorderRadius.circular(18),
          child: Image.memory(base64Decode(doc64!)))),
    ]));
  Widget vinPage() {
    final c = TextEditingController();
    var result = '', busy = false;
    return StatefulBuilder(builder: (ctx, setS) =>
      ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: c, decoration: const InputDecoration(
          hintText: 'رقم الشاصي VIN، 17 حرف',
          border: OutlineInputBorder())),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: busy ? null : () async {
          setS(() => busy = true);
          try {
            final client = HttpClient();
            final req = await client.getUrl(Uri.parse(
              'https://vpic.nhtsa.dot.gov/api/vehicles/DecodeVinValues/${c.text.trim()}?format=json'));
            final res = await req.close();
            final j = jsonDecode(await res.transform(utf8.decoder).join());
            final r = (j['Results'] as List).first;
            setS(() { busy = false; result =
              'الشركة: ${r['Make']}
الموديل: ${r['Model']}
السنة: ${r['ModelYear']}
'
              'المحرك: ${r['DisplacementL']} لتر، ${r['EngineCylinders']} سلندر
'
              'الوقود: ${r['FuelTypePrimary']}
بلد الصنع: ${r['PlantCountry']}'; });
          } catch (_) { setS(() { busy = false; result = 'ما كدرت أفحص الرقم.'; }); }
        }, style: ElevatedButton.styleFrom(backgroundColor: gold,
          foregroundColor: Colors.black),
          child: Text(busy ? 'دا أفحص...' : 'افحص الشاصي')),
        const SizedBox(height: 16),
        if (result.isNotEmpty) card(Text(result,
          style: const TextStyle(fontSize: 16, height: 1.7))),
      ]));
  }
  Future<void> postStory() async {
    await pickPhoto((v) async {
      try {
        await FirebaseFirestore.instance.collection('posts').add({
          'text': 'ستوري سيارتي', 'name': username ?? driverName ?? 'سائق',
          'car': '$brand $model $year', 'type': 'story',
          'ts': DateTime.now().millisecondsSinceEpoch});
      } catch (_) {}
      snack('نزل ستوري سيارتك بالمجتمع');
    });
  }
  Future<void> saveParked() async {
    try {
      final pos = await Geolocator.getCurrentPosition();
      parkedLat = pos.latitude; parkedLon = pos.longitude;
      _save(); snack('حفظت مكان سيارتك، ما تنساها');
    } catch (_) { snack('فعّل إذن الموقع'); }
  }
  void goParked() {
    if (parkedLat == null) { snack('ما حافظ مكان سيارتك بعد'); return; }
    setState(() => tab = 3);
    startNav({'name': 'سيارتي', 'lat': parkedLat, 'lon': parkedLon, 'dist': 0});
  }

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
    setState(() => chat.add(['me', q]));
    if (await mapIntent(q)) {
      const a = 'تمام، فتحتلك الخريطة وبديت الشغل عليها.';
      setState(() => chat.add(['bot', a]));
      await speakAs(a);
      _save();
      return;
    }
    var a = geminiKey.isNotEmpty
      ? await gemini(aiContext(q)) : answer(q);
    if (persona == 0 || persona == 2) a += jokes[DateTime.now().second % jokes.length];
    setState(() => chat.add(['bot', a]));
    _save();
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
    const Text('جاوب باختيارات، بدون كتابة. تنحفظ عندك.', style: TextStyle(color: muted)),
    const SizedBox(height: 16),
    bigBtn('الشركة: ${brand ?? 'اختار من كل الشركات'}',
      () => pickBrand((ar, en) => setState(() {
        brand = ar; brandEn = en; model = null; }))),
    if (brand != null) bigBtn('الموديل: ${model ?? 'اختار من كل الموديلات'}',
      () => pickModel(brandEn ?? brand!,
        (v) => setState(() => model = v))),
    if (model != null) bigBtn('السنة: ${year ?? 'اختار'}',
      () => pick('يا سنة؟', [for (var y = 2026; y >= 2008; y--) '$y'],
        (v) => setState(() => year = int.parse(v)))),
    if (year != null) bigBtn('العداد تقريباً: ${odo ?? 'اختار'}',
      () => pick('عدادها شكد تقريباً؟', ['50000','100000','150000','200000','250000','300000'],
        (v) => setState(() => odo = int.parse(v)))),
  ]);

  Widget dashboard() => ListView(padding: const EdgeInsets.all(16), children: [
    Row(children: [
      const Expanded(child: Text('سيارتك ما تنساها',
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold))),
      IconButton(onPressed: () => openPage('المظهر والخلفية', appearancePage()),
        icon: const Icon(Icons.palette, color: gold)),
      IconButton(onPressed: () {
          nightN.value = !nightN.value; setState(() {}); _save(); },
        icon: Icon(night ? Icons.light_mode : Icons.dark_mode, color: gold)),
    ]),
    const SizedBox(height: 12),
    ElevatedButton.icon(
      onPressed: () => openPage('شاشة السيارة', carScreenPage()),
      style: ElevatedButton.styleFrom(backgroundColor: gold,
        foregroundColor: Colors.black,
        padding: const EdgeInsets.symmetric(vertical: 16)),
      icon: const Icon(Icons.directions_car),
      label: const Text('وضع السيارة والمساعدين',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
    const SizedBox(height: 14),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$brand $model $year', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8), Text('العداد: $odo كم'),
      const SizedBox(height: 14),
      Text('صحة السيارة: $health/100',
        style: const TextStyle(color: gold, fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      LinearProgressIndicator(value: health / 100, color: gold,
        backgroundColor: muted.withOpacity(.25), minHeight: 10),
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
    ElevatedButton.icon(onPressed: moreMenu,
      style: ElevatedButton.styleFrom(backgroundColor: gold,
        foregroundColor: Colors.black,
        padding: const EdgeInsets.symmetric(vertical: 14)),
      icon: const Icon(Icons.grid_view),
      label: const Text('كل خدمات السيارات: مقارنة، تشخيص، أسعار، مجتمع، أخبار، مرآب')),
    const SizedBox(height: 14),
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('مساعدك الذكي يكول', style: TextStyle(
        fontSize: 18, fontWeight: FontWeight.bold, color: gold)),
      const SizedBox(height: 6),
      Text('أقرب شي جايك: $nearest. كلفة الكيلومتر عليك '
        '${odo == null || odo == 0 ? 0 : (totalExp / odo!).round()} دينار. '
        '${health < 60 ? 'صحتها نازلة، لا تأجل الصيانة.' : 'وضعها مطمئن، استمر هيج.'}'),
      const SizedBox(height: 10),
      Wrap(spacing: 8, children: [
        OutlinedButton.icon(onPressed: saveParked,
          icon: const Icon(Icons.local_parking, color: gold),
          label: const Text('صفّيت هنا', style: TextStyle(color: gold))),
        OutlinedButton.icon(onPressed: goParked,
          icon: const Icon(Icons.directions_walk, color: gold),
          label: const Text('وين سيارتي؟', style: TextStyle(color: gold))),
        OutlinedButton.icon(onPressed: sos,
          icon: const Icon(Icons.share_location, color: gold),
          label: const Text('شارك موقعي', style: TextStyle(color: gold))),
      ]),
    ])),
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
          Expanded(child: Text(w[1], style: TextStyle(color: muted)))]))),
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
          color: warn ? Colors.redAccent : gold, backgroundColor: muted.withOpacity(.25), minHeight: 8),
        const SizedBox(height: 6),
        Text('الكلفة التقريبية: ${maintCost[e.key]} دينار', style: TextStyle(color: muted)),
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
          style: TextStyle(color: muted));
        final maxV = byCat.values.reduce((a, b) => a > b ? a : b);
        return Column(children: byCat.entries.map((e) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [Text(e.key), Text('${e.value} دينار')]),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: e.value / maxV, color: gold,
              backgroundColor: muted.withOpacity(.25), minHeight: 12),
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
      stepper('سعر اللتر', fuelPrice, 'دينار', (v) => fuelPrice = v.clamp(100, 2000)),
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
  Future<void> openWaze(double lat, double lon) async {
    final waze = Uri.parse('https://waze.com/ul?ll=$lat,$lon&navigate=yes');
    if (!await launchUrl(waze, mode: LaunchMode.externalApplication)) {
      await launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lon'),
        mode: LaunchMode.externalApplication);
    }
  }
  String navText(Map<String, dynamic> step) {
    final man = (step['maneuver'] ?? {}) as Map<String, dynamic>;
    final type = man['type'] ?? '', mod = man['modifier'] ?? '';
    final name = (step['name'] ?? '').toString();
    final road = name.isEmpty ? '' : ' على $name';
    if (type == 'depart') return 'ابدأ المشي$road';
    if (type == 'arrive') return 'وصلت، وجهتك قريبة عليك';
    if (type == 'roundabout' || type == 'rotary') return 'ادخل الدوار وكمّل$road';
    if (mod.contains('left')) return 'انعطف يسار$road';
    if (mod.contains('right')) return 'انعطف يمين$road';
    if (mod == 'uturn') return 'استدر وارجع$road';
    return 'كمّل كدام$road';
  }
  double distKm(double a, double b, double c, double d) =>
      sqrt(pow((a - c) * 111, 2) + pow((b - d) * 96, 2));
  Future<void> startNav(Map<String, dynamic> p) async {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      snack('فعّل إذن الموقع حتى تشتغل الملاحة');
      return;
    }
    final pos = await Geolocator.getCurrentPosition();
    setState(() { mapLat = pos.latitude; mapLon = pos.longitude;
      navTarget = p; navStep = 0; });
    try {
      final url = 'https://router.project-osrm.org/route/v1/driving/'
          '${pos.longitude},${pos.latitude};${p['lon']},${p['lat']}'
          '?overview=full&geometries=geojson&steps=true&alternatives=true';
      final client = HttpClient();
      final req = await client.getUrl(Uri.parse(url));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      final allRoutes = jsonDecode(body)['routes'] as List;
      final r = allRoutes.first;
      altRoutes = allRoutes.map((x) => {
        'min': ((x['duration'] as num) / 60).round(),
        'km': ((x['distance'] as num) / 100).round() / 10}).toList();
      final coords = (r['geometry']['coordinates'] as List)
          .map((c) => [(c[1] as num).toDouble(), (c[0] as num).toDouble()])
          .toList();
      final steps = <Map<String, dynamic>>[];
      for (final leg in r['legs'] as List) {
        for (final st in leg['steps'] as List) {
          final loc = st['maneuver']['location'] as List;
          steps.add({'lat': (loc[1] as num).toDouble(),
            'lon': (loc[0] as num).toDouble(),
            'text': navText(st as Map<String, dynamic>)});
        }
      }
      setState(() { route = coords; navSteps = steps;
        navEta = ((r['duration'] as num) / 60).round();
        navDist = ((r['distance'] as num) / 100).round() / 10;
        mapZoom = 16; });
      drawOverlays(); loadSpeedLimit(); loadReports();
      if (steps.isNotEmpty) speakAs('نبدي الملاحة إلى ${p['name']}. ${steps.first['text']}');
    } catch (_) { snack('ما كدرت أرسم الطريق، تأكد من النت'); }
    navSub?.cancel();
    navSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(distanceFilter: 10),
    ).listen((pos) {
      if (!mounted || navTarget == null) return;
      setState(() { mapLat = pos.latitude; mapLon = pos.longitude;
        speedKmh = (pos.speed * 3.6).round().clamp(0, 220); });
      if (route.isNotEmpty && !rerouting) {
        var best = 999.0;
        for (final pt in route) {
          final d = distKm(pos.latitude, pos.longitude, pt[0], pt[1]);
          if (d < best) best = d;
        }
        if (best > 0.15) {
          rerouting = true;
          snack('طلعت عن الطريق، دا أعيد حساب المسار');
          startNav(navTarget!).then((_) => rerouting = false);
        }
      }
      if (navStep + 1 < navSteps.length) {
        final next = navSteps[navStep + 1];
        if (distKm(pos.latitude, pos.longitude, next['lat'], next['lon']) < 0.06) {
          setState(() => navStep++);
          speakAs(navSteps[navStep]['text']);
        }
      }
    });
  }
  void stopNav() {
    navSub?.cancel();
    setState(() { navTarget = null; route = []; navSteps = []; speedKmh = 0; });
  }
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
    drawOverlays(); loadReports(); loadWeather();
  }
  List<double> project(double lat, double lon) {
    final ws = 256.0 * pow(2, mapZoom);
    final x = (lon + 180) / 360 * ws;
    final s = sin(lat * pi / 180);
    final y = (0.5 - log((1 + s) / (1 - s)) / (4 * pi)) * ws;
    return [x, y];
  }
  Widget mapView() {
    return ClipRRect(borderRadius: BorderRadius.circular(20),
      child: SizedBox(height: 420, child: MapLibreMap(
        styleString: nightMap
          ? 'https://basemaps.cartocdn.com/gl/dark-matter-gl-style/style.json'
          : 'https://tiles.openfreemap.org/styles/liberty',
        initialCameraPosition: CameraPosition(
          target: LatLng(mapLat, mapLon), zoom: mapZoom.toDouble()),
        myLocationEnabled: true,
        myLocationTrackingMode: followMe
          ? MyLocationTrackingMode.tracking : MyLocationTrackingMode.none,
        trackCameraPosition: true,
        compassEnabled: true,
        rotateGesturesEnabled: true,
        tiltGesturesEnabled: true,
        zoomGesturesEnabled: true,
        scrollGesturesEnabled: true,
        onMapCreated: (c) => mapCtl = c,
        onStyleLoadedCallback: drawOverlays,
        onCameraIdle: () {
          final cam = mapCtl?.cameraPosition;
          if (cam != null && !followMe) {
            mapLat = cam.target.latitude;
            mapLon = cam.target.longitude;
            mapZoom = cam.zoom.round();
          }
        },
      )));
  }
  Future<void> drawOverlays() async {
    final c = mapCtl;
    if (c == null) return;
    try {
      await c.clearLines();
      await c.clearSymbols();
      if (route.length > 1) {
        await c.addLine(LineOptions(
          geometry: route.map((p) => LatLng(p[0], p[1])).toList(),
          lineColor: reports.length > 3 ? '#FF5252'
            : reports.isNotEmpty ? '#FFD740' : '#00E5FF',
          lineWidth: 6, lineOpacity: 0.9));
      }
      for (final p in places) {
        await c.addSymbol(SymbolOptions(
          geometry: LatLng(p['lat'], p['lon']),
          iconImage: 'marker-15', iconSize: 1.6,
          textField: p['name'], textSize: 12,
          textOffset: const Offset(0, 1.4)));
      }
      for (final r in reports) {
        await c.addSymbol(SymbolOptions(
          geometry: LatLng(r['lat'], r['lon']),
          textField: '⚠ ${r['type']}', textSize: 13,
          textColor: '#FF5252', textHaloColor: '#000000',
          textHaloWidth: 1));
      }
    } catch (_) {}
  }
  void moveCam({double? tilt, double? bearing}) {
    mapCtl?.animateCamera(CameraUpdate.newCameraPosition(CameraPosition(
      target: LatLng(mapLat, mapLon), zoom: mapZoom.toDouble(),
      tilt: tilt ?? (tilt3d ? 60 : 0), bearing: bearing ?? 0)));
  }
  Future<void> loadReports() async {
    try {
      final q = await FirebaseFirestore.instance.collection('reports')
          .orderBy('ts', descending: true).limit(80).get();
      final now = DateTime.now().millisecondsSinceEpoch;
      setState(() => reports = q.docs.map((d) => d.data())
        .where((r) => now - (r['ts'] as num) < 3 * 3600 * 1000 &&
          distKm(mapLat, mapLon, (r['lat'] as num).toDouble(),
            (r['lon'] as num).toDouble()) < 15)
        .map((r) => {'type': r['type'],
          'lat': (r['lat'] as num).toDouble(),
          'lon': (r['lon'] as num).toDouble()}).toList());
      drawOverlays();
    } catch (_) {}
  }
  Future<void> reportPlace(String type) async {
    setState(() => reports = [
      {'type': type, 'lat': mapLat, 'lon': mapLon}, ...reports]);
    drawOverlays();
    try {
      await FirebaseFirestore.instance.collection('reports').add({
        'type': type, 'lat': mapLat, 'lon': mapLon,
        'ts': DateTime.now().millisecondsSinceEpoch,
        'uid': FirebaseAuth.instance.currentUser?.uid ?? 'guest'});
    } catch (_) {}
    snack('اننشر بلاغ $type، يوصل للسائقين القريبين');
  }
  Future<void> loadWeather() async {
    try {
      final client = HttpClient();
      final req = await client.getUrl(Uri.parse(
        'https://api.open-meteo.com/v1/forecast?latitude=$mapLat&longitude=$mapLon&current=temperature_2m,weather_code,wind_speed_10m'));
      final res = await req.close();
      final j = jsonDecode(await res.transform(utf8.decoder).join());
      final cur = j['current'];
      final code = cur['weather_code'] as num;
      final desc = code == 0 ? 'صافي' : code < 3 ? 'غائم جزئياً'
        : code < 50 ? 'ضباب' : code < 70 ? 'مطر' : code < 80 ? 'ثلج' : 'عواصف';
      setState(() => weatherText =
        '$desc • ${cur['temperature_2m']}° • رياح ${cur['wind_speed_10m']} كم/ساعة');
    } catch (_) {}
  }
  Future<void> loadSpeedLimit() async {
    try {
      final q = '[out:json];way["maxspeed"](around:60,$mapLat,$mapLon);out tags 5;';
      final client = HttpClient();
      final req = await client.postUrl(
        Uri.parse('https://overpass-api.de/api/interpreter'));
      req.headers.contentType =
        ContentType('application', 'x-www-form-urlencoded');
      req.write('data=${Uri.encodeQueryComponent(q)}');
      final res = await req.close();
      final els = jsonDecode(await res.transform(utf8.decoder).join())['elements'] as List;
      if (els.isNotEmpty) {
        setState(() => speedLimit = '${els.first['tags']['maxspeed']}');
      }
    } catch (_) {}
  }
  Widget workshops() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('الخريطة والورش', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
    const SizedBox(height: 6),
    const Text('حرّك الخريطة لمنطقتك، اختار النوع، ودوس ابحث هنا.',
      style: TextStyle(color: muted)),
    const SizedBox(height: 14),
    mapView(),
    const SizedBox(height: 8),
    Wrap(spacing: 8, runSpacing: 8, children: [
      ChoiceChip(label: Text(tilt3d ? 'ثلاثي الأبعاد' : 'ثنائي الأبعاد'),
        selected: tilt3d, selectedColor: gold,
        onSelected: (_) { setState(() => tilt3d = !tilt3d); moveCam(); }),
      ChoiceChip(label: const Text('ليلي'), selected: nightMap,
        selectedColor: gold,
        onSelected: (_) => setState(() => nightMap = !nightMap)),
      ChoiceChip(label: const Text('تتبّعني'), selected: followMe,
        selectedColor: gold,
        onSelected: (_) => setState(() => followMe = !followMe)),
      ActionChip(label: const Text('الشمال'), onPressed: () => moveCam(bearing: 0)),
      ActionChip(label: Text('سيارتي $carIcon'), onPressed: () {
        const icons = ['🚗','🚕','🏎️','🚙','🛻'];
        setState(() => carIcon = icons[(icons.indexOf(carIcon) + 1) % icons.length]);
      }),
    ]),
    if (weatherText.isNotEmpty) Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text('الطقس هنا: $weatherText',
        style: TextStyle(color: muted))),
    if (navTarget != null) card(Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('الملاحة إلى ${navTarget!['name']}',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text('الوصول بعد $navEta دقيقة تقريباً • $navDist كم • سرعتك $speedKmh كم/ساعة${speedLimit.isEmpty ? '' : ' • حد السرعة $speedLimit'}',
        style: const TextStyle(color: gold)),
      if (navSteps.isNotEmpty) Text(navSteps[navStep]['text'],
        style: const TextStyle(fontSize: 17)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (final r in ['ازدحام','حادث','كاميرا','شرطة','إشارة حمراء','مطب','حفرة','صيانة','عائق','سيارة واقفة','طريق مسدود'])
          ActionChip(label: Text('بلّغ: $r'),
            onPressed: () => reportPlace(r)),
      ]),
      if (altRoutes.length > 1) Text(
        'طرق بديلة: ${altRoutes.map((a) => '${a['min']} دقيقة (${a['km']} كم)').join(' • ')}',
        style: TextStyle(color: muted)),
      const SizedBox(height: 8),
      Row(children: [
        ElevatedButton(onPressed: stopNav,
          style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white),
          child: const Text('إنهاء الملاحة')),
        const SizedBox(width: 8),
        OutlinedButton(onPressed: () => openWaze(navTarget!['lat'], navTarget!['lon']),
          child: const Text('افتح بويز', style: TextStyle(color: gold))),
      ]),
    ])),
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
    const SizedBox(height: 8),
    OutlinedButton.icon(onPressed: () => openWaze(mapLat, mapLon),
      icon: const Icon(Icons.navigation, color: gold),
      label: const Text('افتح ويز على هاي المنطقة', style: TextStyle(color: gold))),
    const SizedBox(height: 14),
    if (!mapLoading && places.isEmpty)
      const Text('ما لگيت نتائج بعد، حرّك الخريطة ودوس ابحث هنا.',
        style: TextStyle(color: muted)),
    ...places.map((p) => card(ListTile(contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.location_on, color: gold, size: 30),
      title: Text(p['name'], style: const TextStyle(fontSize: 16)),
      subtitle: Text('$mapCat • يبعد ${p['dist']} كم • دوس للملاحة، وضغطة طويلة لويز'),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(icon: Icon(favs.contains(p['name']) ? Icons.star : Icons.star_border, color: gold),
          onPressed: () { setState(() => favs.contains(p['name']) ? favs.remove(p['name']) : favs.add(p['name'])); _save(); }),
        const Icon(Icons.navigation, color: gold)]),
      onTap: () => startNav(p), onLongPress: () => openWaze(p['lat'], p['lon'])))),
  ]);

  Future<String> gemini(String prompt, {String? image64}) async {
    if (geminiKey.isEmpty) {
      return 'حتى أجاوبك بذكاء، حط مفتاح Gemini المجاني من زر المفتاح فوك. وبدونه أجاوبك عن صيانتك ومصاريفك والخريطة بس.';
    }
    try {
      final parts = <Map<String, dynamic>>[{'text': prompt}];
      if (image64 != null) {
        parts.add({'inline_data': {'mime_type': 'image/jpeg', 'data': image64}});
      }
      final client = HttpClient();
      final req = await client.postUrl(Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$geminiKey'));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({'contents': [{'parts': parts}]}));
      final res = await req.close();
      final j = jsonDecode(await res.transform(utf8.decoder).join());
      return j['candidates'][0]['content']['parts'][0]['text'] as String;
    } catch (_) {
      return 'ما كدرت أوصل للذكاء هسه، تأكد من النت والمفتاح وجرّب مرة ثانية.';
    }
  }
  String aiContext(String q) =>
    'أنت ${personas[persona]['name']}، ${personas[persona]['kind']}، مساعد سيارات وقيادة وطرق. '
    'جاوب باللهجة $dialect فقط، بشكل واضح ومفيد وبدون إطالة زايدة. '
    'سيارة المستخدم: $brand $model $year، العداد $odo كم، الصحة $health/100، '
    'أقرب صيانة: $nearest، مجموع مصاريفه $totalExp دينار. '
    'إذا السؤال عن أسعار السوق العراقي اذكر إنها تقريبية. السؤال: $q';
  Future<bool> mapIntent(String q) async {
    final catsKw = {'محطة': 'محطة بنزين', 'بنزين': 'محطة بنزين',
      'ورشة': 'ورشة تصليح', 'صيانة': 'ورشة تصليح', 'بنچرجي': 'بنچرجي',
      'مطعم': 'مطاعم', 'موقف': 'مواقف', 'بارك': 'مواقف',
      'مستشفى': 'مستشفيات', 'شحن': 'شحن كهربائي', 'غسل': 'غسل'};
    if (q.contains('أقرب') || q.contains('اقرب')) {
      for (final e in catsKw.entries) {
        if (q.contains(e.key)) {
          setState(() { mapCat = e.value; tab = 3; });
          await fetchPlaces();
          return true;
        }
      }
    }
    final m = RegExp(r'(?:وديني|روح|ابحث عن|وين|ملاحة إلى|الى|إلى)\s+(.+)').firstMatch(q);
    if (m != null && (q.contains('وديني') || q.contains('روح') ||
        q.contains('ابحث') || q.contains('ملاحة'))) {
      try {
        final place = m.group(1)!.trim();
        final client = HttpClient();
        final req = await client.getUrl(Uri.parse(
          'https://nominatim.openstreetmap.org/search?format=json&limit=1&countrycodes=iq&q=${Uri.encodeComponent(place)}'));
        req.headers.set('User-Agent', 'ma-tinsaha-app');
        final res = await req.close();
        final list = jsonDecode(await res.transform(utf8.decoder).join()) as List;
        if (list.isNotEmpty) {
          setState(() => tab = 3);
          await startNav({'name': place,
            'lat': double.parse(list.first['lat']),
            'lon': double.parse(list.first['lon']), 'dist': 0});
          return true;
        }
      } catch (_) {}
    }
    return false;
  }
  void openPage(String title, Widget body) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent,
        title: Text(title, style: const TextStyle(color: gold))),
      body: body)));
  }
  Widget toolPage(String hint, String prefix) {
    final c = TextEditingController();
    var result = '', busy = false;
    return StatefulBuilder(builder: (ctx, setS) =>
      ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: c, maxLines: 3,
          decoration: InputDecoration(hintText: hint,
            border: const OutlineInputBorder())),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: busy ? null : () async {
          setS(() => busy = true);
          final r = await gemini(aiContext('$prefix ${c.text}'));
          setS(() { result = r; busy = false; });
          speakAs(r);
        }, style: ElevatedButton.styleFrom(backgroundColor: gold,
          foregroundColor: Colors.black),
          child: Text(busy ? 'دا أفكر...' : 'اسأل ${personas[persona]['name']}')),
        const SizedBox(height: 16),
        if (result.isNotEmpty) card(Text(result,
          style: const TextStyle(fontSize: 16, height: 1.6))),
      ]));
  }
  Future<void> recognizeCar() async {
    final img = await ImagePicker().pickImage(
      source: ImageSource.gallery, maxWidth: 800, imageQuality: 80);
    if (img == null) return;
    final b64 = base64Encode(await img.readAsBytes());
    setState(() => tab = 4);
    final r = await gemini(aiContext(
      'هاي صورة سيارة. حدد الشركة والموديل والسنة التقريبية والفئة، واذكر نسبة ثقتك.'),
      image64: b64);
    setState(() => chat.add(['bot', r]));
    speakAs(r);
  }
  Widget communityPage() {
    var posts = <Map<String, dynamic>>[];
    var loadedPosts = false;
    return StatefulBuilder(builder: (ctx, setS) {
      if (!loadedPosts) {
        loadedPosts = true;
        FirebaseFirestore.instance.collection('posts')
          .orderBy('ts', descending: true).limit(50).get().then((q) {
            setS(() => posts = q.docs.map((d) => d.data()).toList());
          }).catchError((_) {});
      }
      return ListView(padding: const EdgeInsets.all(16), children: [
        ElevatedButton(onPressed: () => nameDialog('اكتب منشورك أو سؤالك',
          (v) async {
            final post = {'text': v, 'name': username ?? driverName ?? 'سائق',
              'car': '$brand $model $year',
              'ts': DateTime.now().millisecondsSinceEpoch};
            setS(() => posts = [post, ...posts]);
            try {
              await FirebaseFirestore.instance.collection('posts').add(post);
            } catch (_) {}
          }), style: ElevatedButton.styleFrom(backgroundColor: gold,
            foregroundColor: Colors.black),
          child: const Text('انشر سيارتك أو اسأل')),
        const SizedBox(height: 14),
        if (posts.isEmpty) const Text('بعد ما أكو منشورات، كن أول واحد.',
          style: TextStyle(color: muted)),
        ...posts.map((p) => card(Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${p['name']} • ${p['car']}',
            style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6), Text('${p['text']}',
            style: const TextStyle(fontSize: 16)),
        ]))),
      ]);
    });
  }
  Widget newsPage() {
    var items = <String>[];
    var started = false;
    return StatefulBuilder(builder: (ctx, setS) {
      if (!started) {
        started = true;
        () async {
          try {
            final client = HttpClient();
            final req = await client.getUrl(Uri.parse(
              'https://news.google.com/rss/search?q=${Uri.encodeComponent('سيارات')}&hl=ar&gl=IQ&ceid=IQ:ar'));
            final res = await req.close();
            final xml = await res.transform(utf8.decoder).join();
            final titles = RegExp(r'<title>(?:<!\[CDATA\[)?(.*?)(?:\]\]>)?</title>')
              .allMatches(xml).map((m) => m.group(1)!)
              .where((t) => t.length > 15).take(25).toList();
            setS(() => items = titles);
          } catch (_) { setS(() => items = ['ما كدرت أجيب الأخبار، تأكد من النت.']); }
        }();
      }
      return ListView(padding: const EdgeInsets.all(16), children: [
        if (items.isEmpty) const Center(child: CircularProgressIndicator(color: gold)),
        ...items.map((t) => card(Row(children: [
          const Icon(Icons.newspaper, color: gold),
          const SizedBox(width: 10),
          Expanded(child: Text(t, style: const TextStyle(fontSize: 16))),
        ]))),
      ]);
    });
  }
  Widget galleryPage() {
    final c = TextEditingController(text: '$brand $model');
    var imgUrl = '', info = '', busy = false;
    return StatefulBuilder(builder: (ctx, setS) =>
      ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: c, decoration: const InputDecoration(
          hintText: 'اسم السيارة، مثال Kia Cerato',
          border: OutlineInputBorder())),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: busy ? null : () async {
          setS(() => busy = true);
          try {
            final client = HttpClient();
            final req = await client.getUrl(Uri.parse(
              'https://en.wikipedia.org/w/api.php?action=query&prop=pageimages|extracts&exintro&explaintext&pithumbsize=900&format=json&titles=${Uri.encodeComponent(c.text)}'));
            req.headers.set('User-Agent', 'ma-tinsaha-app');
            final res = await req.close();
            final j = jsonDecode(await res.transform(utf8.decoder).join());
            final page = (j['query']['pages'] as Map).values.first;
            setS(() { imgUrl = page['thumbnail']?['source'] ?? '';
              info = page['extract'] ?? 'ما لگيت معلومات، جرّب الاسم بالإنجليزي.';
              busy = false; });
          } catch (_) { setS(() { info = 'ما كدرت أجيب الصورة.'; busy = false; }); }
        }, style: ElevatedButton.styleFrom(backgroundColor: gold,
          foregroundColor: Colors.black),
          child: Text(busy ? 'دا أبحث...' : 'اعرض السيارة')),
        const SizedBox(height: 16),
        if (imgUrl.isNotEmpty) ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.network(imgUrl, fit: BoxFit.cover)),
        const SizedBox(height: 12),
        if (info.isNotEmpty) card(Text(info,
          style: const TextStyle(fontSize: 15, height: 1.6))),
      ]));
  }
  Future<void> sos() async {
    try {
      final pos = await Geolocator.getCurrentPosition();
      final link = 'https://maps.google.com/?q=${pos.latitude},${pos.longitude}';
      await launchUrl(Uri.parse(
        'https://wa.me/?text=${Uri.encodeComponent('أحتاج مساعدة، موقعي: $link')}'),
        mode: LaunchMode.externalApplication);
    } catch (_) { snack('فعّل إذن الموقع حتى أرسل موقعك'); }
  }
  void moreMenu() {
    final items = <List<dynamic>>[
      ['معلومات سيارة', Icons.info, () => openPage('معلومات السيارات',
        toolPage('مثال: كيا سيراتو 2014', 'انطيني مواصفات ومحرك وتجهيزات وفروقات فئات هاي السيارة:'))],
      ['مقارنة سيارات', Icons.compare, () => openPage('مقارنة السيارات',
        toolPage('مثال: سيراتو 2014 لو إلنترا 2014', 'قارن بالأداء والمواصفات والتجهيزات والتقنيات والأسعار التقريبية بالعراق:'))],
      ['تشخيص عطل', Icons.healing, () => openPage('تشخيص الأعطال',
        toolPage('الأعراض أو رمز العطل، مثال P0300', 'شخّص هالعطل: الأسباب المحتملة مرتبة، الفحص، والحلول والتكلفة التقريبية:'))],
      ['أسعار السيارات', Icons.sell, () => openPage('أسعار السيارات',
        toolPage('الموديل والسنة والحالة', 'انطيني سعر تقريبي جديد ومستعمل بالسوق العراقي وقارن حسب الحالة:'))],
      ['مساعد الشراء', Icons.shopping_cart, () => openPage('مساعد الشراء',
        toolPage('ميزانيتك واحتياجك، مثال: 15 مليون، عائلية واقتصادية', 'ساعدني أختار سيارة مناسبة وقارن الخيارات:'))],
      ['تعرف بالصورة', Icons.photo_camera, recognizeCar],
      ['المعرض', Icons.photo_library, () => openPage('معرض السيارات', galleryPage())],
      ['المجتمع', Icons.people, () => openPage('مجتمع السيارات', communityPage())],
      ['الأخبار', Icons.newspaper, () => openPage('أخبار السيارات', newsPage())],
      ['المرآب', Icons.garage, () => openPage('المرآب الشخصي', garagePage())],
      ['المكتبة الخرافية', Icons.auto_stories, () => openPage('المكتبة الخرافية', megaHubPage())],
      ['تحليلات مصاريفك', Icons.bar_chart, () => openPage('تحليلات مصاريفك', analyticsPage())],
      ['التايرات والبطارية', Icons.tire_repair, () => openPage('التايرات', tiresPage())],
      ['سواقة آمنة', Icons.shield, () => openPage('سواقة آمنة', safeDrivePage())],
      ['شاشة السيارة', Icons.directions_car, () => openPage('شاشة السيارة', carScreenPage())],
      ['عقل السيارة', Icons.psychology, () => openPage('عقل سيارتك', brainPage())],
      ['محفظة السيارة', Icons.wallet, () => openPage('محفظة السيارة', walletPage())],
      ['ذاكرة الرحلات', Icons.route, () => openPage('ذاكرة الرحلات', tripsPage())],
      ['وضع القافلة', Icons.groups, () => openPage('وضع القافلة', convoyPage())],
      ['داش كام', Icons.videocam, () => openPage('داش كام ذكية', dashcamPage())],
      ['المظهر والخلفية', Icons.palette, () => openPage('المظهر والخلفية', appearancePage())],
      ['فحص الشاصي', Icons.qr_code, () => openPage('فحص رقم الشاصي', vinPage())],
      ['ستوري سيارتي', Icons.camera_alt, postStory],
      ['طوارئ SOS', Icons.sos, sos],
    ];
    openPage('كل خدمات السيارات', GridView.count(
      padding: const EdgeInsets.all(16), crossAxisCount: 3,
      mainAxisSpacing: 12, crossAxisSpacing: 12,
      children: items.map((it) => InkWell(
        onTap: () { Navigator.pop(context); (it[2] as Function)(); },
        child: Container(decoration: BoxDecoration(color: cardC,
          borderRadius: BorderRadius.circular(18)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(it[1] as IconData, color: gold, size: 34),
            const SizedBox(height: 8),
            Text(it[0] as String, textAlign: TextAlign.center),
          ])))).toList()));
  }
  static const allBrands = [
    'BAW|BAW|baw.com','CEVO|CEVO|cevo.com','DFSK|DFSK|dfsk.com',
    'GAZ|GAZ|gaz.ru','GWM|GWM|gwm-global.com','أفاتر|Avatr|avatr.com',
    'أومودا|Omoda|omoda.com','إكس بانغ|XPeng|xpeng.com','إكسيد|Exeed|exeedcars.com',
    'إنفينيتي|Infiniti|infiniti.com','إيران خودرو|Iran Khodro|ikco.ir',
    'أستون مارتن|Aston Martin|astonmartin.com','ألفا روميو|Alfa Romeo|alfaromeo.com',
    'أم هيرو|M-Hero|m-hero.com','أوبل|Opel|opel.com','تويوتا|Toyota|toyota.com',
    'جاك|JAC|jacmotors.com','جاكوار|Jaguar|jaguar.com','جايكو|Jaecoo|jaecoo.com',
    'جنيسس|Genesis|genesis.com','جيتور|Jetour|jetour.com','جيلي|Geely|geely.com',
    'جيب|Jeep|jeep.com','بي إم دبليو|BMW|bmw.com','بي واي دي|BYD|byd.com',
    'بيجو|Peugeot|peugeot.com','بولاريس|Polaris|polaris.com','بونتياك|Pontiac|gm.com',
    'بويك|Buick|buick.com','تسلا|Tesla|tesla.com','تانك|Tank|tank.com',
    'أودي|Audi|audi.com','أورا|Ora|ora.com','بايك|BAIC|baic.com',
    'بروتون|Proton|proton.com','بوجاتي|Bugatti|bugatti.com','بورش|Porsche|porsche.com',
    'جينبي|Jinbei|jinbei.com','دادي أوتو|Dadi|dadi.com','دايهاتسو|Daihatsu|daihatsu.com',
    'دايو|Daewoo|daewoo.com','دودج|Dodge|dodge.com','دونج فينج|Dongfeng|dongfeng.com',
    'ديبال|Deepal|deepal.com','دينزا|Denza|denza.com','رام|Ram|ramtrucks.com',
    'روكس|Rox|rox.com','رولز رويس|Rolls-Royce|rolls-roycemotorcars.com',
    'رووي|Roewe|roewe.com','رينو|Renault|renault.com',
    'رينو سامسونج|Renault Samsung|renault.com','زوتي|Zotye|zotye.com',
    'زيكر|Zeekr|zeekr.com','زيمر|Zimmer|zimmer.com','ساب|Saab|saab.com',
    'ساتورن|Saturn|gm.com','سانغ يونغ|SsangYong|ssangyong.com',
    'سايبا|Saipa|saipacorp.com','سايون|Scion|toyota.com','سكودا|Skoda|skoda-auto.com',
    'سمارت|Smart|smart.com','سوئيست|Soueast|soueast.com','سوبارو|Subaru|subaru.com',
    'سوزوكي|Suzuki|suzuki.com','سي إف موتو|CFMoto|cfmoto.com','سيات|Seat|seat.com',
    'سيتروين|Citroen|citroen.com','سي ام سي|CMC|cmc.com','شانجان|Changan|changan.com',
    'شاومي|Xiaomi|mi.com','شيري|Chery|chery.com','شفروليه|Chevrolet|chevrolet.com',
    'فاندرهول|Vanderhall|vanderhall.com','فاو|FAW|faw.com','فراري|Ferrari|ferrari.com',
    'فوتون|Foton|foton.com','فورثينج|Forthing|forthing.com','فورد|Ford|ford.com',
    'فولفو|Volvo|volvo.com','فولكسفاغن|Volkswagen|vw.com','فويا|Voyah|voyah.com',
    'فيات|Fiat|fiat.com','فين فاست|VinFast|vinfast.com','كاديلاك|Cadillac|cadillac.com',
    'كاري|Karry|karry.com','كاوازاكي|Kawasaki|kawasaki.com','كاويي|Kaiyi|kaiyi.com',
    'كايي|Kaiyi|kaiyi.com','كرايسلر|Chrysler|chrysler.com','كيا|Kia|kia.com',
    'كينغ لونغ|King Long|kinglong.com','لادا|Lada|lada.ru',
    'لامبورغيني|Lamborghini|lamborghini.com','لاند روفر|Land Rover|landrover.com',
    'لكزس|Lexus|lexus.com','ليفان|Lifan|lifan.com','لينك أند كو|Lynk & Co|lynkco.com',
    'لينكولن|Lincoln|lincoln.com','مازدا|Mazda|mazda.com','مازيراتي|Maserati|maserati.com',
    'ماكسس|Maxus|maxus.com','مايباخ|Maybach|mercedes-benz.com',
    'مرسيدس بنز|Mercedes-Benz|mercedes-benz.com','مكلارين|McLaren|mclaren.com',
    'موريس|Morris|morris.com','ميتسوبيشي|Mitsubishi|mitsubishi.com',
    'ميتسوكا|Mitsuoka|mitsuoka.com','ميركوري|Mercury|ford.com','ميني|Mini|mini.com',
    'نيتا|Neta|neta.com','نيسان|Nissan|nissan.com','نيو|Nio|nio.com',
    'هافال|Haval|haval.com','هافي|Hafei|hafei.com','هاوتاي|Hawtai|hawtai.com',
    'هايجر|Higer|higer.com','همر|Hummer|gmc.com','هوانغهاي|Huanghai|huanghai.com',
    'هوندا|Honda|honda.com','هونشي|Hongqi|hongqi.com','هيبتيك|Hyptec|hyptec.com',
    'هيما|Haima|haima.com','هينو|Hino|hino.com','هيونداي|Hyundai|hyundai.com',
    'واز|UAZ|uaz.ru','ولينج|Wuling|wuling.com','يانغوانغ|Yangwang|yangwang.com',
    'إم جي|MG|mgmotor.com','جي إم سي|GMC|gmc.com','إيسوزو|Isuzu|isuzu.com',
    'سامند|Samand|ikco.ir','أخرى|Other|',
  ];
  Widget brandLogo(String domain, String name) => Container(
    width: 72, height: 52, padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(color: Colors.white,
      borderRadius: BorderRadius.circular(12)),
    child: domain.isEmpty
      ? const Icon(Icons.directions_car, color: Colors.black)
      : Image.network('https://logo.clearbit.com/$domain',
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Center(child: Text(
            name.split(' ').first,
            style: const TextStyle(color: Colors.black,
              fontWeight: FontWeight.bold, fontSize: 12)))));
  void pickBrand(void Function(String ar, String en) f) {
    var query = '';
    openPage('اختر شركة السيارة', StatefulBuilder(
      builder: (ctx, setS) {
        final list = allBrands.where((b) =>
          b.toLowerCase().contains(query.toLowerCase())).toList();
        return Column(children: [
          Padding(padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(hintText: 'ابحث هنا',
                prefixIcon: Icon(Icons.search, color: gold),
                border: OutlineInputBorder()),
              onChanged: (v) => setS(() => query = v))),
          Expanded(child: ListView.builder(itemCount: list.length,
            itemBuilder: (_, i) {
              final p = list[i].split('|');
              return ListTile(
                leading: brandLogo(p[2], p[1]),
                title: Text(p[0], style: const TextStyle(
                  fontSize: 19, fontWeight: FontWeight.bold)),
                subtitle: Text(p[1],
                  style: TextStyle(color: muted)),
                onTap: () { Navigator.pop(context); f(p[0], p[1]); });
            })),
        ]);
      }));
  }
  Future<void> pickModel(String en, void Function(String) f) async {
    snack('دا أجيب موديلات $en كلها...');
    var list = <String>[];
    try {
      final client = HttpClient();
      final req = await client.getUrl(Uri.parse(
        'https://vpic.nhtsa.dot.gov/api/vehicles/GetModelsForMake/${Uri.encodeComponent(en)}?format=json'));
      final res = await req.close();
      final j = jsonDecode(await res.transform(utf8.decoder).join());
      list = (j['Results'] as List)
        .map((r) => '${r['Model_Name']}').toSet().toList()..sort();
    } catch (_) {}
    if (list.isEmpty) list = models[brand] ?? ['أخرى'];
    var query = '';
    openPage('موديلات $en (${list.length})', StatefulBuilder(
      builder: (ctx, setS) {
        final shown = list.where((m) =>
          m.toLowerCase().contains(query.toLowerCase())).toList();
        return Column(children: [
          Padding(padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(hintText: 'ابحث عن موديل',
                prefixIcon: Icon(Icons.search, color: gold),
                border: OutlineInputBorder()),
              onChanged: (v) => setS(() => query = v))),
          Expanded(child: ListView.builder(itemCount: shown.length,
            itemBuilder: (_, i) => ListTile(
              leading: const Icon(Icons.directions_car, color: gold),
              title: Text(shown[i], style: const TextStyle(fontSize: 18)),
              onTap: () { Navigator.pop(context); f(shown[i]); }))),
        ]);
      }));
  }
  // ===== النسخة الخرافية: مظهر، سيارة، ذكاء =====
  Future<void> pickWallpaper() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery, imageQuality: 80);
    if (x == null) return;
    final b = await x.readAsBytes();
    setState(() => wallpaper64 = base64Encode(b));
    _save(); snack('صارت خلفيتك، شوف شاشة السيارة');
  }
  Widget appearancePage() => ListView(padding: const EdgeInsets.all(16),
    children: [
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('المظهر الفخم', style: TextStyle(fontSize: 20,
          fontWeight: FontWeight.bold, color: gold)),
        const SizedBox(height: 8),
        const Text('النهاري زجاجي سمائي فاتح، والليلي أسود ونيلي غامق.'),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: ElevatedButton.icon(
            onPressed: () { nightN.value = false; setState(() {}); _save(); },
            icon: const Icon(Icons.light_mode),
            label: const Text('نهاري سمائي'))),
          const SizedBox(width: 8),
          Expanded(child: ElevatedButton.icon(
            onPressed: () { nightN.value = true; setState(() {}); _save(); },
            icon: const Icon(Icons.dark_mode),
            label: const Text('ليلي نيلي'))),
        ]),
        SwitchListTile(title: const Text('يتبدل وحده ويا الوقت'),
          subtitle: const Text('سمائي بالنهار، نيلي بالليل'),
          value: autoTheme,
          onChanged: (v) { setState(() => autoTheme = v); applyAutoTheme(); _save(); }),
      ])),
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('خلفية شاشة السيارة', style: TextStyle(fontSize: 20,
          fontWeight: FontWeight.bold, color: gold)),
        const SizedBox(height: 8),
        const Text('أي صورة تعجبك من الاستوديو تصير خلفية شاشة سيارتك ووضع السواقة.'),
        const SizedBox(height: 12),
        if (wallpaper64 != null) ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(base64Decode(wallpaper64!),
            height: 160, width: double.infinity, fit: BoxFit.cover)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: ElevatedButton.icon(onPressed: pickWallpaper,
            icon: const Icon(Icons.wallpaper),
            label: const Text('اختار خلفية'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(
            onPressed: () { setState(() => wallpaper64 = null); _save(); },
            icon: const Icon(Icons.delete_outline),
            label: const Text('شيلها'))),
        ]),
      ])),
    ]);
  void applyAutoTheme() {
    if (!autoTheme) return;
    final h = DateTime.now().hour;
    nightN.value = h < 6 || h >= 18;
  }
  Future<List<String>> bondedDevices() async {
    try {
      final r = await carChannel.invokeListMethod<String>('bonded');
      return r ?? [];
    } catch (_) { return []; }
  }
  Future<void> chooseCarBluetooth() async {
    final list = await bondedDevices();
    if (list.isEmpty) {
      snack('ما لگيت أجهزة مقترنة، اقرن تلفونك ببلوتوث السيارة أول مرة من إعدادات التلفون');
      return;
    }
    pick('بلوتوث سيارتك يا هو؟', list, (v) async {
      setState(() => carBtName = v);
      try { await carChannel.invokeMethod('watchCar', {'name': v}); } catch (_) {}
      snack('تمام، من يتصل بـ $v يفتح وضع السيارة وحده');
    });
  }
  Widget carScreenPage() => Stack(fit: StackFit.expand, children: [
    if (wallpaper64 != null) Image.memory(base64Decode(wallpaper64!),
      fit: BoxFit.cover),
    Container(decoration: BoxDecoration(gradient: LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Colors.black.withOpacity(.25),
        const Color(0xFF0A1030).withOpacity(.88)]))),
    SafeArea(child: Padding(padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.directions_car, color: gold, size: 34),
          const SizedBox(width: 10),
          Expanded(child: Text('$brand $model',
            style: const TextStyle(color: Colors.white, fontSize: 26,
              fontWeight: FontWeight.bold))),
          IconButton(onPressed: pickWallpaper,
            icon: const Icon(Icons.wallpaper, color: Colors.white)),
        ]),
        Text(carBtName == null
            ? 'اربط بلوتوث سيارتك حتى يفتح هذا الوضع وحده من تصعد'
            : 'مربوط على: $carBtName',
          style: const TextStyle(color: Colors.white70, fontSize: 16)),
        const SizedBox(height: 14),
        Wrap(spacing: 8, children: [
          ElevatedButton.icon(onPressed: chooseCarBluetooth,
            icon: const Icon(Icons.bluetooth),
            label: const Text('اربط بلوتوث السيارة')),
          OutlinedButton.icon(onPressed: () => setState(() => tab = 3),
            icon: const Icon(Icons.map, color: Colors.white),
            label: const Text('الخريطة',
              style: TextStyle(color: Colors.white))),
        ]),
        const Spacer(),
        const Text('مساعدينك وياك، دوس واحجي',
          style: TextStyle(color: Colors.white, fontSize: 22,
            fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (var pi = 0; pi < personas.length; pi++)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(.16),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: gold))),
              onPressed: () { setState(() { persona = pi; tab = 4; }); mic(); },
              icon: const Icon(Icons.mic), label: Text(personas[pi]['name'] as String)),
        ]),
        const SizedBox(height: 18),
      ]))),
  ]);
  Widget brainPage() {
    final perKm = odo == null || odo == 0 ? 0 : (totalExp / odo!).round();
    final fuelPer100 = fuelKm == 0 ? 0 : (fuelLiters * 100 / fuelKm);
    return ListView(padding: const EdgeInsets.all(16), children: [
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('عقل سيارتك', style: TextStyle(fontSize: 22,
          fontWeight: FontWeight.bold, color: gold)),
        const SizedBox(height: 10),
        Text('صرفها التقريبي: ${fuelPer100.toStringAsFixed(1)} لتر لكل 100 كم'),
        Text('كلفة الكيلومتر عليك: $perKm دينار'),
        Text('صحتها هسه: $health/100'),
        Text('أقرب شي جايها: $nearest'),
        const SizedBox(height: 8),
        Text(health < 60
          ? 'توقعي: إذا أجلت الصيانة راح تزيد الكلفة، سوّي الأقرب أول.'
          : 'توقعي: وضعها مستقر، بس راقب $nearest.'),
      ])),
      bigBtn('تشخيص صوت المحرك', () => openPage(
        'تشخيص صوت المحرك', engineSoundPage())),
      bigBtn('فحص قبل الشراء', () => openPage(
        'فحص قبل الشراء', preBuyPage())),
    ]);
  }
  Widget engineSoundPage() => ListView(padding: const EdgeInsets.all(16),
    children: [
      card(const Text('شغّل المحرك، قرّب التلفون، ودوس المايك واحجي شنو تسمع: طقطقة، صفير، رجفة، لو صوت طبيعي. المساعد يحلل وينطيك الاحتمالات مرتبة.')),
      ElevatedButton.icon(onPressed: () {
          setState(() => tab = 4);
          ask('عندي صوت غريب بالمحرك، اسألني عنه وحلله وياي خطوة خطوة');
        },
        icon: const Icon(Icons.graphic_eq),
        label: const Text('ابدأ تحليل الصوت')),
    ]);
  Widget preBuyPage() {
    final items = ['صوت المحرك بارد وحار','دخان العادم ولونه',
      'تسريب دهن أو مي','الگير يبدل بنعومة','البريك والستيرن',
      'التايرات وتاريخهن','الصبغ والحوادث','الكهربائيات والتبريد',
      'السنوية والرقم والشاصي'];
    return StatefulBuilder(builder: (ctx, setS) =>
      ListView(padding: const EdgeInsets.all(16), children: [
        const Text('علّم على كل شغلة تفحصها، وبنهايتها اطلب التقييم.',
          style: TextStyle(fontSize: 17)),
        const SizedBox(height: 10),
        for (final it in items) CheckboxListTile(
          title: Text(it), value: preBuy.contains(it),
          onChanged: (v) => setS(() =>
            v == true ? preBuy.add(it) : preBuy.remove(it))),
        ElevatedButton.icon(onPressed: () {
            setState(() => tab = 4);
            ask('فحصت سيارة للشراء وكملت ${preBuy.length} من ${items.length} فحوصات: ${preBuy.join('، ')}. قيّملي الشراء وشنو بعد أفحص وشنو أتفاوض عليه');
          },
          icon: const Icon(Icons.fact_check),
          label: const Text('انطيني التقييم')),
      ]));
  }
  Widget walletPage() => ListView(padding: const EdgeInsets.all(16),
    children: [
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('محفظة السيارة', style: TextStyle(fontSize: 22,
          fontWeight: FontWeight.bold, color: gold)),
        const SizedBox(height: 8),
        Text('السنوية: ${daysLeft(sanawiya)}'),
        Text('الإجازة: ${daysLeft(ijaza)}'),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: [
          OutlinedButton(onPressed: () => pickDate(true),
            child: const Text('تاريخ السنوية')),
          OutlinedButton(onPressed: () => pickDate(false),
            child: const Text('تاريخ الإجازة')),
          OutlinedButton.icon(onPressed: () async {
              final x = await ImagePicker().pickImage(
                source: ImageSource.gallery, imageQuality: 75);
              if (x == null) return;
              final b = await x.readAsBytes();
              setState(() => docs64.add(base64Encode(b))); _save();
            }, icon: const Icon(Icons.add_a_photo),
            label: const Text('ضيف وثيقة')),
        ]),
      ])),
      if (docs64.isNotEmpty) GridView.builder(shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, crossAxisSpacing: 10, mainAxisSpacing: 10),
        itemCount: docs64.length,
        itemBuilder: (_, i) => ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(base64Decode(docs64[i]), fit: BoxFit.cover))),
    ]);
  Widget tripsPage() => ListView(padding: const EdgeInsets.all(16),
    children: [
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('ذاكرة الرحلات', style: TextStyle(fontSize: 22,
          fontWeight: FontWeight.bold, color: gold)),
        const SizedBox(height: 8),
        Text(tripStart == null ? 'ما عندك رحلة مشتغلة هسه.'
          : 'رحلتك مشتغلة من ${tripStart!.hour}:${tripStart!.minute.toString().padLeft(2, '0')}'),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: ElevatedButton.icon(
            onPressed: () { setState(() => tripStart = DateTime.now()); _save(); },
            icon: const Icon(Icons.play_arrow),
            label: const Text('ابدأ رحلة'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(onPressed: () {
              if (tripStart == null) return;
              final mins = DateTime.now().difference(tripStart!).inMinutes;
              setState(() {
                trips.add('رحلة $mins دقيقة، ${DateTime.now().day}/${DateTime.now().month}');
                tripStart = null;
              }); _save();
            }, icon: const Icon(Icons.stop),
            label: const Text('انهيها'))),
        ]),
      ])),
      for (final t in trips.reversed) card(Text(t)),
    ]);
  Widget convoyPage() => ListView(padding: const EdgeInsets.all(16),
    children: [
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('وضع القافلة', style: TextStyle(fontSize: 22,
          fontWeight: FontWeight.bold, color: gold)),
        const SizedBox(height: 8),
        const Text('سوّي قافلة وشارك رمزها ويا ربعك، وكل واحد يشارك موقعه حتى تشوفون بعضكم وما يضيع أحد بالطريق.'),
        const SizedBox(height: 10),
        Text('رمز قافلتك: ${convoyCode ?? 'بعد ما سويت'}',
          style: const TextStyle(fontSize: 18, color: gold)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: [
          ElevatedButton.icon(onPressed: () {
              setState(() => convoyCode =
                '${1000 + Random().nextInt(9000)}'); _save();
            }, icon: const Icon(Icons.group_add),
            label: const Text('سوّي قافلة')),
          OutlinedButton.icon(onPressed: sos,
            icon: const Icon(Icons.share_location),
            label: const Text('شارك موقعي')),
          OutlinedButton.icon(onPressed: () => setState(() => tab = 3),
            icon: const Icon(Icons.map), label: const Text('افتح الخريطة')),
        ]),
      ])),
    ]);
  Widget dashcamPage() => ListView(padding: const EdgeInsets.all(16),
    children: [
      card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('داش كام ذكية', style: TextStyle(fontSize: 22,
          fontWeight: FontWeight.bold, color: gold)),
        const SizedBox(height: 8),
        const Text('صوّر الطريق بالكاميرا، وإذا صار شي دوس طوارئ حتى ينشارك موقعك فوراً. المقاطع تنحفظ بمعرض تلفونك.'),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: ElevatedButton.icon(onPressed: () async {
              await ImagePicker().pickVideo(source: ImageSource.camera);
            }, icon: const Icon(Icons.videocam),
            label: const Text('شغّل الكاميرا'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(onPressed: sos,
            icon: const Icon(Icons.sos), label: const Text('طوارئ'))),
        ]),
      ])),
    ]);
  static const faultCodes = [
    "P0100 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0101 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0102 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0103 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0104 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0105 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0106 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0107 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0108 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0109 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0110 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0111 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0112 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0113 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0114 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0115 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0116 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0117 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0118 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0119 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0120 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0121 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0122 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0123 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0124 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0125 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0126 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0127 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0128 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0129 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0130 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0131 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0132 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0133 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0134 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0135 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0136 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0137 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0138 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0139 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0140 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0141 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0142 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0143 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0144 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0145 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0146 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0147 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0148 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0149 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0150 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0151 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0152 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0153 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0154 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0155 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0156 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0157 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0158 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0159 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0160 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0161 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0162 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0163 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0164 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0165 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0166 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0167 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0168 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0169 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0170 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0171 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0172 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0173 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0174 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0175 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0176 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0177 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0178 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0179 | حساسات الهوا والبانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0200 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0201 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0202 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0203 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0204 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0205 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0206 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0207 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0208 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0209 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0210 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0211 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0212 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0213 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0214 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0215 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0216 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0217 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0218 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0219 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0220 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0221 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0222 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0223 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0224 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0225 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0226 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0227 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0228 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0229 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0230 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0231 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0232 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0233 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0234 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0235 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0236 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0237 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0238 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0239 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0240 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0241 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0242 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0243 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0244 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0245 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0246 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0247 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0248 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0249 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0250 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0251 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0252 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0253 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0254 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0255 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0256 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0257 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0258 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0259 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0260 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0261 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0262 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0263 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0264 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0265 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0266 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0267 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0268 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0269 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0270 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0271 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0272 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0273 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0274 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0275 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0276 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0277 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0278 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0279 | البخاخات وضغط البانزين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0300 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0301 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0302 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0303 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0304 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0305 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0306 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0307 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0308 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0309 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0310 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0311 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0312 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0313 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0314 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0315 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0316 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0317 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0318 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0319 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0320 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0321 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0322 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0323 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0324 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0325 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0326 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0327 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0328 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0329 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0330 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0331 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0332 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0333 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0334 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0335 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0336 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0337 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0338 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0339 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0340 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0341 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0342 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0343 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0344 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0345 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0346 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0347 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0348 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0349 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0350 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0351 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0352 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0353 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0354 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0355 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0356 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0357 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0358 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0359 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0360 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0361 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0362 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0363 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0364 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0365 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0366 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0367 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0368 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0369 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0370 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0371 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0372 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0373 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0374 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0375 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0376 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0377 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0378 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0379 | الإشعال والبلكات والكويلات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0400 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0401 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0402 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0403 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0404 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0405 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0406 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0407 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0408 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0409 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0410 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0411 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0412 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0413 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0414 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0415 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0416 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0417 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0418 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0419 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0420 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0421 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0422 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0423 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0424 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0425 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0426 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0427 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0428 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0429 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0430 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0431 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0432 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0433 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0434 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0435 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0436 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0437 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0438 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0439 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0440 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0441 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0442 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0443 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0444 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0445 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0446 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0447 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0448 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0449 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0450 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0451 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0452 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0453 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0454 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0455 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0456 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0457 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0458 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0459 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0460 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0461 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0462 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0463 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0464 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0465 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0466 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0467 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0468 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0469 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0470 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0471 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0472 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0473 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0474 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0475 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0476 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0477 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0478 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0479 | البيئة والكاتم وحساس الأوكسجين | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0500 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0501 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0502 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0503 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0504 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0505 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0506 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0507 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0508 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0509 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0510 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0511 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0512 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0513 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0514 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0515 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0516 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0517 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0518 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0519 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0520 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0521 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0522 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0523 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0524 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0525 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0526 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0527 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0528 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0529 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0530 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0531 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0532 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0533 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0534 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0535 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0536 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0537 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0538 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0539 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0540 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0541 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0542 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0543 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0544 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0545 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0546 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0547 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0548 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0549 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0550 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0551 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0552 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0553 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0554 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0555 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0556 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0557 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0558 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0559 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0560 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0561 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0562 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0563 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0564 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0565 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0566 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0567 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0568 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0569 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0570 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0571 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0572 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0573 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0574 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0575 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0576 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0577 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0578 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0579 | السرعة والخمول والثروتل | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0600 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0601 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0602 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0603 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0604 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0605 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0606 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0607 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0608 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0609 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0610 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0611 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0612 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0613 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0614 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0615 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0616 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0617 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0618 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0619 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0620 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0621 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0622 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0623 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0624 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0625 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0626 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0627 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0628 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0629 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0630 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0631 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0632 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0633 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0634 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0635 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0636 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0637 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0638 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0639 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0640 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0641 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0642 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0643 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0644 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0645 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0646 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0647 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0648 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0649 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0650 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0651 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0652 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0653 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0654 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0655 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0656 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0657 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0658 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0659 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0660 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0661 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0662 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0663 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0664 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0665 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0666 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0667 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0668 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0669 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0670 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0671 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0672 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0673 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0674 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0675 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0676 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0677 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0678 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0679 | كمبيوتر السيارة والدوائر الكهربائية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0700 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0701 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0702 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0703 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0704 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0705 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0706 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0707 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0708 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0709 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0710 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0711 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0712 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0713 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0714 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0715 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0716 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0717 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0718 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0719 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0720 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0721 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0722 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0723 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0724 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0725 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0726 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0727 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0728 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0729 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0730 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0731 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0732 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0733 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0734 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0735 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0736 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0737 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0738 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0739 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0740 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0741 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0742 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0743 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0744 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0745 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0746 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0747 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0748 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0749 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0750 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0751 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0752 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0753 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0754 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0755 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0756 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0757 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0758 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0759 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0760 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0761 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0762 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0763 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0764 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0765 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0766 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0767 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0768 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0769 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0770 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0771 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0772 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0773 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0774 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0775 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0776 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0777 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0778 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0779 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0800 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0801 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0802 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0803 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0804 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0805 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0806 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0807 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0808 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0809 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0810 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0811 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0812 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0813 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0814 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0815 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0816 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0817 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0818 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0819 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0820 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0821 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0822 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0823 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0824 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0825 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0826 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0827 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0828 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0829 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0830 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0831 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0832 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0833 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0834 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0835 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0836 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0837 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0838 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0839 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0840 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0841 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0842 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0843 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0844 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0845 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0846 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0847 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0848 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0849 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0850 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0851 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0852 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0853 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0854 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0855 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0856 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0857 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0858 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0859 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0860 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0861 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0862 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0863 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0864 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0865 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0866 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0867 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0868 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0869 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0870 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0871 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0872 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0873 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0874 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0875 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0876 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0877 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0878 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0879 | الگير ونقل الحركة | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0900 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0901 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0902 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0903 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0904 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0905 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0906 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0907 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0908 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0909 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0910 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0911 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0912 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0913 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0914 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0915 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0916 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0917 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0918 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0919 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0920 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0921 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0922 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0923 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0924 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0925 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0926 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0927 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0928 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0929 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0930 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0931 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0932 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0933 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0934 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0935 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0936 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0937 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0938 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0939 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0940 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0941 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0942 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0943 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0944 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0945 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0946 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0947 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0948 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0949 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0950 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0951 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0952 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0953 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0954 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0955 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0956 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0957 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0958 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0959 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0960 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0961 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0962 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0963 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0964 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0965 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0966 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0967 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0968 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0969 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0970 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0971 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0972 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0973 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0974 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0975 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0976 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0977 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0978 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0979 | أنظمة مساعدة وكلتش | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A00 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A01 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A02 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A03 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A04 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A05 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A06 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A07 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A08 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A09 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A10 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A11 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A12 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A13 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A14 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A15 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A16 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A17 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A18 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A19 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A20 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A21 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A22 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A23 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A24 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A25 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A26 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A27 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A28 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A29 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A30 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A31 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A32 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A33 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A34 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A35 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A36 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A37 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A38 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A39 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A40 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A41 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A42 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A43 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A44 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A45 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A46 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A47 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A48 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A49 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A50 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A51 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A52 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A53 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A54 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A55 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A56 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A57 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A58 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A59 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A60 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A61 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A62 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A63 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A64 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A65 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A66 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A67 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A68 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A69 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A70 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A71 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A72 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A73 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A74 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A75 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A76 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A77 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A78 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "P0A79 | الهايبرد والبطارية | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0000 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0001 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0002 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0003 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0004 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0005 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0006 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0007 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0008 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0009 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0010 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0011 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0012 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0013 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0014 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0015 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0016 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0017 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0018 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0019 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0020 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0021 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0022 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0023 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0024 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0025 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0026 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0027 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0028 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0029 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0030 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0031 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0032 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0033 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0034 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0035 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0036 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0037 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0038 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0039 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0040 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0041 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0042 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0043 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0044 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0045 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0046 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0047 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0048 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0049 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0050 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0051 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0052 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0053 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0054 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0055 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0056 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0057 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0058 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0059 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0060 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0061 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0062 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0063 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0064 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0065 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0066 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0067 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0068 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0069 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0070 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0071 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0072 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0073 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0074 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0075 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0076 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0077 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0078 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "C0079 | الفرامل وABS | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0000 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0001 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0002 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0003 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0004 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0005 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0006 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0007 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0008 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0009 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0010 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0011 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0012 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0013 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0014 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0015 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0016 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0017 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0018 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0019 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0020 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0021 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0022 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0023 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0024 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0025 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0026 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0027 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0028 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0029 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0030 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0031 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0032 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0033 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0034 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0035 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0036 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0037 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0038 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0039 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0040 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0041 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0042 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0043 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0044 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0045 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0046 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0047 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0048 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0049 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0050 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0051 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0052 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0053 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0054 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0055 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0056 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0057 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0058 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0059 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0060 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0061 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0062 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0063 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0064 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0065 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0066 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0067 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0068 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0069 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0070 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0071 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0072 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0073 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0074 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0075 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0076 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0077 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0078 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "B0079 | البدي والإيرباك | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0000 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0001 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0002 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0003 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0004 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0005 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0006 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0007 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0008 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0009 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0010 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0011 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0012 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0013 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0014 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0015 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0016 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0017 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0018 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0019 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0020 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0021 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0022 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0023 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0024 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0025 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0026 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0027 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0028 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0029 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0030 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0031 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0032 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0033 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0034 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0035 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0036 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0037 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0038 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0039 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0040 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0041 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0042 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0043 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0044 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0045 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0046 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0047 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0048 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0049 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0050 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0051 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0052 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0053 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0054 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0055 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0056 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0057 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0058 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0059 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0060 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0061 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0062 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0063 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0064 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0065 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0066 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0067 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0068 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0069 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0070 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0071 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0072 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0073 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0074 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0075 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0076 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0077 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0078 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
    "U0079 | شبكة الاتصال بين الكمبيوترات | افحص الفيش والأسلاك أول، بعدين الحساس نفسه، ولا تبدل قطع قبل التأكد بالفحص",
  ];
  static const carDictionary = [
    "المحرك | شنو هو: قلب السيارة يحول البانزين لحركة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "المحرك | علامات عطله: قلب السيارة يحول البانزين لحركة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "المحرك | شوكت يتبدل: قلب السيارة يحول البانزين لحركة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "المحرك | نصيحة صيانته: قلب السيارة يحول البانزين لحركة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الگير | شنو هو: ينقل قوة المحرك للويلات بسرعات مختلفة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الگير | علامات عطله: ينقل قوة المحرك للويلات بسرعات مختلفة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الگير | شوكت يتبدل: ينقل قوة المحرك للويلات بسرعات مختلفة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الگير | نصيحة صيانته: ينقل قوة المحرك للويلات بسرعات مختلفة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الكويل | شنو هو: يحول كهرباء البطارية لشرارة قوية للبلك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الكويل | علامات عطله: يحول كهرباء البطارية لشرارة قوية للبلك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الكويل | شوكت يتبدل: يحول كهرباء البطارية لشرارة قوية للبلك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الكويل | نصيحة صيانته: يحول كهرباء البطارية لشرارة قوية للبلك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البلك | شنو هو: يشعل خليط الهوا والبانزين داخل السلندر. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البلك | علامات عطله: يشعل خليط الهوا والبانزين داخل السلندر. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البلك | شوكت يتبدل: يشعل خليط الهوا والبانزين داخل السلندر. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البلك | نصيحة صيانته: يشعل خليط الهوا والبانزين داخل السلندر. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الثروتل | شنو هو: بوابة الهوا الداخل للمحرك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الثروتل | علامات عطله: بوابة الهوا الداخل للمحرك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الثروتل | شوكت يتبدل: بوابة الهوا الداخل للمحرك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الثروتل | نصيحة صيانته: بوابة الهوا الداخل للمحرك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البخاخ | شنو هو: يرش البانزين بدقة داخل المحرك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البخاخ | علامات عطله: يرش البانزين بدقة داخل المحرك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البخاخ | شوكت يتبدل: يرش البانزين بدقة داخل المحرك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البخاخ | نصيحة صيانته: يرش البانزين بدقة داخل المحرك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "طلمبة البانزين | شنو هو: تدفع البانزين من التانكي للمحرك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "طلمبة البانزين | علامات عطله: تدفع البانزين من التانكي للمحرك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "طلمبة البانزين | شوكت يتبدل: تدفع البانزين من التانكي للمحرك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "طلمبة البانزين | نصيحة صيانته: تدفع البانزين من التانكي للمحرك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الراديتر | شنو هو: يبرد مي المحرك بالهوا. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الراديتر | علامات عطله: يبرد مي المحرك بالهوا. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الراديتر | شوكت يتبدل: يبرد مي المحرك بالهوا. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الراديتر | نصيحة صيانته: يبرد مي المحرك بالهوا. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الثرموستات | شنو هو: ينظم حرارة المحرك ويفتح ويغلق مجرى المي. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الثرموستات | علامات عطله: ينظم حرارة المحرك ويفتح ويغلق مجرى المي. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الثرموستات | شوكت يتبدل: ينظم حرارة المحرك ويفتح ويغلق مجرى المي. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الثرموستات | نصيحة صيانته: ينظم حرارة المحرك ويفتح ويغلق مجرى المي. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الدينمو | شنو هو: يشحن البطارية أثناء المشي. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الدينمو | علامات عطله: يشحن البطارية أثناء المشي. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الدينمو | شوكت يتبدل: يشحن البطارية أثناء المشي. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الدينمو | نصيحة صيانته: يشحن البطارية أثناء المشي. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "السلف | شنو هو: يدير المحرك أول ما تشغل. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "السلف | علامات عطله: يدير المحرك أول ما تشغل. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "السلف | شوكت يتبدل: يدير المحرك أول ما تشغل. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "السلف | نصيحة صيانته: يدير المحرك أول ما تشغل. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البريك | شنو هو: يوقف السيارة بضغط هيدروليك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البريك | علامات عطله: يوقف السيارة بضغط هيدروليك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البريك | شوكت يتبدل: يوقف السيارة بضغط هيدروليك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البريك | نصيحة صيانته: يوقف السيارة بضغط هيدروليك. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الدسكات | شنو هو: أقراص الفرامل اللي تمسكها الفحمات. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الدسكات | علامات عطله: أقراص الفرامل اللي تمسكها الفحمات. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الدسكات | شوكت يتبدل: أقراص الفرامل اللي تمسكها الفحمات. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الدسكات | نصيحة صيانته: أقراص الفرامل اللي تمسكها الفحمات. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "المساعدات | شنو هو: تمتص صدمات الطريق وتثبت السيارة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "المساعدات | علامات عطله: تمتص صدمات الطريق وتثبت السيارة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "المساعدات | شوكت يتبدل: تمتص صدمات الطريق وتثبت السيارة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "المساعدات | نصيحة صيانته: تمتص صدمات الطريق وتثبت السيارة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البلنص | شنو هو: موازنة الويل حتى ما يرجف بالسرعة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البلنص | علامات عطله: موازنة الويل حتى ما يرجف بالسرعة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البلنص | شوكت يتبدل: موازنة الويل حتى ما يرجف بالسرعة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "البلنص | نصيحة صيانته: موازنة الويل حتى ما يرجف بالسرعة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الميزانية | شنو هو: ضبط زوايا الويلات حتى ما تسحب السيارة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الميزانية | علامات عطله: ضبط زوايا الويلات حتى ما تسحب السيارة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الميزانية | شوكت يتبدل: ضبط زوايا الويلات حتى ما تسحب السيارة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الميزانية | نصيحة صيانته: ضبط زوايا الويلات حتى ما تسحب السيارة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الكاتم | شنو هو: ينظف غازات العادم. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الكاتم | علامات عطله: ينظف غازات العادم. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الكاتم | شوكت يتبدل: ينظف غازات العادم. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الكاتم | نصيحة صيانته: ينظف غازات العادم. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "حساس الأوكسجين | شنو هو: يقيس الأوكسجين بالعادم ويضبط الصرف. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "حساس الأوكسجين | علامات عطله: يقيس الأوكسجين بالعادم ويضبط الصرف. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "حساس الأوكسجين | شوكت يتبدل: يقيس الأوكسجين بالعادم ويضبط الصرف. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "حساس الأوكسجين | نصيحة صيانته: يقيس الأوكسجين بالعادم ويضبط الصرف. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "حساس الكرنك | شنو هو: يعرف موقع المحرك وتوقيت الشرارة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "حساس الكرنك | علامات عطله: يعرف موقع المحرك وتوقيت الشرارة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "حساس الكرنك | شوكت يتبدل: يعرف موقع المحرك وتوقيت الشرارة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "حساس الكرنك | نصيحة صيانته: يعرف موقع المحرك وتوقيت الشرارة. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الكمبيوتر | شنو هو: عقل السيارة يدير المحرك والگير. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الكمبيوتر | علامات عطله: عقل السيارة يدير المحرك والگير. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الكمبيوتر | شوكت يتبدل: عقل السيارة يدير المحرك والگير. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
    "الكمبيوتر | نصيحة صيانته: عقل السيارة يدير المحرك والگير. راقب الصوت والحرارة والصرف، وأي تغيير مفاجئ يستاهل فحص.",
  ];
  static const carTips = [
    "الدهن: افحصه كل أسبوع، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الدهن: لا تأجل تبديله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الدهن: اسمع صوته الغريب، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الدهن: راقب حرارته، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الدهن: نظفه بانتظام، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الدهن: استعمل قطعة أصلية، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الدهن: سجل تاريخ تبديله بالتطبيق، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الدهن: افحصه قبل السفر، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الدهن: لا تعتمد على النظر بس، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الدهن: اسأل المساعد قبل ما تبدله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "المي: افحصه كل أسبوع، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "المي: لا تأجل تبديله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "المي: اسمع صوته الغريب، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "المي: راقب حرارته، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "المي: نظفه بانتظام، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "المي: استعمل قطعة أصلية، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "المي: سجل تاريخ تبديله بالتطبيق، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "المي: افحصه قبل السفر، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "المي: لا تعتمد على النظر بس، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "المي: اسأل المساعد قبل ما تبدله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التايرات: افحصه كل أسبوع، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التايرات: لا تأجل تبديله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التايرات: اسمع صوته الغريب، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التايرات: راقب حرارته، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التايرات: نظفه بانتظام، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التايرات: استعمل قطعة أصلية، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التايرات: سجل تاريخ تبديله بالتطبيق، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التايرات: افحصه قبل السفر، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التايرات: لا تعتمد على النظر بس، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التايرات: اسأل المساعد قبل ما تبدله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البطارية: افحصه كل أسبوع، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البطارية: لا تأجل تبديله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البطارية: اسمع صوته الغريب، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البطارية: راقب حرارته، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البطارية: نظفه بانتظام، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البطارية: استعمل قطعة أصلية، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البطارية: سجل تاريخ تبديله بالتطبيق، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البطارية: افحصه قبل السفر، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البطارية: لا تعتمد على النظر بس، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البطارية: اسأل المساعد قبل ما تبدله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البريك: افحصه كل أسبوع، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البريك: لا تأجل تبديله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البريك: اسمع صوته الغريب، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البريك: راقب حرارته، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البريك: نظفه بانتظام، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البريك: استعمل قطعة أصلية، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البريك: سجل تاريخ تبديله بالتطبيق، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البريك: افحصه قبل السفر، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البريك: لا تعتمد على النظر بس، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البريك: اسأل المساعد قبل ما تبدله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التبريد: افحصه كل أسبوع، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التبريد: لا تأجل تبديله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التبريد: اسمع صوته الغريب، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التبريد: راقب حرارته، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التبريد: نظفه بانتظام، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التبريد: استعمل قطعة أصلية، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التبريد: سجل تاريخ تبديله بالتطبيق، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التبريد: افحصه قبل السفر، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التبريد: لا تعتمد على النظر بس، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "التبريد: اسأل المساعد قبل ما تبدله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البانزين: افحصه كل أسبوع، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البانزين: لا تأجل تبديله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البانزين: اسمع صوته الغريب، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البانزين: راقب حرارته، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البانزين: نظفه بانتظام، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البانزين: استعمل قطعة أصلية، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البانزين: سجل تاريخ تبديله بالتطبيق، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البانزين: افحصه قبل السفر، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البانزين: لا تعتمد على النظر بس، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البانزين: اسأل المساعد قبل ما تبدله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الكهربائيات: افحصه كل أسبوع، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الكهربائيات: لا تأجل تبديله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الكهربائيات: اسمع صوته الغريب، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الكهربائيات: راقب حرارته، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الكهربائيات: نظفه بانتظام، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الكهربائيات: استعمل قطعة أصلية، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الكهربائيات: سجل تاريخ تبديله بالتطبيق، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الكهربائيات: افحصه قبل السفر، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الكهربائيات: لا تعتمد على النظر بس، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الكهربائيات: اسأل المساعد قبل ما تبدله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الگير: افحصه كل أسبوع، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الگير: لا تأجل تبديله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الگير: اسمع صوته الغريب، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الگير: راقب حرارته، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الگير: نظفه بانتظام، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الگير: استعمل قطعة أصلية، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الگير: سجل تاريخ تبديله بالتطبيق، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الگير: افحصه قبل السفر، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الگير: لا تعتمد على النظر بس، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "الگير: اسأل المساعد قبل ما تبدله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البدي: افحصه كل أسبوع، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البدي: لا تأجل تبديله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البدي: اسمع صوته الغريب، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البدي: راقب حرارته، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البدي: نظفه بانتظام، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البدي: استعمل قطعة أصلية، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البدي: سجل تاريخ تبديله بالتطبيق، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البدي: افحصه قبل السفر، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البدي: لا تعتمد على النظر بس، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "البدي: اسأل المساعد قبل ما تبدله، لأن الإهمال الصغير يصير عطل جبير وكلفة أكبر.",
    "بالصيف الدهن يحتاج انتباه مضاعف: افحصه كل أسبوع.",
    "بالصيف الدهن يحتاج انتباه مضاعف: لا تأجل تبديله.",
    "بالصيف الدهن يحتاج انتباه مضاعف: اسمع صوته الغريب.",
    "بالصيف الدهن يحتاج انتباه مضاعف: راقب حرارته.",
    "بالصيف الدهن يحتاج انتباه مضاعف: نظفه بانتظام.",
    "بالصيف الدهن يحتاج انتباه مضاعف: استعمل قطعة أصلية.",
    "بالصيف الدهن يحتاج انتباه مضاعف: سجل تاريخ تبديله بالتطبيق.",
    "بالصيف الدهن يحتاج انتباه مضاعف: افحصه قبل السفر.",
    "بالصيف الدهن يحتاج انتباه مضاعف: لا تعتمد على النظر بس.",
    "بالصيف الدهن يحتاج انتباه مضاعف: اسأل المساعد قبل ما تبدله.",
    "بالصيف المي يحتاج انتباه مضاعف: افحصه كل أسبوع.",
    "بالصيف المي يحتاج انتباه مضاعف: لا تأجل تبديله.",
    "بالصيف المي يحتاج انتباه مضاعف: اسمع صوته الغريب.",
    "بالصيف المي يحتاج انتباه مضاعف: راقب حرارته.",
    "بالصيف المي يحتاج انتباه مضاعف: نظفه بانتظام.",
    "بالصيف المي يحتاج انتباه مضاعف: استعمل قطعة أصلية.",
    "بالصيف المي يحتاج انتباه مضاعف: سجل تاريخ تبديله بالتطبيق.",
    "بالصيف المي يحتاج انتباه مضاعف: افحصه قبل السفر.",
    "بالصيف المي يحتاج انتباه مضاعف: لا تعتمد على النظر بس.",
    "بالصيف المي يحتاج انتباه مضاعف: اسأل المساعد قبل ما تبدله.",
    "بالصيف التايرات يحتاج انتباه مضاعف: افحصه كل أسبوع.",
    "بالصيف التايرات يحتاج انتباه مضاعف: لا تأجل تبديله.",
    "بالصيف التايرات يحتاج انتباه مضاعف: اسمع صوته الغريب.",
    "بالصيف التايرات يحتاج انتباه مضاعف: راقب حرارته.",
    "بالصيف التايرات يحتاج انتباه مضاعف: نظفه بانتظام.",
    "بالصيف التايرات يحتاج انتباه مضاعف: استعمل قطعة أصلية.",
    "بالصيف التايرات يحتاج انتباه مضاعف: سجل تاريخ تبديله بالتطبيق.",
    "بالصيف التايرات يحتاج انتباه مضاعف: افحصه قبل السفر.",
    "بالصيف التايرات يحتاج انتباه مضاعف: لا تعتمد على النظر بس.",
    "بالصيف التايرات يحتاج انتباه مضاعف: اسأل المساعد قبل ما تبدله.",
    "بالصيف البطارية يحتاج انتباه مضاعف: افحصه كل أسبوع.",
    "بالصيف البطارية يحتاج انتباه مضاعف: لا تأجل تبديله.",
    "بالصيف البطارية يحتاج انتباه مضاعف: اسمع صوته الغريب.",
    "بالصيف البطارية يحتاج انتباه مضاعف: راقب حرارته.",
    "بالصيف البطارية يحتاج انتباه مضاعف: نظفه بانتظام.",
    "بالصيف البطارية يحتاج انتباه مضاعف: استعمل قطعة أصلية.",
    "بالصيف البطارية يحتاج انتباه مضاعف: سجل تاريخ تبديله بالتطبيق.",
    "بالصيف البطارية يحتاج انتباه مضاعف: افحصه قبل السفر.",
    "بالصيف البطارية يحتاج انتباه مضاعف: لا تعتمد على النظر بس.",
    "بالصيف البطارية يحتاج انتباه مضاعف: اسأل المساعد قبل ما تبدله.",
    "بالصيف البريك يحتاج انتباه مضاعف: افحصه كل أسبوع.",
    "بالصيف البريك يحتاج انتباه مضاعف: لا تأجل تبديله.",
    "بالصيف البريك يحتاج انتباه مضاعف: اسمع صوته الغريب.",
    "بالصيف البريك يحتاج انتباه مضاعف: راقب حرارته.",
    "بالصيف البريك يحتاج انتباه مضاعف: نظفه بانتظام.",
    "بالصيف البريك يحتاج انتباه مضاعف: استعمل قطعة أصلية.",
    "بالصيف البريك يحتاج انتباه مضاعف: سجل تاريخ تبديله بالتطبيق.",
    "بالصيف البريك يحتاج انتباه مضاعف: افحصه قبل السفر.",
    "بالصيف البريك يحتاج انتباه مضاعف: لا تعتمد على النظر بس.",
    "بالصيف البريك يحتاج انتباه مضاعف: اسأل المساعد قبل ما تبدله.",
    "بالصيف التبريد يحتاج انتباه مضاعف: افحصه كل أسبوع.",
    "بالصيف التبريد يحتاج انتباه مضاعف: لا تأجل تبديله.",
    "بالصيف التبريد يحتاج انتباه مضاعف: اسمع صوته الغريب.",
    "بالصيف التبريد يحتاج انتباه مضاعف: راقب حرارته.",
    "بالصيف التبريد يحتاج انتباه مضاعف: نظفه بانتظام.",
    "بالصيف التبريد يحتاج انتباه مضاعف: استعمل قطعة أصلية.",
    "بالصيف التبريد يحتاج انتباه مضاعف: سجل تاريخ تبديله بالتطبيق.",
    "بالصيف التبريد يحتاج انتباه مضاعف: افحصه قبل السفر.",
    "بالصيف التبريد يحتاج انتباه مضاعف: لا تعتمد على النظر بس.",
    "بالصيف التبريد يحتاج انتباه مضاعف: اسأل المساعد قبل ما تبدله.",
    "بالصيف البانزين يحتاج انتباه مضاعف: افحصه كل أسبوع.",
    "بالصيف البانزين يحتاج انتباه مضاعف: لا تأجل تبديله.",
    "بالصيف البانزين يحتاج انتباه مضاعف: اسمع صوته الغريب.",
    "بالصيف البانزين يحتاج انتباه مضاعف: راقب حرارته.",
    "بالصيف البانزين يحتاج انتباه مضاعف: نظفه بانتظام.",
    "بالصيف البانزين يحتاج انتباه مضاعف: استعمل قطعة أصلية.",
    "بالصيف البانزين يحتاج انتباه مضاعف: سجل تاريخ تبديله بالتطبيق.",
    "بالصيف البانزين يحتاج انتباه مضاعف: افحصه قبل السفر.",
    "بالصيف البانزين يحتاج انتباه مضاعف: لا تعتمد على النظر بس.",
    "بالصيف البانزين يحتاج انتباه مضاعف: اسأل المساعد قبل ما تبدله.",
    "بالصيف الكهربائيات يحتاج انتباه مضاعف: افحصه كل أسبوع.",
    "بالصيف الكهربائيات يحتاج انتباه مضاعف: لا تأجل تبديله.",
    "بالصيف الكهربائيات يحتاج انتباه مضاعف: اسمع صوته الغريب.",
    "بالصيف الكهربائيات يحتاج انتباه مضاعف: راقب حرارته.",
    "بالصيف الكهربائيات يحتاج انتباه مضاعف: نظفه بانتظام.",
    "بالصيف الكهربائيات يحتاج انتباه مضاعف: استعمل قطعة أصلية.",
    "بالصيف الكهربائيات يحتاج انتباه مضاعف: سجل تاريخ تبديله بالتطبيق.",
    "بالصيف الكهربائيات يحتاج انتباه مضاعف: افحصه قبل السفر.",
    "بالصيف الكهربائيات يحتاج انتباه مضاعف: لا تعتمد على النظر بس.",
    "بالصيف الكهربائيات يحتاج انتباه مضاعف: اسأل المساعد قبل ما تبدله.",
    "بالصيف الگير يحتاج انتباه مضاعف: افحصه كل أسبوع.",
    "بالصيف الگير يحتاج انتباه مضاعف: لا تأجل تبديله.",
    "بالصيف الگير يحتاج انتباه مضاعف: اسمع صوته الغريب.",
    "بالصيف الگير يحتاج انتباه مضاعف: راقب حرارته.",
    "بالصيف الگير يحتاج انتباه مضاعف: نظفه بانتظام.",
    "بالصيف الگير يحتاج انتباه مضاعف: استعمل قطعة أصلية.",
    "بالصيف الگير يحتاج انتباه مضاعف: سجل تاريخ تبديله بالتطبيق.",
    "بالصيف الگير يحتاج انتباه مضاعف: افحصه قبل السفر.",
    "بالصيف الگير يحتاج انتباه مضاعف: لا تعتمد على النظر بس.",
    "بالصيف الگير يحتاج انتباه مضاعف: اسأل المساعد قبل ما تبدله.",
    "بالصيف البدي يحتاج انتباه مضاعف: افحصه كل أسبوع.",
    "بالصيف البدي يحتاج انتباه مضاعف: لا تأجل تبديله.",
    "بالصيف البدي يحتاج انتباه مضاعف: اسمع صوته الغريب.",
    "بالصيف البدي يحتاج انتباه مضاعف: راقب حرارته.",
    "بالصيف البدي يحتاج انتباه مضاعف: نظفه بانتظام.",
    "بالصيف البدي يحتاج انتباه مضاعف: استعمل قطعة أصلية.",
    "بالصيف البدي يحتاج انتباه مضاعف: سجل تاريخ تبديله بالتطبيق.",
    "بالصيف البدي يحتاج انتباه مضاعف: افحصه قبل السفر.",
    "بالصيف البدي يحتاج انتباه مضاعف: لا تعتمد على النظر بس.",
    "بالصيف البدي يحتاج انتباه مضاعف: اسأل المساعد قبل ما تبدله.",
    "بالشتا الدهن يتأثر بالبرد: افحصه كل أسبوع.",
    "بالشتا الدهن يتأثر بالبرد: لا تأجل تبديله.",
    "بالشتا الدهن يتأثر بالبرد: اسمع صوته الغريب.",
    "بالشتا الدهن يتأثر بالبرد: راقب حرارته.",
    "بالشتا الدهن يتأثر بالبرد: نظفه بانتظام.",
    "بالشتا الدهن يتأثر بالبرد: استعمل قطعة أصلية.",
    "بالشتا الدهن يتأثر بالبرد: سجل تاريخ تبديله بالتطبيق.",
    "بالشتا الدهن يتأثر بالبرد: افحصه قبل السفر.",
    "بالشتا الدهن يتأثر بالبرد: لا تعتمد على النظر بس.",
    "بالشتا الدهن يتأثر بالبرد: اسأل المساعد قبل ما تبدله.",
    "بالشتا المي يتأثر بالبرد: افحصه كل أسبوع.",
    "بالشتا المي يتأثر بالبرد: لا تأجل تبديله.",
    "بالشتا المي يتأثر بالبرد: اسمع صوته الغريب.",
    "بالشتا المي يتأثر بالبرد: راقب حرارته.",
    "بالشتا المي يتأثر بالبرد: نظفه بانتظام.",
    "بالشتا المي يتأثر بالبرد: استعمل قطعة أصلية.",
    "بالشتا المي يتأثر بالبرد: سجل تاريخ تبديله بالتطبيق.",
    "بالشتا المي يتأثر بالبرد: افحصه قبل السفر.",
    "بالشتا المي يتأثر بالبرد: لا تعتمد على النظر بس.",
    "بالشتا المي يتأثر بالبرد: اسأل المساعد قبل ما تبدله.",
    "بالشتا التايرات يتأثر بالبرد: افحصه كل أسبوع.",
    "بالشتا التايرات يتأثر بالبرد: لا تأجل تبديله.",
    "بالشتا التايرات يتأثر بالبرد: اسمع صوته الغريب.",
    "بالشتا التايرات يتأثر بالبرد: راقب حرارته.",
    "بالشتا التايرات يتأثر بالبرد: نظفه بانتظام.",
    "بالشتا التايرات يتأثر بالبرد: استعمل قطعة أصلية.",
    "بالشتا التايرات يتأثر بالبرد: سجل تاريخ تبديله بالتطبيق.",
    "بالشتا التايرات يتأثر بالبرد: افحصه قبل السفر.",
    "بالشتا التايرات يتأثر بالبرد: لا تعتمد على النظر بس.",
    "بالشتا التايرات يتأثر بالبرد: اسأل المساعد قبل ما تبدله.",
    "بالشتا البطارية يتأثر بالبرد: افحصه كل أسبوع.",
    "بالشتا البطارية يتأثر بالبرد: لا تأجل تبديله.",
    "بالشتا البطارية يتأثر بالبرد: اسمع صوته الغريب.",
    "بالشتا البطارية يتأثر بالبرد: راقب حرارته.",
    "بالشتا البطارية يتأثر بالبرد: نظفه بانتظام.",
    "بالشتا البطارية يتأثر بالبرد: استعمل قطعة أصلية.",
    "بالشتا البطارية يتأثر بالبرد: سجل تاريخ تبديله بالتطبيق.",
    "بالشتا البطارية يتأثر بالبرد: افحصه قبل السفر.",
    "بالشتا البطارية يتأثر بالبرد: لا تعتمد على النظر بس.",
    "بالشتا البطارية يتأثر بالبرد: اسأل المساعد قبل ما تبدله.",
    "بالشتا البريك يتأثر بالبرد: افحصه كل أسبوع.",
    "بالشتا البريك يتأثر بالبرد: لا تأجل تبديله.",
    "بالشتا البريك يتأثر بالبرد: اسمع صوته الغريب.",
    "بالشتا البريك يتأثر بالبرد: راقب حرارته.",
    "بالشتا البريك يتأثر بالبرد: نظفه بانتظام.",
    "بالشتا البريك يتأثر بالبرد: استعمل قطعة أصلية.",
    "بالشتا البريك يتأثر بالبرد: سجل تاريخ تبديله بالتطبيق.",
    "بالشتا البريك يتأثر بالبرد: افحصه قبل السفر.",
    "بالشتا البريك يتأثر بالبرد: لا تعتمد على النظر بس.",
    "بالشتا البريك يتأثر بالبرد: اسأل المساعد قبل ما تبدله.",
    "بالشتا التبريد يتأثر بالبرد: افحصه كل أسبوع.",
    "بالشتا التبريد يتأثر بالبرد: لا تأجل تبديله.",
    "بالشتا التبريد يتأثر بالبرد: اسمع صوته الغريب.",
    "بالشتا التبريد يتأثر بالبرد: راقب حرارته.",
    "بالشتا التبريد يتأثر بالبرد: نظفه بانتظام.",
    "بالشتا التبريد يتأثر بالبرد: استعمل قطعة أصلية.",
    "بالشتا التبريد يتأثر بالبرد: سجل تاريخ تبديله بالتطبيق.",
    "بالشتا التبريد يتأثر بالبرد: افحصه قبل السفر.",
    "بالشتا التبريد يتأثر بالبرد: لا تعتمد على النظر بس.",
    "بالشتا التبريد يتأثر بالبرد: اسأل المساعد قبل ما تبدله.",
    "بالشتا البانزين يتأثر بالبرد: افحصه كل أسبوع.",
    "بالشتا البانزين يتأثر بالبرد: لا تأجل تبديله.",
    "بالشتا البانزين يتأثر بالبرد: اسمع صوته الغريب.",
    "بالشتا البانزين يتأثر بالبرد: راقب حرارته.",
    "بالشتا البانزين يتأثر بالبرد: نظفه بانتظام.",
    "بالشتا البانزين يتأثر بالبرد: استعمل قطعة أصلية.",
    "بالشتا البانزين يتأثر بالبرد: سجل تاريخ تبديله بالتطبيق.",
    "بالشتا البانزين يتأثر بالبرد: افحصه قبل السفر.",
    "بالشتا البانزين يتأثر بالبرد: لا تعتمد على النظر بس.",
    "بالشتا البانزين يتأثر بالبرد: اسأل المساعد قبل ما تبدله.",
    "بالشتا الكهربائيات يتأثر بالبرد: افحصه كل أسبوع.",
    "بالشتا الكهربائيات يتأثر بالبرد: لا تأجل تبديله.",
    "بالشتا الكهربائيات يتأثر بالبرد: اسمع صوته الغريب.",
    "بالشتا الكهربائيات يتأثر بالبرد: راقب حرارته.",
    "بالشتا الكهربائيات يتأثر بالبرد: نظفه بانتظام.",
    "بالشتا الكهربائيات يتأثر بالبرد: استعمل قطعة أصلية.",
    "بالشتا الكهربائيات يتأثر بالبرد: سجل تاريخ تبديله بالتطبيق.",
    "بالشتا الكهربائيات يتأثر بالبرد: افحصه قبل السفر.",
    "بالشتا الكهربائيات يتأثر بالبرد: لا تعتمد على النظر بس.",
    "بالشتا الكهربائيات يتأثر بالبرد: اسأل المساعد قبل ما تبدله.",
    "بالشتا الگير يتأثر بالبرد: افحصه كل أسبوع.",
    "بالشتا الگير يتأثر بالبرد: لا تأجل تبديله.",
    "بالشتا الگير يتأثر بالبرد: اسمع صوته الغريب.",
    "بالشتا الگير يتأثر بالبرد: راقب حرارته.",
    "بالشتا الگير يتأثر بالبرد: نظفه بانتظام.",
    "بالشتا الگير يتأثر بالبرد: استعمل قطعة أصلية.",
    "بالشتا الگير يتأثر بالبرد: سجل تاريخ تبديله بالتطبيق.",
    "بالشتا الگير يتأثر بالبرد: افحصه قبل السفر.",
    "بالشتا الگير يتأثر بالبرد: لا تعتمد على النظر بس.",
    "بالشتا الگير يتأثر بالبرد: اسأل المساعد قبل ما تبدله.",
    "بالشتا البدي يتأثر بالبرد: افحصه كل أسبوع.",
    "بالشتا البدي يتأثر بالبرد: لا تأجل تبديله.",
    "بالشتا البدي يتأثر بالبرد: اسمع صوته الغريب.",
    "بالشتا البدي يتأثر بالبرد: راقب حرارته.",
    "بالشتا البدي يتأثر بالبرد: نظفه بانتظام.",
    "بالشتا البدي يتأثر بالبرد: استعمل قطعة أصلية.",
    "بالشتا البدي يتأثر بالبرد: سجل تاريخ تبديله بالتطبيق.",
    "بالشتا البدي يتأثر بالبرد: افحصه قبل السفر.",
    "بالشتا البدي يتأثر بالبرد: لا تعتمد على النظر بس.",
    "بالشتا البدي يتأثر بالبرد: اسأل المساعد قبل ما تبدله.",
    "قبل الطريق الطويل الدهن: افحصه كل أسبوع حتى توصل مرتاح.",
    "قبل الطريق الطويل الدهن: لا تأجل تبديله حتى توصل مرتاح.",
    "قبل الطريق الطويل الدهن: اسمع صوته الغريب حتى توصل مرتاح.",
    "قبل الطريق الطويل الدهن: راقب حرارته حتى توصل مرتاح.",
    "قبل الطريق الطويل الدهن: نظفه بانتظام حتى توصل مرتاح.",
    "قبل الطريق الطويل الدهن: استعمل قطعة أصلية حتى توصل مرتاح.",
    "قبل الطريق الطويل الدهن: سجل تاريخ تبديله بالتطبيق حتى توصل مرتاح.",
    "قبل الطريق الطويل الدهن: افحصه قبل السفر حتى توصل مرتاح.",
    "قبل الطريق الطويل الدهن: لا تعتمد على النظر بس حتى توصل مرتاح.",
    "قبل الطريق الطويل الدهن: اسأل المساعد قبل ما تبدله حتى توصل مرتاح.",
    "قبل الطريق الطويل المي: افحصه كل أسبوع حتى توصل مرتاح.",
    "قبل الطريق الطويل المي: لا تأجل تبديله حتى توصل مرتاح.",
    "قبل الطريق الطويل المي: اسمع صوته الغريب حتى توصل مرتاح.",
    "قبل الطريق الطويل المي: راقب حرارته حتى توصل مرتاح.",
    "قبل الطريق الطويل المي: نظفه بانتظام حتى توصل مرتاح.",
    "قبل الطريق الطويل المي: استعمل قطعة أصلية حتى توصل مرتاح.",
    "قبل الطريق الطويل المي: سجل تاريخ تبديله بالتطبيق حتى توصل مرتاح.",
    "قبل الطريق الطويل المي: افحصه قبل السفر حتى توصل مرتاح.",
    "قبل الطريق الطويل المي: لا تعتمد على النظر بس حتى توصل مرتاح.",
    "قبل الطريق الطويل المي: اسأل المساعد قبل ما تبدله حتى توصل مرتاح.",
    "قبل الطريق الطويل التايرات: افحصه كل أسبوع حتى توصل مرتاح.",
    "قبل الطريق الطويل التايرات: لا تأجل تبديله حتى توصل مرتاح.",
    "قبل الطريق الطويل التايرات: اسمع صوته الغريب حتى توصل مرتاح.",
    "قبل الطريق الطويل التايرات: راقب حرارته حتى توصل مرتاح.",
    "قبل الطريق الطويل التايرات: نظفه بانتظام حتى توصل مرتاح.",
    "قبل الطريق الطويل التايرات: استعمل قطعة أصلية حتى توصل مرتاح.",
    "قبل الطريق الطويل التايرات: سجل تاريخ تبديله بالتطبيق حتى توصل مرتاح.",
    "قبل الطريق الطويل التايرات: افحصه قبل السفر حتى توصل مرتاح.",
    "قبل الطريق الطويل التايرات: لا تعتمد على النظر بس حتى توصل مرتاح.",
    "قبل الطريق الطويل التايرات: اسأل المساعد قبل ما تبدله حتى توصل مرتاح.",
    "قبل الطريق الطويل البطارية: افحصه كل أسبوع حتى توصل مرتاح.",
    "قبل الطريق الطويل البطارية: لا تأجل تبديله حتى توصل مرتاح.",
    "قبل الطريق الطويل البطارية: اسمع صوته الغريب حتى توصل مرتاح.",
    "قبل الطريق الطويل البطارية: راقب حرارته حتى توصل مرتاح.",
    "قبل الطريق الطويل البطارية: نظفه بانتظام حتى توصل مرتاح.",
    "قبل الطريق الطويل البطارية: استعمل قطعة أصلية حتى توصل مرتاح.",
    "قبل الطريق الطويل البطارية: سجل تاريخ تبديله بالتطبيق حتى توصل مرتاح.",
    "قبل الطريق الطويل البطارية: افحصه قبل السفر حتى توصل مرتاح.",
    "قبل الطريق الطويل البطارية: لا تعتمد على النظر بس حتى توصل مرتاح.",
    "قبل الطريق الطويل البطارية: اسأل المساعد قبل ما تبدله حتى توصل مرتاح.",
    "قبل الطريق الطويل البريك: افحصه كل أسبوع حتى توصل مرتاح.",
    "قبل الطريق الطويل البريك: لا تأجل تبديله حتى توصل مرتاح.",
    "قبل الطريق الطويل البريك: اسمع صوته الغريب حتى توصل مرتاح.",
    "قبل الطريق الطويل البريك: راقب حرارته حتى توصل مرتاح.",
    "قبل الطريق الطويل البريك: نظفه بانتظام حتى توصل مرتاح.",
    "قبل الطريق الطويل البريك: استعمل قطعة أصلية حتى توصل مرتاح.",
    "قبل الطريق الطويل البريك: سجل تاريخ تبديله بالتطبيق حتى توصل مرتاح.",
    "قبل الطريق الطويل البريك: افحصه قبل السفر حتى توصل مرتاح.",
    "قبل الطريق الطويل البريك: لا تعتمد على النظر بس حتى توصل مرتاح.",
    "قبل الطريق الطويل البريك: اسأل المساعد قبل ما تبدله حتى توصل مرتاح.",
    "قبل الطريق الطويل التبريد: افحصه كل أسبوع حتى توصل مرتاح.",
    "قبل الطريق الطويل التبريد: لا تأجل تبديله حتى توصل مرتاح.",
    "قبل الطريق الطويل التبريد: اسمع صوته الغريب حتى توصل مرتاح.",
    "قبل الطريق الطويل التبريد: راقب حرارته حتى توصل مرتاح.",
    "قبل الطريق الطويل التبريد: نظفه بانتظام حتى توصل مرتاح.",
    "قبل الطريق الطويل التبريد: استعمل قطعة أصلية حتى توصل مرتاح.",
    "قبل الطريق الطويل التبريد: سجل تاريخ تبديله بالتطبيق حتى توصل مرتاح.",
    "قبل الطريق الطويل التبريد: افحصه قبل السفر حتى توصل مرتاح.",
    "قبل الطريق الطويل التبريد: لا تعتمد على النظر بس حتى توصل مرتاح.",
    "قبل الطريق الطويل التبريد: اسأل المساعد قبل ما تبدله حتى توصل مرتاح.",
    "قبل الطريق الطويل البانزين: افحصه كل أسبوع حتى توصل مرتاح.",
    "قبل الطريق الطويل البانزين: لا تأجل تبديله حتى توصل مرتاح.",
    "قبل الطريق الطويل البانزين: اسمع صوته الغريب حتى توصل مرتاح.",
    "قبل الطريق الطويل البانزين: راقب حرارته حتى توصل مرتاح.",
    "قبل الطريق الطويل البانزين: نظفه بانتظام حتى توصل مرتاح.",
    "قبل الطريق الطويل البانزين: استعمل قطعة أصلية حتى توصل مرتاح.",
    "قبل الطريق الطويل البانزين: سجل تاريخ تبديله بالتطبيق حتى توصل مرتاح.",
    "قبل الطريق الطويل البانزين: افحصه قبل السفر حتى توصل مرتاح.",
    "قبل الطريق الطويل البانزين: لا تعتمد على النظر بس حتى توصل مرتاح.",
    "قبل الطريق الطويل البانزين: اسأل المساعد قبل ما تبدله حتى توصل مرتاح.",
    "قبل الطريق الطويل الكهربائيات: افحصه كل أسبوع حتى توصل مرتاح.",
    "قبل الطريق الطويل الكهربائيات: لا تأجل تبديله حتى توصل مرتاح.",
    "قبل الطريق الطويل الكهربائيات: اسمع صوته الغريب حتى توصل مرتاح.",
    "قبل الطريق الطويل الكهربائيات: راقب حرارته حتى توصل مرتاح.",
    "قبل الطريق الطويل الكهربائيات: نظفه بانتظام حتى توصل مرتاح.",
    "قبل الطريق الطويل الكهربائيات: استعمل قطعة أصلية حتى توصل مرتاح.",
    "قبل الطريق الطويل الكهربائيات: سجل تاريخ تبديله بالتطبيق حتى توصل مرتاح.",
    "قبل الطريق الطويل الكهربائيات: افحصه قبل السفر حتى توصل مرتاح.",
    "قبل الطريق الطويل الكهربائيات: لا تعتمد على النظر بس حتى توصل مرتاح.",
    "قبل الطريق الطويل الكهربائيات: اسأل المساعد قبل ما تبدله حتى توصل مرتاح.",
    "قبل الطريق الطويل الگير: افحصه كل أسبوع حتى توصل مرتاح.",
    "قبل الطريق الطويل الگير: لا تأجل تبديله حتى توصل مرتاح.",
    "قبل الطريق الطويل الگير: اسمع صوته الغريب حتى توصل مرتاح.",
    "قبل الطريق الطويل الگير: راقب حرارته حتى توصل مرتاح.",
    "قبل الطريق الطويل الگير: نظفه بانتظام حتى توصل مرتاح.",
    "قبل الطريق الطويل الگير: استعمل قطعة أصلية حتى توصل مرتاح.",
    "قبل الطريق الطويل الگير: سجل تاريخ تبديله بالتطبيق حتى توصل مرتاح.",
    "قبل الطريق الطويل الگير: افحصه قبل السفر حتى توصل مرتاح.",
    "قبل الطريق الطويل الگير: لا تعتمد على النظر بس حتى توصل مرتاح.",
    "قبل الطريق الطويل الگير: اسأل المساعد قبل ما تبدله حتى توصل مرتاح.",
    "قبل الطريق الطويل البدي: افحصه كل أسبوع حتى توصل مرتاح.",
    "قبل الطريق الطويل البدي: لا تأجل تبديله حتى توصل مرتاح.",
    "قبل الطريق الطويل البدي: اسمع صوته الغريب حتى توصل مرتاح.",
    "قبل الطريق الطويل البدي: راقب حرارته حتى توصل مرتاح.",
    "قبل الطريق الطويل البدي: نظفه بانتظام حتى توصل مرتاح.",
    "قبل الطريق الطويل البدي: استعمل قطعة أصلية حتى توصل مرتاح.",
    "قبل الطريق الطويل البدي: سجل تاريخ تبديله بالتطبيق حتى توصل مرتاح.",
    "قبل الطريق الطويل البدي: افحصه قبل السفر حتى توصل مرتاح.",
    "قبل الطريق الطويل البدي: لا تعتمد على النظر بس حتى توصل مرتاح.",
    "قبل الطريق الطويل البدي: اسأل المساعد قبل ما تبدله حتى توصل مرتاح.",
  ];
  static const iraqPlaces = [
    "بغداد | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بغداد | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بغداد | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بغداد | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بغداد | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بغداد | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بغداد | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بغداد | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بغداد | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بغداد | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بغداد | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بغداد | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "البصرة | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "البصرة | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "البصرة | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "البصرة | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "البصرة | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "البصرة | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "البصرة | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "البصرة | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "البصرة | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "البصرة | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "البصرة | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "البصرة | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كربلاء | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كربلاء | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كربلاء | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كربلاء | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كربلاء | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كربلاء | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كربلاء | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كربلاء | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كربلاء | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كربلاء | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كربلاء | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كربلاء | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "النجف | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "النجف | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "النجف | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "النجف | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "النجف | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "النجف | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "النجف | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "النجف | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "النجف | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "النجف | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "النجف | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "النجف | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الموصل | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الموصل | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الموصل | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الموصل | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الموصل | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الموصل | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الموصل | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الموصل | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الموصل | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الموصل | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الموصل | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الموصل | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "أربيل | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "أربيل | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "أربيل | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "أربيل | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "أربيل | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "أربيل | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "أربيل | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "أربيل | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "أربيل | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "أربيل | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "أربيل | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "أربيل | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السليمانية | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السليمانية | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السليمانية | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السليمانية | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السليمانية | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السليمانية | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السليمانية | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السليمانية | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السليمانية | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السليمانية | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السليمانية | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السليمانية | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كركوك | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كركوك | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كركوك | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كركوك | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كركوك | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كركوك | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كركوك | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كركوك | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كركوك | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كركوك | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كركوك | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "كركوك | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الحلة | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الحلة | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الحلة | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الحلة | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الحلة | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الحلة | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الحلة | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الحلة | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الحلة | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الحلة | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الحلة | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الحلة | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الناصرية | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الناصرية | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الناصرية | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الناصرية | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الناصرية | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الناصرية | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الناصرية | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الناصرية | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الناصرية | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الناصرية | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الناصرية | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الناصرية | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "العمارة | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "العمارة | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "العمارة | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "العمارة | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "العمارة | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "العمارة | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "العمارة | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "العمارة | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "العمارة | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "العمارة | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "العمارة | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "العمارة | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الكوت | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الكوت | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الكوت | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الكوت | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الكوت | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الكوت | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الكوت | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الكوت | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الكوت | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الكوت | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الكوت | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الكوت | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الديوانية | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الديوانية | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الديوانية | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الديوانية | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الديوانية | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الديوانية | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الديوانية | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الديوانية | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الديوانية | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الديوانية | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الديوانية | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الديوانية | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السماوة | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السماوة | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السماوة | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السماوة | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السماوة | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السماوة | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السماوة | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السماوة | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السماوة | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السماوة | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السماوة | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "السماوة | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الرمادي | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الرمادي | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الرمادي | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الرمادي | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الرمادي | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الرمادي | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الرمادي | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الرمادي | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الرمادي | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الرمادي | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الرمادي | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الرمادي | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الفلوجة | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الفلوجة | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الفلوجة | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الفلوجة | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الفلوجة | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الفلوجة | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الفلوجة | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الفلوجة | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الفلوجة | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الفلوجة | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الفلوجة | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "الفلوجة | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بعقوبة | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بعقوبة | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بعقوبة | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بعقوبة | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بعقوبة | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بعقوبة | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بعقوبة | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بعقوبة | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بعقوبة | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بعقوبة | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بعقوبة | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "بعقوبة | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "تكريت | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "تكريت | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "تكريت | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "تكريت | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "تكريت | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "تكريت | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "تكريت | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "تكريت | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "تكريت | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "تكريت | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "تكريت | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "تكريت | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "دهوك | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "دهوك | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "دهوك | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "دهوك | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "دهوك | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "دهوك | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "دهوك | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "دهوك | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "دهوك | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "دهوك | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "دهوك | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "دهوك | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "زاخو | بانزينخانة | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "زاخو | ورشة تصليح | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "زاخو | كهربائي سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "زاخو | بنچرجي | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "زاخو | غسل سيارات | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "زاخو | محل قطع غيار | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "زاخو | مطعم | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "زاخو | كافيه | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "زاخو | استراحة طريق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "زاخو | مستشفى | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "زاخو | صيدلية | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
    "زاخو | فندق | دوس حتى تبحث عنه بالخريطة وتشوف المسافة ووقت الوصول",
  ];
  static const maintSchedule = [
    "5000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "5000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "10000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "15000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "20000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "25000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "30000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "35000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "40000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "45000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "50000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "55000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "60000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "65000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "70000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "75000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "80000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "85000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "90000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "95000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "100000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "105000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "110000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "115000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "120000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "125000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "130000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "135000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "140000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "145000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "150000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "155000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "160000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "165000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "170000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "175000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "180000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "185000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "190000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "195000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | دهن وفلتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | فلتر هوا | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | فلتر بانزين | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | بلكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | فحمات بريك | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | دسكات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | مي راديتر | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | دهن گير | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | قايش تايمن | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | بطارية | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | تايرات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | مساعدات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | بواجي وكويلات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | تنظيف بخاخات | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
    "200000 كم | تنظيف ثروتل | افحص أو بدّل حسب حالته وسجلها بصيانة التطبيق",
  ];
  static const carFaq = [
    "ليش تصرف بانزين هواي؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش تصرف بانزين هواي؟ لا تبدل قطع بالتخمين.",
    "ليش تصرف بانزين هواي؟ صوّر العطل واسأل المساعد.",
    "ليش تصرف بانزين هواي؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش تصرف بانزين هواي؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش تحمى؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش تحمى؟ لا تبدل قطع بالتخمين.",
    "ليش تحمى؟ صوّر العطل واسأل المساعد.",
    "ليش تحمى؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش تحمى؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش ترجف بالوكفة؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش ترجف بالوكفة؟ لا تبدل قطع بالتخمين.",
    "ليش ترجف بالوكفة؟ صوّر العطل واسأل المساعد.",
    "ليش ترجف بالوكفة؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش ترجف بالوكفة؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش ما تشتغل الصبح؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش ما تشتغل الصبح؟ لا تبدل قطع بالتخمين.",
    "ليش ما تشتغل الصبح؟ صوّر العطل واسأل المساعد.",
    "ليش ما تشتغل الصبح؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش ما تشتغل الصبح؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش صوتها عالي؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش صوتها عالي؟ لا تبدل قطع بالتخمين.",
    "ليش صوتها عالي؟ صوّر العطل واسأل المساعد.",
    "ليش صوتها عالي؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش صوتها عالي؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش الستيرن ثقيل؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش الستيرن ثقيل؟ لا تبدل قطع بالتخمين.",
    "ليش الستيرن ثقيل؟ صوّر العطل واسأل المساعد.",
    "ليش الستيرن ثقيل؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش الستيرن ثقيل؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش البريك يصفر؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش البريك يصفر؟ لا تبدل قطع بالتخمين.",
    "ليش البريك يصفر؟ صوّر العطل واسأل المساعد.",
    "ليش البريك يصفر؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش البريك يصفر؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش التبريد ضعيف؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش التبريد ضعيف؟ لا تبدل قطع بالتخمين.",
    "ليش التبريد ضعيف؟ صوّر العطل واسأل المساعد.",
    "ليش التبريد ضعيف؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش التبريد ضعيف؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش لمبة المحرك مشتغلة؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش لمبة المحرك مشتغلة؟ لا تبدل قطع بالتخمين.",
    "ليش لمبة المحرك مشتغلة؟ صوّر العطل واسأل المساعد.",
    "ليش لمبة المحرك مشتغلة؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش لمبة المحرك مشتغلة؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش الگير ينتع؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش الگير ينتع؟ لا تبدل قطع بالتخمين.",
    "ليش الگير ينتع؟ صوّر العطل واسأل المساعد.",
    "ليش الگير ينتع؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش الگير ينتع؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش تصرف بانزين هواي؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش تصرف بانزين هواي؟ لا تبدل قطع بالتخمين.",
    "ليش تصرف بانزين هواي؟ صوّر العطل واسأل المساعد.",
    "ليش تصرف بانزين هواي؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش تصرف بانزين هواي؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش تحمى؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش تحمى؟ لا تبدل قطع بالتخمين.",
    "ليش تحمى؟ صوّر العطل واسأل المساعد.",
    "ليش تحمى؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش تحمى؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش ترجف بالوكفة؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش ترجف بالوكفة؟ لا تبدل قطع بالتخمين.",
    "ليش ترجف بالوكفة؟ صوّر العطل واسأل المساعد.",
    "ليش ترجف بالوكفة؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش ترجف بالوكفة؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش ما تشتغل الصبح؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش ما تشتغل الصبح؟ لا تبدل قطع بالتخمين.",
    "ليش ما تشتغل الصبح؟ صوّر العطل واسأل المساعد.",
    "ليش ما تشتغل الصبح؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش ما تشتغل الصبح؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش صوتها عالي؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش صوتها عالي؟ لا تبدل قطع بالتخمين.",
    "ليش صوتها عالي؟ صوّر العطل واسأل المساعد.",
    "ليش صوتها عالي؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش صوتها عالي؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش الستيرن ثقيل؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش الستيرن ثقيل؟ لا تبدل قطع بالتخمين.",
    "ليش الستيرن ثقيل؟ صوّر العطل واسأل المساعد.",
    "ليش الستيرن ثقيل؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش الستيرن ثقيل؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش البريك يصفر؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش البريك يصفر؟ لا تبدل قطع بالتخمين.",
    "ليش البريك يصفر؟ صوّر العطل واسأل المساعد.",
    "ليش البريك يصفر؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش البريك يصفر؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش التبريد ضعيف؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش التبريد ضعيف؟ لا تبدل قطع بالتخمين.",
    "ليش التبريد ضعيف؟ صوّر العطل واسأل المساعد.",
    "ليش التبريد ضعيف؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش التبريد ضعيف؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش لمبة المحرك مشتغلة؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش لمبة المحرك مشتغلة؟ لا تبدل قطع بالتخمين.",
    "ليش لمبة المحرك مشتغلة؟ صوّر العطل واسأل المساعد.",
    "ليش لمبة المحرك مشتغلة؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش لمبة المحرك مشتغلة؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش الگير ينتع؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش الگير ينتع؟ لا تبدل قطع بالتخمين.",
    "ليش الگير ينتع؟ صوّر العطل واسأل المساعد.",
    "ليش الگير ينتع؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش الگير ينتع؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش تصرف بانزين هواي؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش تصرف بانزين هواي؟ لا تبدل قطع بالتخمين.",
    "ليش تصرف بانزين هواي؟ صوّر العطل واسأل المساعد.",
    "ليش تصرف بانزين هواي؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش تصرف بانزين هواي؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش تحمى؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش تحمى؟ لا تبدل قطع بالتخمين.",
    "ليش تحمى؟ صوّر العطل واسأل المساعد.",
    "ليش تحمى؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش تحمى؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش ترجف بالوكفة؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش ترجف بالوكفة؟ لا تبدل قطع بالتخمين.",
    "ليش ترجف بالوكفة؟ صوّر العطل واسأل المساعد.",
    "ليش ترجف بالوكفة؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش ترجف بالوكفة؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش ما تشتغل الصبح؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش ما تشتغل الصبح؟ لا تبدل قطع بالتخمين.",
    "ليش ما تشتغل الصبح؟ صوّر العطل واسأل المساعد.",
    "ليش ما تشتغل الصبح؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش ما تشتغل الصبح؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش صوتها عالي؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش صوتها عالي؟ لا تبدل قطع بالتخمين.",
    "ليش صوتها عالي؟ صوّر العطل واسأل المساعد.",
    "ليش صوتها عالي؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش صوتها عالي؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش الستيرن ثقيل؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش الستيرن ثقيل؟ لا تبدل قطع بالتخمين.",
    "ليش الستيرن ثقيل؟ صوّر العطل واسأل المساعد.",
    "ليش الستيرن ثقيل؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش الستيرن ثقيل؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش البريك يصفر؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش البريك يصفر؟ لا تبدل قطع بالتخمين.",
    "ليش البريك يصفر؟ صوّر العطل واسأل المساعد.",
    "ليش البريك يصفر؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش البريك يصفر؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش التبريد ضعيف؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش التبريد ضعيف؟ لا تبدل قطع بالتخمين.",
    "ليش التبريد ضعيف؟ صوّر العطل واسأل المساعد.",
    "ليش التبريد ضعيف؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش التبريد ضعيف؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش لمبة المحرك مشتغلة؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش لمبة المحرك مشتغلة؟ لا تبدل قطع بالتخمين.",
    "ليش لمبة المحرك مشتغلة؟ صوّر العطل واسأل المساعد.",
    "ليش لمبة المحرك مشتغلة؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش لمبة المحرك مشتغلة؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش الگير ينتع؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش الگير ينتع؟ لا تبدل قطع بالتخمين.",
    "ليش الگير ينتع؟ صوّر العطل واسأل المساعد.",
    "ليش الگير ينتع؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش الگير ينتع؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش تصرف بانزين هواي؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش تصرف بانزين هواي؟ لا تبدل قطع بالتخمين.",
    "ليش تصرف بانزين هواي؟ صوّر العطل واسأل المساعد.",
    "ليش تصرف بانزين هواي؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش تصرف بانزين هواي؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش تحمى؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش تحمى؟ لا تبدل قطع بالتخمين.",
    "ليش تحمى؟ صوّر العطل واسأل المساعد.",
    "ليش تحمى؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش تحمى؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش ترجف بالوكفة؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش ترجف بالوكفة؟ لا تبدل قطع بالتخمين.",
    "ليش ترجف بالوكفة؟ صوّر العطل واسأل المساعد.",
    "ليش ترجف بالوكفة؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش ترجف بالوكفة؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش ما تشتغل الصبح؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش ما تشتغل الصبح؟ لا تبدل قطع بالتخمين.",
    "ليش ما تشتغل الصبح؟ صوّر العطل واسأل المساعد.",
    "ليش ما تشتغل الصبح؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش ما تشتغل الصبح؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش صوتها عالي؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش صوتها عالي؟ لا تبدل قطع بالتخمين.",
    "ليش صوتها عالي؟ صوّر العطل واسأل المساعد.",
    "ليش صوتها عالي؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش صوتها عالي؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش الستيرن ثقيل؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش الستيرن ثقيل؟ لا تبدل قطع بالتخمين.",
    "ليش الستيرن ثقيل؟ صوّر العطل واسأل المساعد.",
    "ليش الستيرن ثقيل؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش الستيرن ثقيل؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش البريك يصفر؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش البريك يصفر؟ لا تبدل قطع بالتخمين.",
    "ليش البريك يصفر؟ صوّر العطل واسأل المساعد.",
    "ليش البريك يصفر؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش البريك يصفر؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش التبريد ضعيف؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش التبريد ضعيف؟ لا تبدل قطع بالتخمين.",
    "ليش التبريد ضعيف؟ صوّر العطل واسأل المساعد.",
    "ليش التبريد ضعيف؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش التبريد ضعيف؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش لمبة المحرك مشتغلة؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش لمبة المحرك مشتغلة؟ لا تبدل قطع بالتخمين.",
    "ليش لمبة المحرك مشتغلة؟ صوّر العطل واسأل المساعد.",
    "ليش لمبة المحرك مشتغلة؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش لمبة المحرك مشتغلة؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش الگير ينتع؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش الگير ينتع؟ لا تبدل قطع بالتخمين.",
    "ليش الگير ينتع؟ صوّر العطل واسأل المساعد.",
    "ليش الگير ينتع؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش الگير ينتع؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش تصرف بانزين هواي؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش تصرف بانزين هواي؟ لا تبدل قطع بالتخمين.",
    "ليش تصرف بانزين هواي؟ صوّر العطل واسأل المساعد.",
    "ليش تصرف بانزين هواي؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش تصرف بانزين هواي؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش تحمى؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش تحمى؟ لا تبدل قطع بالتخمين.",
    "ليش تحمى؟ صوّر العطل واسأل المساعد.",
    "ليش تحمى؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش تحمى؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش ترجف بالوكفة؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش ترجف بالوكفة؟ لا تبدل قطع بالتخمين.",
    "ليش ترجف بالوكفة؟ صوّر العطل واسأل المساعد.",
    "ليش ترجف بالوكفة؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش ترجف بالوكفة؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش ما تشتغل الصبح؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش ما تشتغل الصبح؟ لا تبدل قطع بالتخمين.",
    "ليش ما تشتغل الصبح؟ صوّر العطل واسأل المساعد.",
    "ليش ما تشتغل الصبح؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش ما تشتغل الصبح؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش صوتها عالي؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش صوتها عالي؟ لا تبدل قطع بالتخمين.",
    "ليش صوتها عالي؟ صوّر العطل واسأل المساعد.",
    "ليش صوتها عالي؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش صوتها عالي؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش الستيرن ثقيل؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش الستيرن ثقيل؟ لا تبدل قطع بالتخمين.",
    "ليش الستيرن ثقيل؟ صوّر العطل واسأل المساعد.",
    "ليش الستيرن ثقيل؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش الستيرن ثقيل؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش البريك يصفر؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش البريك يصفر؟ لا تبدل قطع بالتخمين.",
    "ليش البريك يصفر؟ صوّر العطل واسأل المساعد.",
    "ليش البريك يصفر؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش البريك يصفر؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش التبريد ضعيف؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش التبريد ضعيف؟ لا تبدل قطع بالتخمين.",
    "ليش التبريد ضعيف؟ صوّر العطل واسأل المساعد.",
    "ليش التبريد ضعيف؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش التبريد ضعيف؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش لمبة المحرك مشتغلة؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش لمبة المحرك مشتغلة؟ لا تبدل قطع بالتخمين.",
    "ليش لمبة المحرك مشتغلة؟ صوّر العطل واسأل المساعد.",
    "ليش لمبة المحرك مشتغلة؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش لمبة المحرك مشتغلة؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش الگير ينتع؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش الگير ينتع؟ لا تبدل قطع بالتخمين.",
    "ليش الگير ينتع؟ صوّر العطل واسأل المساعد.",
    "ليش الگير ينتع؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش الگير ينتع؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش تصرف بانزين هواي؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش تصرف بانزين هواي؟ لا تبدل قطع بالتخمين.",
    "ليش تصرف بانزين هواي؟ صوّر العطل واسأل المساعد.",
    "ليش تصرف بانزين هواي؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش تصرف بانزين هواي؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش تحمى؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش تحمى؟ لا تبدل قطع بالتخمين.",
    "ليش تحمى؟ صوّر العطل واسأل المساعد.",
    "ليش تحمى؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش تحمى؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش ترجف بالوكفة؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش ترجف بالوكفة؟ لا تبدل قطع بالتخمين.",
    "ليش ترجف بالوكفة؟ صوّر العطل واسأل المساعد.",
    "ليش ترجف بالوكفة؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش ترجف بالوكفة؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش ما تشتغل الصبح؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش ما تشتغل الصبح؟ لا تبدل قطع بالتخمين.",
    "ليش ما تشتغل الصبح؟ صوّر العطل واسأل المساعد.",
    "ليش ما تشتغل الصبح؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش ما تشتغل الصبح؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش صوتها عالي؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش صوتها عالي؟ لا تبدل قطع بالتخمين.",
    "ليش صوتها عالي؟ صوّر العطل واسأل المساعد.",
    "ليش صوتها عالي؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش صوتها عالي؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش الستيرن ثقيل؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش الستيرن ثقيل؟ لا تبدل قطع بالتخمين.",
    "ليش الستيرن ثقيل؟ صوّر العطل واسأل المساعد.",
    "ليش الستيرن ثقيل؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش الستيرن ثقيل؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش البريك يصفر؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش البريك يصفر؟ لا تبدل قطع بالتخمين.",
    "ليش البريك يصفر؟ صوّر العطل واسأل المساعد.",
    "ليش البريك يصفر؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش البريك يصفر؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش التبريد ضعيف؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش التبريد ضعيف؟ لا تبدل قطع بالتخمين.",
    "ليش التبريد ضعيف؟ صوّر العطل واسأل المساعد.",
    "ليش التبريد ضعيف؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش التبريد ضعيف؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش لمبة المحرك مشتغلة؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش لمبة المحرك مشتغلة؟ لا تبدل قطع بالتخمين.",
    "ليش لمبة المحرك مشتغلة؟ صوّر العطل واسأل المساعد.",
    "ليش لمبة المحرك مشتغلة؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش لمبة المحرك مشتغلة؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
    "ليش الگير ينتع؟ ابدأ بالأسهل والأرخص فحصاً.",
    "ليش الگير ينتع؟ لا تبدل قطع بالتخمين.",
    "ليش الگير ينتع؟ صوّر العطل واسأل المساعد.",
    "ليش الگير ينتع؟ افحص بالكمبيوتر إذا اللمبة مشتغلة.",
    "ليش الگير ينتع؟ راقب شوكت تصير: باردة لو حارة، واكفة لو تمشي.",
  ];
  static const dialectPhrases = [
    "عراقي | الطريق | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الطريق | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الطريق | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الطريق | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | العطل | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | العطل | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | العطل | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | العطل | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الصيانة | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الصيانة | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الصيانة | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الصيانة | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | البانزين | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | البانزين | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | البانزين | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | البانزين | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الأسعار | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الأسعار | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الأسعار | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الأسعار | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | السفر | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | السفر | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | السفر | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | السفر | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الازدحام | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الازدحام | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الازدحام | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | الازدحام | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | المخاطر | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | المخاطر | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | المخاطر | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "عراقي | المخاطر | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الطريق | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الطريق | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الطريق | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الطريق | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | العطل | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | العطل | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | العطل | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | العطل | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الصيانة | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الصيانة | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الصيانة | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الصيانة | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | البانزين | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | البانزين | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | البانزين | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | البانزين | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الأسعار | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الأسعار | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الأسعار | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الأسعار | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | السفر | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | السفر | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | السفر | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | السفر | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الازدحام | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الازدحام | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الازدحام | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | الازدحام | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | المخاطر | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | المخاطر | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | المخاطر | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "خليجي | المخاطر | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الطريق | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الطريق | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الطريق | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الطريق | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | العطل | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | العطل | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | العطل | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | العطل | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الصيانة | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الصيانة | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الصيانة | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الصيانة | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | البانزين | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | البانزين | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | البانزين | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | البانزين | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الأسعار | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الأسعار | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الأسعار | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الأسعار | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | السفر | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | السفر | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | السفر | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | السفر | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الازدحام | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الازدحام | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الازدحام | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | الازدحام | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | المخاطر | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | المخاطر | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | المخاطر | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "مصري | المخاطر | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الطريق | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الطريق | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الطريق | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الطريق | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | العطل | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | العطل | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | العطل | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | العطل | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الصيانة | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الصيانة | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الصيانة | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الصيانة | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | البانزين | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | البانزين | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | البانزين | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | البانزين | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الأسعار | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الأسعار | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الأسعار | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الأسعار | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | السفر | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | السفر | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | السفر | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | السفر | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الازدحام | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الازدحام | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الازدحام | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | الازدحام | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | المخاطر | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | المخاطر | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | المخاطر | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "شامي | المخاطر | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الطريق | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الطريق | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الطريق | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الطريق | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | العطل | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | العطل | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | العطل | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | العطل | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الصيانة | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الصيانة | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الصيانة | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الصيانة | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | البانزين | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | البانزين | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | البانزين | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | البانزين | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الأسعار | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الأسعار | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الأسعار | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الأسعار | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | السفر | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | السفر | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | السفر | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | السفر | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الازدحام | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الازدحام | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الازدحام | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | الازدحام | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | المخاطر | أسلوب هادئ: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | المخاطر | أسلوب سريع: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | المخاطر | أسلوب مضحك خفيف: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
    "فصحى | المخاطر | أسلوب رسمي: المساعد يجاوبك بنفس لهجتك وباختصار واضح وانت تسوق.",
  ];
  static const brandGuide = [
    "(?:وديني روح | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "(?:وديني روح | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "(?:وديني روح | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "(?:وديني روح | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "(?:وديني روح | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "(?:وديني روح | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "(?:وديني روح | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "(?:وديني روح | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "(?:وديني روح | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "(?:وديني روح | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "BAW BAW | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "BAW BAW | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "BAW BAW | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "BAW BAW | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "BAW BAW | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "BAW BAW | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "BAW BAW | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "BAW BAW | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "BAW BAW | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "BAW BAW | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "CEVO CEVO | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "CEVO CEVO | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "CEVO CEVO | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "CEVO CEVO | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "CEVO CEVO | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "CEVO CEVO | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "CEVO CEVO | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "CEVO CEVO | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "CEVO CEVO | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "CEVO CEVO | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "DFSK DFSK | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "DFSK DFSK | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "DFSK DFSK | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "DFSK DFSK | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "DFSK DFSK | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "DFSK DFSK | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "DFSK DFSK | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "DFSK DFSK | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "DFSK DFSK | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "DFSK DFSK | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GAZ GAZ | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GAZ GAZ | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GAZ GAZ | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GAZ GAZ | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GAZ GAZ | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GAZ GAZ | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GAZ GAZ | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GAZ GAZ | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GAZ GAZ | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GAZ GAZ | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GWM GWM | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GWM GWM | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GWM GWM | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GWM GWM | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GWM GWM | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GWM GWM | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GWM GWM | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GWM GWM | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GWM GWM | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "GWM GWM | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أفاتر Avatr | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أفاتر Avatr | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أفاتر Avatr | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أفاتر Avatr | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أفاتر Avatr | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أفاتر Avatr | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أفاتر Avatr | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أفاتر Avatr | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أفاتر Avatr | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أفاتر Avatr | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أومودا Omoda | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أومودا Omoda | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أومودا Omoda | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أومودا Omoda | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أومودا Omoda | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أومودا Omoda | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أومودا Omoda | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أومودا Omoda | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أومودا Omoda | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أومودا Omoda | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكس بانغ XPeng | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكس بانغ XPeng | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكس بانغ XPeng | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكس بانغ XPeng | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكس بانغ XPeng | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكس بانغ XPeng | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكس بانغ XPeng | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكس بانغ XPeng | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكس بانغ XPeng | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكس بانغ XPeng | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكسيد Exeed | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكسيد Exeed | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكسيد Exeed | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكسيد Exeed | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكسيد Exeed | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكسيد Exeed | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكسيد Exeed | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكسيد Exeed | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكسيد Exeed | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إكسيد Exeed | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إنفينيتي Infiniti | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إنفينيتي Infiniti | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إنفينيتي Infiniti | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إنفينيتي Infiniti | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إنفينيتي Infiniti | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إنفينيتي Infiniti | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إنفينيتي Infiniti | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إنفينيتي Infiniti | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إنفينيتي Infiniti | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إنفينيتي Infiniti | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيران خودرو Iran Khodro | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيران خودرو Iran Khodro | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيران خودرو Iran Khodro | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيران خودرو Iran Khodro | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيران خودرو Iran Khodro | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيران خودرو Iran Khodro | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيران خودرو Iran Khodro | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيران خودرو Iran Khodro | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيران خودرو Iran Khodro | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيران خودرو Iran Khodro | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أستون مارتن Aston Martin | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أستون مارتن Aston Martin | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أستون مارتن Aston Martin | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أستون مارتن Aston Martin | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أستون مارتن Aston Martin | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أستون مارتن Aston Martin | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أستون مارتن Aston Martin | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أستون مارتن Aston Martin | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أستون مارتن Aston Martin | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أستون مارتن Aston Martin | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ألفا روميو Alfa Romeo | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ألفا روميو Alfa Romeo | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ألفا روميو Alfa Romeo | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ألفا روميو Alfa Romeo | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ألفا روميو Alfa Romeo | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ألفا روميو Alfa Romeo | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ألفا روميو Alfa Romeo | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ألفا روميو Alfa Romeo | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ألفا روميو Alfa Romeo | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ألفا روميو Alfa Romeo | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أم هيرو M-Hero | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أم هيرو M-Hero | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أم هيرو M-Hero | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أم هيرو M-Hero | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أم هيرو M-Hero | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أم هيرو M-Hero | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أم هيرو M-Hero | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أم هيرو M-Hero | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أم هيرو M-Hero | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أم هيرو M-Hero | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أوبل Opel | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أوبل Opel | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أوبل Opel | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أوبل Opel | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أوبل Opel | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أوبل Opel | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أوبل Opel | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أوبل Opel | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أوبل Opel | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أوبل Opel | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تويوتا Toyota | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تويوتا Toyota | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تويوتا Toyota | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تويوتا Toyota | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تويوتا Toyota | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تويوتا Toyota | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تويوتا Toyota | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تويوتا Toyota | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تويوتا Toyota | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تويوتا Toyota | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاك JAC | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاك JAC | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاك JAC | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاك JAC | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاك JAC | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاك JAC | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاك JAC | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاك JAC | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاك JAC | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاك JAC | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاكوار Jaguar | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاكوار Jaguar | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاكوار Jaguar | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاكوار Jaguar | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاكوار Jaguar | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاكوار Jaguar | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاكوار Jaguar | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاكوار Jaguar | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاكوار Jaguar | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جاكوار Jaguar | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جايكو Jaecoo | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جايكو Jaecoo | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جايكو Jaecoo | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جايكو Jaecoo | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جايكو Jaecoo | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جايكو Jaecoo | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جايكو Jaecoo | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جايكو Jaecoo | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جايكو Jaecoo | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جايكو Jaecoo | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جنيسس Genesis | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جنيسس Genesis | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جنيسس Genesis | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جنيسس Genesis | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جنيسس Genesis | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جنيسس Genesis | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جنيسس Genesis | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جنيسس Genesis | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جنيسس Genesis | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جنيسس Genesis | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيتور Jetour | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيتور Jetour | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيتور Jetour | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيتور Jetour | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيتور Jetour | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيتور Jetour | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيتور Jetour | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيتور Jetour | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيتور Jetour | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيتور Jetour | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيلي Geely | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيلي Geely | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيلي Geely | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيلي Geely | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيلي Geely | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيلي Geely | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيلي Geely | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيلي Geely | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيلي Geely | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيلي Geely | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيب Jeep | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيب Jeep | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيب Jeep | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيب Jeep | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيب Jeep | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيب Jeep | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيب Jeep | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيب Jeep | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيب Jeep | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جيب Jeep | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي إم دبليو BMW | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي إم دبليو BMW | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي إم دبليو BMW | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي إم دبليو BMW | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي إم دبليو BMW | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي إم دبليو BMW | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي إم دبليو BMW | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي إم دبليو BMW | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي إم دبليو BMW | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي إم دبليو BMW | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي واي دي BYD | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي واي دي BYD | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي واي دي BYD | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي واي دي BYD | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي واي دي BYD | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي واي دي BYD | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي واي دي BYD | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي واي دي BYD | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي واي دي BYD | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بي واي دي BYD | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بيجو Peugeot | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بيجو Peugeot | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بيجو Peugeot | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بيجو Peugeot | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بيجو Peugeot | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بيجو Peugeot | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بيجو Peugeot | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بيجو Peugeot | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بيجو Peugeot | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بيجو Peugeot | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بولاريس Polaris | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بولاريس Polaris | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بولاريس Polaris | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بولاريس Polaris | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بولاريس Polaris | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بولاريس Polaris | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بولاريس Polaris | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بولاريس Polaris | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بولاريس Polaris | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بولاريس Polaris | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بونتياك Pontiac | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بونتياك Pontiac | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بونتياك Pontiac | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بونتياك Pontiac | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بونتياك Pontiac | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بونتياك Pontiac | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بونتياك Pontiac | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بونتياك Pontiac | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بونتياك Pontiac | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بونتياك Pontiac | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بويك Buick | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بويك Buick | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بويك Buick | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بويك Buick | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بويك Buick | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بويك Buick | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بويك Buick | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بويك Buick | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بويك Buick | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بويك Buick | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تسلا Tesla | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تسلا Tesla | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تسلا Tesla | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تسلا Tesla | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تسلا Tesla | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تسلا Tesla | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تسلا Tesla | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تسلا Tesla | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تسلا Tesla | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تسلا Tesla | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تانك Tank | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تانك Tank | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تانك Tank | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تانك Tank | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تانك Tank | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تانك Tank | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تانك Tank | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تانك Tank | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تانك Tank | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "تانك Tank | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أودي Audi | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أودي Audi | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أودي Audi | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أودي Audi | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أودي Audi | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أودي Audi | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أودي Audi | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أودي Audi | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أودي Audi | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أودي Audi | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أورا Ora | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أورا Ora | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أورا Ora | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أورا Ora | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أورا Ora | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أورا Ora | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أورا Ora | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أورا Ora | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أورا Ora | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أورا Ora | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بايك BAIC | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بايك BAIC | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بايك BAIC | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بايك BAIC | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بايك BAIC | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بايك BAIC | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بايك BAIC | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بايك BAIC | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بايك BAIC | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بايك BAIC | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بروتون Proton | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بروتون Proton | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بروتون Proton | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بروتون Proton | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بروتون Proton | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بروتون Proton | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بروتون Proton | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بروتون Proton | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بروتون Proton | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بروتون Proton | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بوجاتي Bugatti | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بوجاتي Bugatti | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بوجاتي Bugatti | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بوجاتي Bugatti | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بوجاتي Bugatti | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بوجاتي Bugatti | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بوجاتي Bugatti | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بوجاتي Bugatti | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بوجاتي Bugatti | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بوجاتي Bugatti | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بورش Porsche | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بورش Porsche | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بورش Porsche | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بورش Porsche | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بورش Porsche | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بورش Porsche | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بورش Porsche | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بورش Porsche | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بورش Porsche | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "بورش Porsche | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جينبي Jinbei | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جينبي Jinbei | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جينبي Jinbei | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جينبي Jinbei | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جينبي Jinbei | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جينبي Jinbei | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جينبي Jinbei | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جينبي Jinbei | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جينبي Jinbei | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جينبي Jinbei | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دادي أوتو Dadi | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دادي أوتو Dadi | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دادي أوتو Dadi | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دادي أوتو Dadi | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دادي أوتو Dadi | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دادي أوتو Dadi | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دادي أوتو Dadi | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دادي أوتو Dadi | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دادي أوتو Dadi | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دادي أوتو Dadi | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايهاتسو Daihatsu | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايهاتسو Daihatsu | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايهاتسو Daihatsu | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايهاتسو Daihatsu | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايهاتسو Daihatsu | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايهاتسو Daihatsu | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايهاتسو Daihatsu | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايهاتسو Daihatsu | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايهاتسو Daihatsu | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايهاتسو Daihatsu | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايو Daewoo | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايو Daewoo | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايو Daewoo | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايو Daewoo | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايو Daewoo | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايو Daewoo | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايو Daewoo | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايو Daewoo | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايو Daewoo | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دايو Daewoo | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دودج Dodge | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دودج Dodge | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دودج Dodge | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دودج Dodge | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دودج Dodge | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دودج Dodge | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دودج Dodge | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دودج Dodge | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دودج Dodge | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دودج Dodge | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دونج فينج Dongfeng | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دونج فينج Dongfeng | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دونج فينج Dongfeng | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دونج فينج Dongfeng | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دونج فينج Dongfeng | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دونج فينج Dongfeng | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دونج فينج Dongfeng | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دونج فينج Dongfeng | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دونج فينج Dongfeng | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دونج فينج Dongfeng | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ديبال Deepal | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ديبال Deepal | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ديبال Deepal | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ديبال Deepal | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ديبال Deepal | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ديبال Deepal | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ديبال Deepal | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ديبال Deepal | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ديبال Deepal | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ديبال Deepal | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دينزا Denza | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دينزا Denza | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دينزا Denza | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دينزا Denza | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دينزا Denza | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دينزا Denza | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دينزا Denza | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دينزا Denza | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دينزا Denza | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "دينزا Denza | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رام Ram | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رام Ram | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رام Ram | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رام Ram | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رام Ram | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رام Ram | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رام Ram | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رام Ram | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رام Ram | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رام Ram | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "روكس Rox | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "روكس Rox | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "روكس Rox | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "روكس Rox | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "روكس Rox | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "روكس Rox | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "روكس Rox | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "روكس Rox | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "روكس Rox | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "روكس Rox | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رولز رويس Rolls-Royce | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رولز رويس Rolls-Royce | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رولز رويس Rolls-Royce | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رولز رويس Rolls-Royce | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رولز رويس Rolls-Royce | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رولز رويس Rolls-Royce | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رولز رويس Rolls-Royce | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رولز رويس Rolls-Royce | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رولز رويس Rolls-Royce | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رولز رويس Rolls-Royce | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رووي Roewe | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رووي Roewe | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رووي Roewe | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رووي Roewe | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رووي Roewe | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رووي Roewe | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رووي Roewe | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رووي Roewe | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رووي Roewe | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رووي Roewe | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو Renault | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو Renault | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو Renault | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو Renault | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو Renault | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو Renault | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو Renault | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو Renault | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو Renault | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو Renault | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو سامسونج Renault Samsung | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو سامسونج Renault Samsung | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو سامسونج Renault Samsung | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو سامسونج Renault Samsung | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو سامسونج Renault Samsung | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو سامسونج Renault Samsung | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو سامسونج Renault Samsung | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو سامسونج Renault Samsung | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو سامسونج Renault Samsung | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "رينو سامسونج Renault Samsung | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زوتي Zotye | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زوتي Zotye | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زوتي Zotye | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زوتي Zotye | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زوتي Zotye | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زوتي Zotye | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زوتي Zotye | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زوتي Zotye | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زوتي Zotye | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زوتي Zotye | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيكر Zeekr | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيكر Zeekr | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيكر Zeekr | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيكر Zeekr | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيكر Zeekr | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيكر Zeekr | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيكر Zeekr | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيكر Zeekr | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيكر Zeekr | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيكر Zeekr | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيمر Zimmer | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيمر Zimmer | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيمر Zimmer | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيمر Zimmer | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيمر Zimmer | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيمر Zimmer | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيمر Zimmer | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيمر Zimmer | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيمر Zimmer | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "زيمر Zimmer | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساب Saab | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساب Saab | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساب Saab | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساب Saab | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساب Saab | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساب Saab | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساب Saab | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساب Saab | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساب Saab | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساب Saab | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساتورن Saturn | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساتورن Saturn | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساتورن Saturn | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساتورن Saturn | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساتورن Saturn | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساتورن Saturn | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساتورن Saturn | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساتورن Saturn | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساتورن Saturn | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ساتورن Saturn | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سانغ يونغ SsangYong | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سانغ يونغ SsangYong | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سانغ يونغ SsangYong | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سانغ يونغ SsangYong | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سانغ يونغ SsangYong | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سانغ يونغ SsangYong | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سانغ يونغ SsangYong | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سانغ يونغ SsangYong | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سانغ يونغ SsangYong | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سانغ يونغ SsangYong | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايبا Saipa | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايبا Saipa | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايبا Saipa | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايبا Saipa | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايبا Saipa | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايبا Saipa | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايبا Saipa | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايبا Saipa | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايبا Saipa | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايبا Saipa | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايون Scion | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايون Scion | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايون Scion | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايون Scion | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايون Scion | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايون Scion | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايون Scion | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايون Scion | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايون Scion | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سايون Scion | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سكودا Skoda | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سكودا Skoda | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سكودا Skoda | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سكودا Skoda | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سكودا Skoda | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سكودا Skoda | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سكودا Skoda | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سكودا Skoda | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سكودا Skoda | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سكودا Skoda | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سمارت Smart | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سمارت Smart | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سمارت Smart | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سمارت Smart | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سمارت Smart | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سمارت Smart | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سمارت Smart | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سمارت Smart | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سمارت Smart | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سمارت Smart | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوئيست Soueast | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوئيست Soueast | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوئيست Soueast | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوئيست Soueast | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوئيست Soueast | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوئيست Soueast | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوئيست Soueast | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوئيست Soueast | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوئيست Soueast | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوئيست Soueast | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوبارو Subaru | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوبارو Subaru | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوبارو Subaru | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوبارو Subaru | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوبارو Subaru | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوبارو Subaru | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوبارو Subaru | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوبارو Subaru | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوبارو Subaru | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوبارو Subaru | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوزوكي Suzuki | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوزوكي Suzuki | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوزوكي Suzuki | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوزوكي Suzuki | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوزوكي Suzuki | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوزوكي Suzuki | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوزوكي Suzuki | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوزوكي Suzuki | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوزوكي Suzuki | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سوزوكي Suzuki | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي إف موتو CFMoto | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي إف موتو CFMoto | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي إف موتو CFMoto | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي إف موتو CFMoto | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي إف موتو CFMoto | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي إف موتو CFMoto | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي إف موتو CFMoto | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي إف موتو CFMoto | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي إف موتو CFMoto | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي إف موتو CFMoto | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيات Seat | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيات Seat | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيات Seat | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيات Seat | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيات Seat | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيات Seat | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيات Seat | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيات Seat | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيات Seat | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيات Seat | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيتروين Citroen | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيتروين Citroen | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيتروين Citroen | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيتروين Citroen | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيتروين Citroen | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيتروين Citroen | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيتروين Citroen | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيتروين Citroen | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيتروين Citroen | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سيتروين Citroen | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي ام سي CMC | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي ام سي CMC | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي ام سي CMC | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي ام سي CMC | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي ام سي CMC | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي ام سي CMC | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي ام سي CMC | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي ام سي CMC | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي ام سي CMC | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سي ام سي CMC | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شانجان Changan | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شانجان Changan | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شانجان Changan | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شانجان Changan | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شانجان Changan | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شانجان Changan | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شانجان Changan | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شانجان Changan | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شانجان Changan | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شانجان Changan | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شاومي Xiaomi | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شاومي Xiaomi | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شاومي Xiaomi | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شاومي Xiaomi | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شاومي Xiaomi | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شاومي Xiaomi | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شاومي Xiaomi | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شاومي Xiaomi | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شاومي Xiaomi | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شاومي Xiaomi | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شيري Chery | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شيري Chery | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شيري Chery | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شيري Chery | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شيري Chery | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شيري Chery | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شيري Chery | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شيري Chery | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شيري Chery | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شيري Chery | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شفروليه Chevrolet | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شفروليه Chevrolet | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شفروليه Chevrolet | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شفروليه Chevrolet | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شفروليه Chevrolet | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شفروليه Chevrolet | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شفروليه Chevrolet | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شفروليه Chevrolet | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شفروليه Chevrolet | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "شفروليه Chevrolet | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاندرهول Vanderhall | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاندرهول Vanderhall | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاندرهول Vanderhall | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاندرهول Vanderhall | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاندرهول Vanderhall | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاندرهول Vanderhall | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاندرهول Vanderhall | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاندرهول Vanderhall | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاندرهول Vanderhall | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاندرهول Vanderhall | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاو FAW | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاو FAW | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاو FAW | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاو FAW | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاو FAW | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاو FAW | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاو FAW | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاو FAW | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاو FAW | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فاو FAW | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فراري Ferrari | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فراري Ferrari | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فراري Ferrari | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فراري Ferrari | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فراري Ferrari | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فراري Ferrari | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فراري Ferrari | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فراري Ferrari | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فراري Ferrari | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فراري Ferrari | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فوتون Foton | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فوتون Foton | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فوتون Foton | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فوتون Foton | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فوتون Foton | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فوتون Foton | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فوتون Foton | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فوتون Foton | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فوتون Foton | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فوتون Foton | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورثينج Forthing | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورثينج Forthing | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورثينج Forthing | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورثينج Forthing | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورثينج Forthing | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورثينج Forthing | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورثينج Forthing | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورثينج Forthing | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورثينج Forthing | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورثينج Forthing | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورد Ford | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورد Ford | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورد Ford | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورد Ford | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورد Ford | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورد Ford | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورد Ford | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورد Ford | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورد Ford | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فورد Ford | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولفو Volvo | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولفو Volvo | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولفو Volvo | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولفو Volvo | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولفو Volvo | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولفو Volvo | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولفو Volvo | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولفو Volvo | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولفو Volvo | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولفو Volvo | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولكسفاغن Volkswagen | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولكسفاغن Volkswagen | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولكسفاغن Volkswagen | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولكسفاغن Volkswagen | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولكسفاغن Volkswagen | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولكسفاغن Volkswagen | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولكسفاغن Volkswagen | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولكسفاغن Volkswagen | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولكسفاغن Volkswagen | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فولكسفاغن Volkswagen | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فويا Voyah | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فويا Voyah | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فويا Voyah | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فويا Voyah | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فويا Voyah | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فويا Voyah | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فويا Voyah | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فويا Voyah | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فويا Voyah | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فويا Voyah | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فيات Fiat | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فيات Fiat | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فيات Fiat | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فيات Fiat | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فيات Fiat | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فيات Fiat | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فيات Fiat | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فيات Fiat | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فيات Fiat | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فيات Fiat | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فين فاست VinFast | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فين فاست VinFast | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فين فاست VinFast | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فين فاست VinFast | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فين فاست VinFast | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فين فاست VinFast | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فين فاست VinFast | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فين فاست VinFast | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فين فاست VinFast | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "فين فاست VinFast | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاديلاك Cadillac | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاديلاك Cadillac | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاديلاك Cadillac | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاديلاك Cadillac | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاديلاك Cadillac | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاديلاك Cadillac | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاديلاك Cadillac | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاديلاك Cadillac | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاديلاك Cadillac | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاديلاك Cadillac | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاري Karry | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاري Karry | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاري Karry | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاري Karry | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاري Karry | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاري Karry | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاري Karry | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاري Karry | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاري Karry | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاري Karry | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاوازاكي Kawasaki | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاوازاكي Kawasaki | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاوازاكي Kawasaki | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاوازاكي Kawasaki | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاوازاكي Kawasaki | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاوازاكي Kawasaki | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاوازاكي Kawasaki | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاوازاكي Kawasaki | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاوازاكي Kawasaki | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاوازاكي Kawasaki | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاويي Kaiyi | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاويي Kaiyi | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاويي Kaiyi | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاويي Kaiyi | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاويي Kaiyi | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاويي Kaiyi | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاويي Kaiyi | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاويي Kaiyi | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاويي Kaiyi | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كاويي Kaiyi | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كايي Kaiyi | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كايي Kaiyi | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كايي Kaiyi | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كايي Kaiyi | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كايي Kaiyi | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كايي Kaiyi | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كايي Kaiyi | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كايي Kaiyi | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كايي Kaiyi | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كايي Kaiyi | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كرايسلر Chrysler | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كرايسلر Chrysler | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كرايسلر Chrysler | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كرايسلر Chrysler | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كرايسلر Chrysler | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كرايسلر Chrysler | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كرايسلر Chrysler | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كرايسلر Chrysler | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كرايسلر Chrysler | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كرايسلر Chrysler | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كيا Kia | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كيا Kia | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كيا Kia | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كيا Kia | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كيا Kia | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كيا Kia | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كيا Kia | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كيا Kia | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كيا Kia | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كيا Kia | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كينغ لونغ King Long | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كينغ لونغ King Long | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كينغ لونغ King Long | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كينغ لونغ King Long | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كينغ لونغ King Long | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كينغ لونغ King Long | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كينغ لونغ King Long | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كينغ لونغ King Long | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كينغ لونغ King Long | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "كينغ لونغ King Long | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لادا Lada | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لادا Lada | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لادا Lada | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لادا Lada | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لادا Lada | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لادا Lada | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لادا Lada | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لادا Lada | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لادا Lada | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لادا Lada | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لامبورغيني Lamborghini | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لامبورغيني Lamborghini | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لامبورغيني Lamborghini | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لامبورغيني Lamborghini | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لامبورغيني Lamborghini | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لامبورغيني Lamborghini | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لامبورغيني Lamborghini | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لامبورغيني Lamborghini | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لامبورغيني Lamborghini | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لامبورغيني Lamborghini | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لاند روفر Land Rover | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لاند روفر Land Rover | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لاند روفر Land Rover | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لاند روفر Land Rover | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لاند روفر Land Rover | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لاند روفر Land Rover | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لاند روفر Land Rover | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لاند روفر Land Rover | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لاند روفر Land Rover | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لاند روفر Land Rover | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لكزس Lexus | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لكزس Lexus | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لكزس Lexus | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لكزس Lexus | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لكزس Lexus | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لكزس Lexus | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لكزس Lexus | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لكزس Lexus | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لكزس Lexus | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لكزس Lexus | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ليفان Lifan | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ليفان Lifan | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ليفان Lifan | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ليفان Lifan | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ليفان Lifan | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ليفان Lifan | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ليفان Lifan | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ليفان Lifan | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ليفان Lifan | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ليفان Lifan | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينك أند كو Lynk & Co | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينك أند كو Lynk & Co | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينك أند كو Lynk & Co | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينك أند كو Lynk & Co | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينك أند كو Lynk & Co | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينك أند كو Lynk & Co | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينك أند كو Lynk & Co | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينك أند كو Lynk & Co | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينك أند كو Lynk & Co | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينك أند كو Lynk & Co | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينكولن Lincoln | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينكولن Lincoln | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينكولن Lincoln | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينكولن Lincoln | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينكولن Lincoln | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينكولن Lincoln | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينكولن Lincoln | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينكولن Lincoln | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينكولن Lincoln | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "لينكولن Lincoln | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازدا Mazda | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازدا Mazda | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازدا Mazda | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازدا Mazda | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازدا Mazda | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازدا Mazda | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازدا Mazda | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازدا Mazda | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازدا Mazda | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازدا Mazda | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازيراتي Maserati | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازيراتي Maserati | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازيراتي Maserati | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازيراتي Maserati | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازيراتي Maserati | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازيراتي Maserati | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازيراتي Maserati | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازيراتي Maserati | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازيراتي Maserati | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مازيراتي Maserati | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ماكسس Maxus | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ماكسس Maxus | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ماكسس Maxus | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ماكسس Maxus | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ماكسس Maxus | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ماكسس Maxus | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ماكسس Maxus | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ماكسس Maxus | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ماكسس Maxus | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ماكسس Maxus | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مايباخ Maybach | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مايباخ Maybach | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مايباخ Maybach | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مايباخ Maybach | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مايباخ Maybach | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مايباخ Maybach | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مايباخ Maybach | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مايباخ Maybach | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مايباخ Maybach | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مايباخ Maybach | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مرسيدس بنز Mercedes-Benz | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مرسيدس بنز Mercedes-Benz | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مرسيدس بنز Mercedes-Benz | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مرسيدس بنز Mercedes-Benz | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مرسيدس بنز Mercedes-Benz | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مرسيدس بنز Mercedes-Benz | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مرسيدس بنز Mercedes-Benz | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مرسيدس بنز Mercedes-Benz | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مرسيدس بنز Mercedes-Benz | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مرسيدس بنز Mercedes-Benz | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مكلارين McLaren | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مكلارين McLaren | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مكلارين McLaren | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مكلارين McLaren | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مكلارين McLaren | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مكلارين McLaren | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مكلارين McLaren | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مكلارين McLaren | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مكلارين McLaren | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "مكلارين McLaren | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "موريس Morris | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "موريس Morris | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "موريس Morris | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "موريس Morris | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "موريس Morris | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "موريس Morris | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "موريس Morris | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "موريس Morris | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "موريس Morris | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "موريس Morris | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوبيشي Mitsubishi | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوبيشي Mitsubishi | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوبيشي Mitsubishi | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوبيشي Mitsubishi | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوبيشي Mitsubishi | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوبيشي Mitsubishi | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوبيشي Mitsubishi | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوبيشي Mitsubishi | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوبيشي Mitsubishi | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوبيشي Mitsubishi | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوكا Mitsuoka | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوكا Mitsuoka | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوكا Mitsuoka | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوكا Mitsuoka | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوكا Mitsuoka | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوكا Mitsuoka | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوكا Mitsuoka | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوكا Mitsuoka | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوكا Mitsuoka | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميتسوكا Mitsuoka | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميركوري Mercury | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميركوري Mercury | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميركوري Mercury | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميركوري Mercury | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميركوري Mercury | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميركوري Mercury | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميركوري Mercury | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميركوري Mercury | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميركوري Mercury | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميركوري Mercury | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميني Mini | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميني Mini | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميني Mini | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميني Mini | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميني Mini | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميني Mini | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميني Mini | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميني Mini | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميني Mini | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ميني Mini | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيتا Neta | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيتا Neta | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيتا Neta | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيتا Neta | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيتا Neta | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيتا Neta | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيتا Neta | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيتا Neta | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيتا Neta | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيتا Neta | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيسان Nissan | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيسان Nissan | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيسان Nissan | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيسان Nissan | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيسان Nissan | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيسان Nissan | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيسان Nissan | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيسان Nissan | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيسان Nissan | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيسان Nissan | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيو Nio | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيو Nio | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيو Nio | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيو Nio | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيو Nio | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيو Nio | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيو Nio | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيو Nio | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيو Nio | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "نيو Nio | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافال Haval | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافال Haval | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافال Haval | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافال Haval | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافال Haval | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافال Haval | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافال Haval | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافال Haval | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافال Haval | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافال Haval | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافي Hafei | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافي Hafei | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافي Hafei | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافي Hafei | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافي Hafei | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافي Hafei | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافي Hafei | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافي Hafei | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافي Hafei | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هافي Hafei | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هاوتاي Hawtai | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هاوتاي Hawtai | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هاوتاي Hawtai | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هاوتاي Hawtai | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هاوتاي Hawtai | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هاوتاي Hawtai | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هاوتاي Hawtai | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هاوتاي Hawtai | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هاوتاي Hawtai | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هاوتاي Hawtai | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هايجر Higer | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هايجر Higer | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هايجر Higer | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هايجر Higer | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هايجر Higer | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هايجر Higer | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هايجر Higer | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هايجر Higer | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هايجر Higer | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هايجر Higer | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "همر Hummer | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "همر Hummer | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "همر Hummer | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "همر Hummer | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "همر Hummer | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "همر Hummer | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "همر Hummer | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "همر Hummer | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "همر Hummer | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "همر Hummer | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوانغهاي Huanghai | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوانغهاي Huanghai | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوانغهاي Huanghai | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوانغهاي Huanghai | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوانغهاي Huanghai | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوانغهاي Huanghai | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوانغهاي Huanghai | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوانغهاي Huanghai | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوانغهاي Huanghai | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوانغهاي Huanghai | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوندا Honda | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوندا Honda | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوندا Honda | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوندا Honda | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوندا Honda | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوندا Honda | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوندا Honda | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوندا Honda | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوندا Honda | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هوندا Honda | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هونشي Hongqi | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هونشي Hongqi | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هونشي Hongqi | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هونشي Hongqi | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هونشي Hongqi | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هونشي Hongqi | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هونشي Hongqi | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هونشي Hongqi | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هونشي Hongqi | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هونشي Hongqi | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيبتيك Hyptec | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيبتيك Hyptec | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيبتيك Hyptec | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيبتيك Hyptec | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيبتيك Hyptec | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيبتيك Hyptec | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيبتيك Hyptec | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيبتيك Hyptec | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيبتيك Hyptec | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيبتيك Hyptec | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيما Haima | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيما Haima | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيما Haima | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيما Haima | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيما Haima | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيما Haima | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيما Haima | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيما Haima | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيما Haima | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيما Haima | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هينو Hino | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هينو Hino | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هينو Hino | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هينو Hino | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هينو Hino | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هينو Hino | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هينو Hino | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هينو Hino | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هينو Hino | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هينو Hino | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيونداي Hyundai | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيونداي Hyundai | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيونداي Hyundai | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيونداي Hyundai | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيونداي Hyundai | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيونداي Hyundai | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيونداي Hyundai | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيونداي Hyundai | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيونداي Hyundai | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "هيونداي Hyundai | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "واز UAZ | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "واز UAZ | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "واز UAZ | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "واز UAZ | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "واز UAZ | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "واز UAZ | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "واز UAZ | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "واز UAZ | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "واز UAZ | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "واز UAZ | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ولينج Wuling | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ولينج Wuling | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ولينج Wuling | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ولينج Wuling | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ولينج Wuling | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ولينج Wuling | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ولينج Wuling | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ولينج Wuling | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ولينج Wuling | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "ولينج Wuling | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "يانغوانغ Yangwang | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "يانغوانغ Yangwang | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "يانغوانغ Yangwang | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "يانغوانغ Yangwang | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "يانغوانغ Yangwang | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "يانغوانغ Yangwang | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "يانغوانغ Yangwang | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "يانغوانغ Yangwang | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "يانغوانغ Yangwang | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "يانغوانغ Yangwang | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إم جي MG | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إم جي MG | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إم جي MG | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إم جي MG | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إم جي MG | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إم جي MG | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إم جي MG | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إم جي MG | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إم جي MG | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إم جي MG | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جي إم سي GMC | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جي إم سي GMC | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جي إم سي GMC | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جي إم سي GMC | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جي إم سي GMC | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جي إم سي GMC | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جي إم سي GMC | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جي إم سي GMC | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جي إم سي GMC | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "جي إم سي GMC | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيسوزو Isuzu | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيسوزو Isuzu | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيسوزو Isuzu | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيسوزو Isuzu | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيسوزو Isuzu | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيسوزو Isuzu | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيسوزو Isuzu | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيسوزو Isuzu | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيسوزو Isuzu | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "إيسوزو Isuzu | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سامند Samand | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سامند Samand | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سامند Samand | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سامند Samand | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سامند Samand | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سامند Samand | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سامند Samand | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سامند Samand | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سامند Samand | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "سامند Samand | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أخرى Other | أشهر موديلاتها بالعراق | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أخرى Other | قطع غيارها وتوفرها | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أخرى Other | صرف البانزين | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أخرى Other | أعطالها المعروفة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أخرى Other | أسعارها جديد ومستعمل | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أخرى Other | راحة السواقة | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أخرى Other | قيمة إعادة البيع | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أخرى Other | الصيانة الدورية | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أخرى Other | نصيحة قبل الشراء | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
    "أخرى Other | منو تناسبه | اسأل المساعد عنها ويا سنتها وموديلها حتى ينطيك جواب دقيق، وقارنها بغيرها من صفحة المقارنة",
  ];
  static const roadSigns = [
    "قف | معناه بالطريق العراقي",
    "قف | شنو تسوي من تشوفه",
    "قف | غرامة مخالفته تقريبية",
    "قف | نصيحة سلامة وياه",
    "أعط أولوية | معناه بالطريق العراقي",
    "أعط أولوية | شنو تسوي من تشوفه",
    "أعط أولوية | غرامة مخالفته تقريبية",
    "أعط أولوية | نصيحة سلامة وياه",
    "ممنوع الدخول | معناه بالطريق العراقي",
    "ممنوع الدخول | شنو تسوي من تشوفه",
    "ممنوع الدخول | غرامة مخالفته تقريبية",
    "ممنوع الدخول | نصيحة سلامة وياه",
    "حد سرعة | معناه بالطريق العراقي",
    "حد سرعة | شنو تسوي من تشوفه",
    "حد سرعة | غرامة مخالفته تقريبية",
    "حد سرعة | نصيحة سلامة وياه",
    "منعطف خطر | معناه بالطريق العراقي",
    "منعطف خطر | شنو تسوي من تشوفه",
    "منعطف خطر | غرامة مخالفته تقريبية",
    "منعطف خطر | نصيحة سلامة وياه",
    "مطب | معناه بالطريق العراقي",
    "مطب | شنو تسوي من تشوفه",
    "مطب | غرامة مخالفته تقريبية",
    "مطب | نصيحة سلامة وياه",
    "عبور مشاة | معناه بالطريق العراقي",
    "عبور مشاة | شنو تسوي من تشوفه",
    "عبور مشاة | غرامة مخالفته تقريبية",
    "عبور مشاة | نصيحة سلامة وياه",
    "مدرسة | معناه بالطريق العراقي",
    "مدرسة | شنو تسوي من تشوفه",
    "مدرسة | غرامة مخالفته تقريبية",
    "مدرسة | نصيحة سلامة وياه",
    "طريق زلق | معناه بالطريق العراقي",
    "طريق زلق | شنو تسوي من تشوفه",
    "طريق زلق | غرامة مخالفته تقريبية",
    "طريق زلق | نصيحة سلامة وياه",
    "أعمال طريق | معناه بالطريق العراقي",
    "أعمال طريق | شنو تسوي من تشوفه",
    "أعمال طريق | غرامة مخالفته تقريبية",
    "أعمال طريق | نصيحة سلامة وياه",
    "ممنوع الوقوف | معناه بالطريق العراقي",
    "ممنوع الوقوف | شنو تسوي من تشوفه",
    "ممنوع الوقوف | غرامة مخالفته تقريبية",
    "ممنوع الوقوف | نصيحة سلامة وياه",
    "اتجاه واحد | معناه بالطريق العراقي",
    "اتجاه واحد | شنو تسوي من تشوفه",
    "اتجاه واحد | غرامة مخالفته تقريبية",
    "اتجاه واحد | نصيحة سلامة وياه",
    "دوار | معناه بالطريق العراقي",
    "دوار | شنو تسوي من تشوفه",
    "دوار | غرامة مخالفته تقريبية",
    "دوار | نصيحة سلامة وياه",
    "جسر ضيق | معناه بالطريق العراقي",
    "جسر ضيق | شنو تسوي من تشوفه",
    "جسر ضيق | غرامة مخالفته تقريبية",
    "جسر ضيق | نصيحة سلامة وياه",
    "نزول حاد | معناه بالطريق العراقي",
    "نزول حاد | شنو تسوي من تشوفه",
    "نزول حاد | غرامة مخالفته تقريبية",
    "نزول حاد | نصيحة سلامة وياه",
    "صعود حاد | معناه بالطريق العراقي",
    "صعود حاد | شنو تسوي من تشوفه",
    "صعود حاد | غرامة مخالفته تقريبية",
    "صعود حاد | نصيحة سلامة وياه",
    "حيوانات | معناه بالطريق العراقي",
    "حيوانات | شنو تسوي من تشوفه",
    "حيوانات | غرامة مخالفته تقريبية",
    "حيوانات | نصيحة سلامة وياه",
    "إشارة ضوئية | معناه بالطريق العراقي",
    "إشارة ضوئية | شنو تسوي من تشوفه",
    "إشارة ضوئية | غرامة مخالفته تقريبية",
    "إشارة ضوئية | نصيحة سلامة وياه",
    "ممنوع التجاوز | معناه بالطريق العراقي",
    "ممنوع التجاوز | شنو تسوي من تشوفه",
    "ممنوع التجاوز | غرامة مخالفته تقريبية",
    "ممنوع التجاوز | نصيحة سلامة وياه",
    "نهاية المنع | معناه بالطريق العراقي",
    "نهاية المنع | شنو تسوي من تشوفه",
    "نهاية المنع | غرامة مخالفته تقريبية",
    "نهاية المنع | نصيحة سلامة وياه",
  ];
  static const emergencyGuide = [
    "بنچر بالطريق السريع | خطوة 1: هدّئ وافتح الرباعي",
    "بنچر بالطريق السريع | خطوة 2: وكف بمكان آمن بعيد عن السير",
    "بنچر بالطريق السريع | خطوة 3: اتصل بالطوارئ أو شخص تثق بيه",
    "بنچر بالطريق السريع | خطوة 4: شارك موقعك من التطبيق",
    "بنچر بالطريق السريع | خطوة 5: لا تفتح غطاء الراديتر وهي حارة",
    "بنچر بالطريق السريع | خطوة 6: صوّر المكان والضرر",
    "بنچر بالطريق السريع | خطوة 7: انتظر بمكان آمن",
    "حماوة مفاجئة | خطوة 1: هدّئ وافتح الرباعي",
    "حماوة مفاجئة | خطوة 2: وكف بمكان آمن بعيد عن السير",
    "حماوة مفاجئة | خطوة 3: اتصل بالطوارئ أو شخص تثق بيه",
    "حماوة مفاجئة | خطوة 4: شارك موقعك من التطبيق",
    "حماوة مفاجئة | خطوة 5: لا تفتح غطاء الراديتر وهي حارة",
    "حماوة مفاجئة | خطوة 6: صوّر المكان والضرر",
    "حماوة مفاجئة | خطوة 7: انتظر بمكان آمن",
    "انطفاء المحرك | خطوة 1: هدّئ وافتح الرباعي",
    "انطفاء المحرك | خطوة 2: وكف بمكان آمن بعيد عن السير",
    "انطفاء المحرك | خطوة 3: اتصل بالطوارئ أو شخص تثق بيه",
    "انطفاء المحرك | خطوة 4: شارك موقعك من التطبيق",
    "انطفاء المحرك | خطوة 5: لا تفتح غطاء الراديتر وهي حارة",
    "انطفاء المحرك | خطوة 6: صوّر المكان والضرر",
    "انطفاء المحرك | خطوة 7: انتظر بمكان آمن",
    "حادث لا سامح الله | خطوة 1: هدّئ وافتح الرباعي",
    "حادث لا سامح الله | خطوة 2: وكف بمكان آمن بعيد عن السير",
    "حادث لا سامح الله | خطوة 3: اتصل بالطوارئ أو شخص تثق بيه",
    "حادث لا سامح الله | خطوة 4: شارك موقعك من التطبيق",
    "حادث لا سامح الله | خطوة 5: لا تفتح غطاء الراديتر وهي حارة",
    "حادث لا سامح الله | خطوة 6: صوّر المكان والضرر",
    "حادث لا سامح الله | خطوة 7: انتظر بمكان آمن",
    "بطارية ميتة | خطوة 1: هدّئ وافتح الرباعي",
    "بطارية ميتة | خطوة 2: وكف بمكان آمن بعيد عن السير",
    "بطارية ميتة | خطوة 3: اتصل بالطوارئ أو شخص تثق بيه",
    "بطارية ميتة | خطوة 4: شارك موقعك من التطبيق",
    "بطارية ميتة | خطوة 5: لا تفتح غطاء الراديتر وهي حارة",
    "بطارية ميتة | خطوة 6: صوّر المكان والضرر",
    "بطارية ميتة | خطوة 7: انتظر بمكان آمن",
    "نفاد البانزين | خطوة 1: هدّئ وافتح الرباعي",
    "نفاد البانزين | خطوة 2: وكف بمكان آمن بعيد عن السير",
    "نفاد البانزين | خطوة 3: اتصل بالطوارئ أو شخص تثق بيه",
    "نفاد البانزين | خطوة 4: شارك موقعك من التطبيق",
    "نفاد البانزين | خطوة 5: لا تفتح غطاء الراديتر وهي حارة",
    "نفاد البانزين | خطوة 6: صوّر المكان والضرر",
    "نفاد البانزين | خطوة 7: انتظر بمكان آمن",
    "دخان من المحرك | خطوة 1: هدّئ وافتح الرباعي",
    "دخان من المحرك | خطوة 2: وكف بمكان آمن بعيد عن السير",
    "دخان من المحرك | خطوة 3: اتصل بالطوارئ أو شخص تثق بيه",
    "دخان من المحرك | خطوة 4: شارك موقعك من التطبيق",
    "دخان من المحرك | خطوة 5: لا تفتح غطاء الراديتر وهي حارة",
    "دخان من المحرك | خطوة 6: صوّر المكان والضرر",
    "دخان من المحرك | خطوة 7: انتظر بمكان آمن",
    "بريك ضعيف فجأة | خطوة 1: هدّئ وافتح الرباعي",
    "بريك ضعيف فجأة | خطوة 2: وكف بمكان آمن بعيد عن السير",
    "بريك ضعيف فجأة | خطوة 3: اتصل بالطوارئ أو شخص تثق بيه",
    "بريك ضعيف فجأة | خطوة 4: شارك موقعك من التطبيق",
    "بريك ضعيف فجأة | خطوة 5: لا تفتح غطاء الراديتر وهي حارة",
    "بريك ضعيف فجأة | خطوة 6: صوّر المكان والضرر",
    "بريك ضعيف فجأة | خطوة 7: انتظر بمكان آمن",
    "انزلاق بالمطر | خطوة 1: هدّئ وافتح الرباعي",
    "انزلاق بالمطر | خطوة 2: وكف بمكان آمن بعيد عن السير",
    "انزلاق بالمطر | خطوة 3: اتصل بالطوارئ أو شخص تثق بيه",
    "انزلاق بالمطر | خطوة 4: شارك موقعك من التطبيق",
    "انزلاق بالمطر | خطوة 5: لا تفتح غطاء الراديتر وهي حارة",
    "انزلاق بالمطر | خطوة 6: صوّر المكان والضرر",
    "انزلاق بالمطر | خطوة 7: انتظر بمكان آمن",
    "ضياع بالطريق | خطوة 1: هدّئ وافتح الرباعي",
    "ضياع بالطريق | خطوة 2: وكف بمكان آمن بعيد عن السير",
    "ضياع بالطريق | خطوة 3: اتصل بالطوارئ أو شخص تثق بيه",
    "ضياع بالطريق | خطوة 4: شارك موقعك من التطبيق",
    "ضياع بالطريق | خطوة 5: لا تفتح غطاء الراديتر وهي حارة",
    "ضياع بالطريق | خطوة 6: صوّر المكان والضرر",
    "ضياع بالطريق | خطوة 7: انتظر بمكان آمن",
  ];
  static const tripChecklist = [
    "قبل السفر | دهن المحرك | افحصه قبل يوم",
    "قبل السفر | دهن المحرك | افحصه صباح السفر",
    "قبل السفر | دهن المحرك | سجله بالتطبيق",
    "قبل السفر | دهن المحرك | إذا بيه شك بدله لا تجازف",
    "قبل السفر | مي الراديتر | افحصه قبل يوم",
    "قبل السفر | مي الراديتر | افحصه صباح السفر",
    "قبل السفر | مي الراديتر | سجله بالتطبيق",
    "قبل السفر | مي الراديتر | إذا بيه شك بدله لا تجازف",
    "قبل السفر | مي المساحات | افحصه قبل يوم",
    "قبل السفر | مي المساحات | افحصه صباح السفر",
    "قبل السفر | مي المساحات | سجله بالتطبيق",
    "قبل السفر | مي المساحات | إذا بيه شك بدله لا تجازف",
    "قبل السفر | ضغط التايرات | افحصه قبل يوم",
    "قبل السفر | ضغط التايرات | افحصه صباح السفر",
    "قبل السفر | ضغط التايرات | سجله بالتطبيق",
    "قبل السفر | ضغط التايرات | إذا بيه شك بدله لا تجازف",
    "قبل السفر | السبير والجك | افحصه قبل يوم",
    "قبل السفر | السبير والجك | افحصه صباح السفر",
    "قبل السفر | السبير والجك | سجله بالتطبيق",
    "قبل السفر | السبير والجك | إذا بيه شك بدله لا تجازف",
    "قبل السفر | الأنوار | افحصه قبل يوم",
    "قبل السفر | الأنوار | افحصه صباح السفر",
    "قبل السفر | الأنوار | سجله بالتطبيق",
    "قبل السفر | الأنوار | إذا بيه شك بدله لا تجازف",
    "قبل السفر | البريك | افحصه قبل يوم",
    "قبل السفر | البريك | افحصه صباح السفر",
    "قبل السفر | البريك | سجله بالتطبيق",
    "قبل السفر | البريك | إذا بيه شك بدله لا تجازف",
    "قبل السفر | البطارية | افحصه قبل يوم",
    "قبل السفر | البطارية | افحصه صباح السفر",
    "قبل السفر | البطارية | سجله بالتطبيق",
    "قبل السفر | البطارية | إذا بيه شك بدله لا تجازف",
    "قبل السفر | القوايش | افحصه قبل يوم",
    "قبل السفر | القوايش | افحصه صباح السفر",
    "قبل السفر | القوايش | سجله بالتطبيق",
    "قبل السفر | القوايش | إذا بيه شك بدله لا تجازف",
    "قبل السفر | التسريبات | افحصه قبل يوم",
    "قبل السفر | التسريبات | افحصه صباح السفر",
    "قبل السفر | التسريبات | سجله بالتطبيق",
    "قبل السفر | التسريبات | إذا بيه شك بدله لا تجازف",
    "قبل السفر | المساحات | افحصه قبل يوم",
    "قبل السفر | المساحات | افحصه صباح السفر",
    "قبل السفر | المساحات | سجله بالتطبيق",
    "قبل السفر | المساحات | إذا بيه شك بدله لا تجازف",
    "قبل السفر | الهورن | افحصه قبل يوم",
    "قبل السفر | الهورن | افحصه صباح السفر",
    "قبل السفر | الهورن | سجله بالتطبيق",
    "قبل السفر | الهورن | إذا بيه شك بدله لا تجازف",
    "قبل السفر | المرايات | افحصه قبل يوم",
    "قبل السفر | المرايات | افحصه صباح السفر",
    "قبل السفر | المرايات | سجله بالتطبيق",
    "قبل السفر | المرايات | إذا بيه شك بدله لا تجازف",
    "قبل السفر | حزام الأمان | افحصه قبل يوم",
    "قبل السفر | حزام الأمان | افحصه صباح السفر",
    "قبل السفر | حزام الأمان | سجله بالتطبيق",
    "قبل السفر | حزام الأمان | إذا بيه شك بدله لا تجازف",
    "قبل السفر | طفاية الحريق | افحصه قبل يوم",
    "قبل السفر | طفاية الحريق | افحصه صباح السفر",
    "قبل السفر | طفاية الحريق | سجله بالتطبيق",
    "قبل السفر | طفاية الحريق | إذا بيه شك بدله لا تجازف",
    "قبل السفر | مثلث التحذير | افحصه قبل يوم",
    "قبل السفر | مثلث التحذير | افحصه صباح السفر",
    "قبل السفر | مثلث التحذير | سجله بالتطبيق",
    "قبل السفر | مثلث التحذير | إذا بيه شك بدله لا تجازف",
  ];
  Widget dataPage(String title, List<String> items) {
    var q = '';
    return StatefulBuilder(builder: (ctx, setS) {
      final shown = items.where((e) =>
        e.toLowerCase().contains(q.toLowerCase())).toList();
      return Column(children: [
        Padding(padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: InputDecoration(hintText: 'ابحث بـ $title',
              prefixIcon: const Icon(Icons.search, color: gold),
              border: const OutlineInputBorder()),
            onChanged: (v) => setS(() => q = v))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(alignment: Alignment.centerRight,
            child: Text('${shown.length} نتيجة',
              style: TextStyle(color: muted)))),
        Expanded(child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: shown.length,
          itemBuilder: (_, i) => card(Text(shown[i],
            style: const TextStyle(fontSize: 16, height: 1.5))))),
      ]);
    });
  }
  Widget megaHubPage() {
    final entries = <List<dynamic>>[
      ['أكواد الأعطال', Icons.qr_code, () => openPage('أكواد الأعطال', dataPage('أكواد الأعطال', faultCodes))],
      ['قاموس السيارات', Icons.menu_book, () => openPage('قاموس السيارات', dataPage('قاموس السيارات', carDictionary))],
      ['نصائح ذهبية', Icons.lightbulb, () => openPage('نصائح ذهبية', dataPage('النصائح', carTips))],
      ['أماكن العراق', Icons.place, () => openPage('أماكن العراق', dataPage('الأماكن', iraqPlaces))],
      ['جدول الصيانة الكامل', Icons.build_circle, () => openPage('جدول الصيانة', dataPage('الصيانة', maintSchedule))],
      ['أسئلة شائعة', Icons.help, () => openPage('أسئلة شائعة', dataPage('الأسئلة', carFaq))],
      ['دليل الشركات', Icons.directions_car, () => openPage('دليل الشركات', dataPage('الشركات', brandGuide))],
      ['إشارات المرور', Icons.traffic, () => openPage('إشارات المرور', dataPage('الإشارات', roadSigns))],
      ['دليل الطوارئ', Icons.emergency, () => openPage('دليل الطوارئ', dataPage('الطوارئ', emergencyGuide))],
      ['تجهيز السفر', Icons.luggage, () => openPage('تجهيز السفر', dataPage('السفر', tripChecklist))],
      ['لهجات المساعدين', Icons.record_voice_over, () => openPage('لهجات المساعدين', dataPage('اللهجات', dialectPhrases))],
    ];
    return GridView.count(crossAxisCount: 2, padding: const EdgeInsets.all(16),
      crossAxisSpacing: 12, mainAxisSpacing: 12,
      children: [for (final e in entries)
        InkWell(onTap: e[2] as VoidCallback,
          child: card(Column(mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(e[1] as IconData, color: gold, size: 42),
              const SizedBox(height: 10),
              Text(e[0] as String, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18,
                  fontWeight: FontWeight.bold)),
            ])))]);
  }
  Widget analyticsPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.bar_chart, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("تحليلات مصاريفك", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("مصروفك الكلي",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("كلفة الكيلومتر",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("أكثر شي يصرف عليك",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("توقع مصروف الشهر الجاي",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("مقارنة ويا الشهر الماضي",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ تحليلات مصاريفك لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget fuelLogPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.local_gas_station, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("سجل البانزين", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("كل تعبئة تنسجل",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("الصرف الحقيقي لكل 100 كم",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("أرخص محطة جربتها",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تنبيه قبل ما يخلص التانكي",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ سجل البانزين لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget tiresPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.tire_repair, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("التايرات", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("ضغط الهوا الصحيح",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تاريخ الصنع",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("عمق النقشة",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("البلنص والميزانية",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("شوكت تبدلها",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ التايرات لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget batteryPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.battery_charging_full, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("البطارية", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("عمر البطارية",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("فحص الشحن",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("علامات ضعفها",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تنبيه قبل ما تموت",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ البطارية لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget insurancePage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.verified_user, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("التأمين والسنوية", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تاريخ الانتهاء",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تنبيه قبل شهر",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("صور الوثائق",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("أرقام الطوارئ",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ التأمين والسنوية لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget washPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.local_car_wash, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("غسل وتلميع", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("جدول الغسل",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("حماية الصبغ",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تنظيف الداخلية",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("أقرب مغسلة",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ غسل وتلميع لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget parkingPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.local_parking, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("مواقف ذكية", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("وين صفيت",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("صورة المكان",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("عداد وقت الوقوف",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تنبيه انتهاء الوقوف",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ مواقف ذكية لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget speedPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.speed, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("سرعتك المباشرة", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("سرعة GPS",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("حد السرعة بالطريق",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تنبيه التجاوز",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("متوسط سرعة الرحلة",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ سرعتك المباشرة لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget weatherRoadPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.cloud, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("طقس الطريق", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("حرارة اليوم",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("مطر وضباب",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("رياح على الطريق الطويل",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("نصيحة سواقة حسب الطقس",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ طقس الطريق لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget trustedShopsPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.handyman, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("ورش موثوقة", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تقييمات المستخدمين",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("اختصاص كل ورشة",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("أسعار تقريبية",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("حجز موعد",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ ورش موثوقة لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget partsPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.settings, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("قطع غيار", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("أصلي لو تجاري",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("أسعار تقريبية",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("وين تلگاها",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("رقم القطعة",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ قطع غيار لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget sellPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.sell, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("بيع سيارتك", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تقييم سعرها",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("صور إعلان مرتبة",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("وصف جاهز",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("نصائح التفاوض",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ بيع سيارتك لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget buyPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.shopping_cart, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("شراء سيارة", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("ميزانيتك",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("شنو يناسبك",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("فحص قبل الشراء",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تفاوض ذكي",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ شراء سيارة لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget longTripPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.route, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("سفرات طويلة", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("استراحات مقترحة",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("بانزين على الطريق",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("وقت الوصول",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("قائمة تجهيز",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ سفرات طويلة لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget safeDrivePage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.shield, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("سواقة آمنة", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("نقاط سواقتك",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("فرملة مفاجئة",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("سرعة زايدة",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("استعمال التلفون",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ سواقة آمنة لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget kidsPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.child_care, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("أطفال بالسيارة", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("كرسي الأطفال",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("قفل الأبواب",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("حرارة السيارة الواكفة",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تنبيه نسيان",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ أطفال بالسيارة لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget petPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.pets, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("حيوانك بالسيارة", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تثبيت آمن",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تهوية",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("استراحات",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("ما تتركه وحده",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ حيوانك بالسيارة لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget saveFuelPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.eco, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("توفير البانزين", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("سواقة هادئة",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("ضغط التايرات",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("وزن زايد",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("تبريد ذكي",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ توفير البانزين لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget seasonsPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.thermostat, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("شتا وصيف", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("حماوة الصيف",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("بطارية الشتا",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("مساحات المطر",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("ضباب الزجاج",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ شتا وصيف لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
  ]);
  Widget soundsPage() => ListView(padding: const EdgeInsets.all(16), children: [
    card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(Icons.graphic_eq, color: gold, size: 34),
        const SizedBox(width: 10),
        Text("أصوات غريبة", style: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.bold, color: gold))]),
      const SizedBox(height: 14),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("طقطقة",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("صفير",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("رجفة",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("طنين بالسرعة",
            style: const TextStyle(fontSize: 17))),
        ])),
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          const Icon(Icons.check_circle, color: gold, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text("صوت ويا الستيرن",
            style: const TextStyle(fontSize: 17))),
        ])),
    ])),
    ElevatedButton.icon(onPressed: () {
        setState(() => tab = 4);
        ask("ساعدني بـ أصوات غريبة لسيارتي خطوة خطوة");
      },
      icon: const Icon(Icons.mic),
      label: const Text('اسأل المساعد عنها')),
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
        style: TextStyle(color: muted)),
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
        style: TextStyle(color: muted)),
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
    Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Wrap(spacing: 8, children: [
        for (final d in ['العراقية','الخليجية','المصرية','الشامية','الفصحى'])
          ChoiceChip(label: Text(d), selected: dialect == d,
            selectedColor: gold,
            onSelected: (_) { setState(() => dialect = d); _save(); }),
        ActionChip(label: Text(geminiKey.isEmpty ? 'حط مفتاح الذكاء' : 'المفتاح محفوظ ✓'),
          onPressed: () => nameDialog('مفتاح Gemini المجاني', (v) {
            setState(() => geminiKey = v); _save();
            snack('انحفظ المفتاح بموبايلك، المساعد صار ذكي');
          })),
      ])),
    Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      child: Row(children: [
        Expanded(child: TextField(controller: chatCtl,
          decoration: InputDecoration(
            hintText: 'اسأل ${personas[persona]['name']} عن أي شي...',
            border: const OutlineInputBorder()),
          onSubmitted: (v) { if (v.trim().isNotEmpty) {
            ask(v.trim()); chatCtl.clear(); } })),
        const SizedBox(width: 8),
        FloatingActionButton.small(onPressed: () {
          if (chatCtl.text.trim().isNotEmpty) {
            ask(chatCtl.text.trim()); chatCtl.clear(); }
        }, backgroundColor: gold,
          child: const Icon(Icons.send, color: Colors.black)),
        const SizedBox(width: 8),
        FloatingActionButton.small(onPressed: mic,
          backgroundColor: listening ? Colors.redAccent : gold,
          child: Icon(listening ? Icons.stop : Icons.mic, color: Colors.black)),
      ])),
  ]);

  @override
  Widget build(BuildContext c) {
    if (!loaded) return const Scaffold(body: Center(child: CircularProgressIndicator(color: gold)));
    final setupDone = brand != null && model != null && year != null && odo != null;
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent,
        title: const Text('ما تنساها', style: TextStyle(color: gold, fontWeight: FontWeight.bold))),
      body: Stack(fit: StackFit.expand, children: [
        if (wallpaper64 != null) Image.memory(base64Decode(wallpaper64!),
          fit: BoxFit.cover),
        Container(decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: night
            ? [const Color(0xFF050510).withOpacity(wallpaper64 == null ? 1 : .72),
               const Color(0xFF14143D).withOpacity(wallpaper64 == null ? 1 : .88)]
            : [const Color(0xFFE8F6FF).withOpacity(wallpaper64 == null ? 1 : .68),
               const Color(0xFFBFE9FF).withOpacity(wallpaper64 == null ? 1 : .84)]))),
        !setupDone ? setup()
          : [dashboard(), maintenance(), money(), workshops(), assistant(), profile()][tab],
      ]),
      bottomNavigationBar: setupDone ? NavigationBar(
        backgroundColor: cardC, selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.build), label: 'صيانة'),
          NavigationDestination(icon: Icon(Icons.payments), label: 'مصاريف'),
          NavigationDestination(icon: Icon(Icons.map), label: 'ورش'),
          NavigationDestination(icon: Icon(Icons.mic), label: 'المساعد'),
          NavigationDestination(icon: Icon(Icons.person), label: 'حسابي'),
        ]) : null,
    );
  }
}

class RoutePainter extends CustomPainter {
  final List<Offset> pts;
  RoutePainter(this.pts);
  @override
  void paint(Canvas c, Size size) {
    if (pts.length < 2) return;
    final paint = Paint()..color = Colors.cyanAccent
      ..strokeWidth = 6..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) { path.lineTo(p.dx, p.dy); }
    c.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(RoutePainter old) => true;
}
