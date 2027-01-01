import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF080D16), systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const VardiyaApp());
}

class C {
  static const bg = Color(0xFF080D16), surface = Color(0xFF101826), surface2 = Color(0xFF172236);
  static const border = Color(0xFF1E2D45), sky = Color(0xFF38BDF8), txt = Color(0xFFF1F5F9), muted = Color(0xFF94A3B8);
  static const holFill = Color(0x55E11D48), holBorder = Color(0xFFFB7185), holTxt = Color(0xFFFFCDD5);
  static const relFill = Color(0x40D97706), relBorder = Color(0xFFF59E0B), relTxt = Color(0xFFFDE68A);
}

enum ShiftType { sabah, aksam, gece, izin, yillikIzin, mazeretIzin, idariIzin }

extension ShiftTypeExt on ShiftType {
  bool get isLeave => index >= 3;
  bool get isSpecialLeave => index >= 4;
  String get label => switch (this) {
    ShiftType.sabah => 'Sabah', ShiftType.aksam => 'Akşam', ShiftType.gece => 'Gece', ShiftType.izin => 'İzin',
    ShiftType.yillikIzin => 'Yıllık İzin', ShiftType.mazeretIzin => 'Mazeret İzni', ShiftType.idariIzin => 'İdari İzin',
  };
  String get shortLabel => switch (this) {
    ShiftType.yillikIzin => 'Yıllık', ShiftType.mazeretIzin => 'Mazeret', ShiftType.idariIzin => 'İdari', _ => label,
  };
  String get code => switch (this) {
    ShiftType.sabah => 'AM OPS', ShiftType.aksam => 'PM OPS', ShiftType.gece => 'NIGHT OPS', ShiftType.izin => 'OFF DUTY',
    ShiftType.yillikIzin => 'ANNUAL LEAVE', ShiftType.mazeretIzin => 'EXCUSE LEAVE', ShiftType.idariIzin => 'ADMIN LEAVE',
  };
  String get timeRange => switch (this) {
    ShiftType.sabah => '08:00 - 16:00', ShiftType.aksam => '16:00 - 00:00', ShiftType.gece => '00:00 - 08:00',
    ShiftType.izin => 'Dinlenme / İstirahat', ShiftType.yillikIzin => 'Yıllık İzin (Kapalı)',
    ShiftType.mazeretIzin => 'Mazeret İzni (Kapalı)', ShiftType.idariIzin => 'İdari İzin (Kapalı)',
  };
  IconData get icon => switch (this) {
    ShiftType.sabah => Icons.wb_twilight_rounded, ShiftType.aksam => Icons.flight_takeoff_rounded,
    ShiftType.gece => Icons.nights_stay_rounded, ShiftType.izin => Icons.airplanemode_inactive_rounded,
    ShiftType.yillikIzin => Icons.beach_access_rounded, ShiftType.mazeretIzin => Icons.event_note_rounded,
    ShiftType.idariIzin => Icons.verified_user_rounded,
  };
  Color get accent => switch (this) {
    ShiftType.sabah => const Color(0xFFFBBF24), ShiftType.aksam => const Color(0xFFFB923C),
    ShiftType.gece => const Color(0xFF60A5FA), ShiftType.izin => const Color(0xFF2DD4BF),
    ShiftType.yillikIzin => const Color(0xFF34D399), ShiftType.mazeretIzin => const Color(0xFFA78BFA),
    ShiftType.idariIzin => const Color(0xFFF472B6),
  };
  Color get pillBg => accent.withAlpha(36);
  Color get pillBorder => accent.withAlpha(115);
  Color get cellFill => accent.withAlpha(50);
  static ShiftType? fromKey(String? k) { for (final v in ShiftType.values) { if (v.name == k) return v; } return null; }
}

class TurkeyHolidays {
  static const _bayram = {
    '2026-03-19': 'ra', '2026-03-20': 'r1', '2026-03-21': 'r2', '2026-03-22': 'r3',
    '2026-05-26': 'ka', '2026-05-27': 'k1', '2026-05-28': 'k2', '2026-05-29': 'k3', '2026-05-30': 'k4',
    '2027-03-08': 'ra', '2027-03-09': 'r1', '2027-03-10': 'r2', '2027-03-11': 'r3',
    '2027-05-15': 'ka', '2027-05-16': 'k1', '2027-05-17': 'k2', '2027-05-18': 'k3', '2027-05-19': '19k4',
    '2028-02-25': 'ra', '2028-02-26': 'r1', '2028-02-27': 'r2', '2028-02-28': 'r3',
    '2028-05-04': 'ka', '2028-05-05': 'k1', '2028-05-06': 'k2', '2028-05-07': 'k3', '2028-05-08': 'k4',
    '2029-02-13': 'ra', '2029-02-14': 'r1', '2029-02-15': 'r2', '2029-02-16': 'r3',
    '2029-04-23': '23ka', '2029-04-24': 'k1', '2029-04-25': 'k2', '2029-04-26': 'k3', '2029-04-27': 'k4',
    '2030-02-03': 'ra', '2030-02-04': 'r1', '2030-02-05': 'r2', '2030-02-06': 'r3',
    '2030-04-12': 'ka', '2030-04-13': 'k1', '2030-04-14': 'k2', '2030-04-15': 'k3', '2030-04-16': 'k4',
  };
  static const _fixed = {
    '01-01': 'Yılbaşı|Yılbaşı Tatili', '04-23': '23 Nisan|Ulusal Egemenlik ve Çocuk Bayramı',
    '05-01': '1 Mayıs|Emek ve Dayanışma Günü', '05-19': '19 Mayıs|Atatürk\'ü Anma, Gençlik ve Spor Bayramı',
    '07-15': '15 Tem|Demokrasi ve Millî Birlik Günü', '08-30': '30 Ağu|Zafer Bayramı',
    '10-28': 'Arife|Cumhuriyet Bayramı Arifesi (Yarım Gün)', '10-29': '29 Ekim|Cumhuriyet Bayramı',
  };
  static const _rel = {
    '2026-01-15': 'mk', '2026-02-02': 'bk', '2026-02-19': 'rb', '2026-03-16': 'kg',
    '2026-06-16': 'hy', '2026-06-25': 'as', '2026-08-24': 'mv', '2026-12-10': 'uar',
    '2027-01-04': 'mk', '2027-01-22': 'bk', '2027-02-08': 'rb', '2027-03-05': 'kg',
    '2027-06-06': 'hy', '2027-06-15': 'as', '2027-08-13': 'mv', '2027-11-29': 'ua', '2027-12-02': 'rg', '2027-12-24': 'mk',
    '2028-01-11': 'bk', '2028-01-28': 'rb', '2028-02-22': 'kg', '2028-05-25': 'hy',
    '2028-06-03': 'as', '2028-08-02': 'mv', '2028-11-18': 'ua', '2028-11-23': 'rg', '2028-12-13': 'mk', '2028-12-30': 'bk',
    '2029-01-16': 'rb', '2029-02-10': 'kg', '2029-05-14': 'hy', '2029-05-23': 'as',
    '2029-07-23': 'mv', '2029-11-07': 'ua', '2029-11-08': 'rg', '2029-12-02': 'mk', '2029-12-20': 'bk',
    '2030-01-05': 'rb', '2030-01-30': 'kg', '2030-05-03': 'hy', '2030-05-12': 'as',
    '2030-07-12': 'mv', '2030-10-28': 'ua', '2030-10-31': 'rg', '2030-11-22': 'mk', '2030-12-09': 'bk', '2030-12-26': 'rb',
  };
  static (String, String, bool)? forDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0'), day = d.day.toString().padLeft(2, '0');
    final b = _bayram['${d.year}-$m-$day'];
    if (b != null) {
      return switch (b) {
        'ra' => ('Arife', 'Ramazan Bayramı Arifesi (Yarım Gün)', false), 'r1' => ('Ramazan 1', 'Ramazan Bayramı 1. Gün', false),
        'r2' => ('Ramazan 2', 'Ramazan Bayramı 2. Gün', false), 'r3' => ('Ramazan 3', 'Ramazan Bayramı 3. Gün', false),
        'ka' => ('Arife', 'Kurban Bayramı Arifesi (Yarım Gün)', false), 'k1' => ('Kurban 1', 'Kurban Bayramı 1. Gün', false),
        'k2' => ('Kurban 2', 'Kurban Bayramı 2. Gün', false), 'k3' => ('Kurban 3', 'Kurban Bayramı 3. Gün', false),
        'k4' => ('Kurban 4', 'Kurban Bayramı 4. Gün', false), '19k4' => ('19 May/K4', '19 Mayıs & Kurban Bayramı 4. Gün', true),
        '23ka' => ('23 Nisan', '23 Nisan & Kurban Bayramı Arifesi', true), _ => null,
      };
    }
    final f = _fixed['$m-$day'];
    if (f == null) return null;
    final p = f.split('|');
    return (p[0], p[1], true);
  }
  static (String, String)? religiousForDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0'), day = d.day.toString().padLeft(2, '0');
    final r = _rel['${d.year}-$m-$day'];
    if (r == null) return null;
    return switch (r) {
      'ua' => ('Üç Aylar', 'Üç Ayların Başlangıcı (1 Receb)'), 'rg' => ('Regaip', 'Regaip Kandili'),
      'uar' => ('Üç Ay/Reg', 'Üç Ayların Başlangıcı & Regaip Kandili'), 'mk' => ('Miraç', 'Miraç Kandili'),
      'bk' => ('Berat', 'Berat Kandili'), 'rb' => ('Ramazan', 'Ramazan Ayı Başlangıcı (1 Ramazan)'),
      'kg' => ('Kadir', 'Kadir Gecesi'), 'hy' => ('Hicri Yıl', 'Hicri Yılbaşı (1 Muharrem)'),
      'as' => ('Aşure', 'Aşure Günü (10 Muharrem)'), 'mv' => ('Mevlid', 'Mevlid Kandili'), _ => null,
    };
  }
}

class AlarmItem {
  final int id, hour, minute, snoozeMinutes;
  final String label, repeatMode, challenge, soundUri, soundTitle;
  final bool enabled, vibrate;
  final List<int> days;
  const AlarmItem({
    required this.id, required this.hour, required this.minute, required this.label, required this.enabled,
    required this.repeatMode, required this.challenge, this.days = const [1, 2, 3, 4, 5],
    this.soundUri = '', this.soundTitle = 'Varsayılan Alarm Sesi', this.vibrate = true, this.snoozeMinutes = 5,
  });
  AlarmItem copyWith({bool? enabled}) => AlarmItem(
    id: id, hour: hour, minute: minute, label: label, enabled: enabled ?? this.enabled, repeatMode: repeatMode,
    challenge: challenge, days: days, soundUri: soundUri, soundTitle: soundTitle, vibrate: vibrate, snoozeMinutes: snoozeMinutes,
  );
  Map<String, dynamic> toJson() => {
    'id': id, 'hour': hour, 'minute': minute, 'label': label, 'enabled': enabled, 'repeatMode': repeatMode,
    'challenge': challenge, 'days': days, 'soundUri': soundUri, 'soundTitle': soundTitle, 'vibrate': vibrate, 'snoozeMinutes': snoozeMinutes,
  };
  factory AlarmItem.fromJson(Map<String, dynamic> j) => AlarmItem(
    id: (j['id'] as num).toInt(), hour: (j['hour'] as num).toInt(), minute: (j['minute'] as num).toInt(),
    label: (j['label'] as String?) ?? 'Alarm', enabled: (j['enabled'] as bool?) ?? true,
    repeatMode: (j['repeatMode'] as String?) ?? 'daily', challenge: (j['challenge'] as String?) ?? 'math',
    days: (j['days'] as List?)?.map((e) => (e as num).toInt()).toList() ?? const [1, 2, 3, 4, 5],
    soundUri: (j['soundUri'] as String?) ?? '', soundTitle: (j['soundTitle'] as String?) ?? 'Varsayılan Alarm Sesi',
    vibrate: (j['vibrate'] as bool?) ?? true, snoozeMinutes: (j['snoozeMinutes'] as num?)?.toInt() ?? 5,
  );
  String get formattedTime => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  static const _dn = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
  String get repeatLabel {
    if (repeatMode == 'weekdays') {
      if (days.length == 7) return 'Her Gün';
      if (days.length == 5 && !days.contains(6) && !days.contains(7)) return 'Hafta İçi';
      if (days.length == 2 && days.contains(6) && days.contains(7)) return 'Hafta Sonu';
      final s = List<int>.from(days)..sort();
      return s.isEmpty ? 'Gün Seçilmedi' : s.map((d) => _dn[d - 1]).join(', ');
    }
    return switch (repeatMode) {
      'once' => 'Tek Sefer', 'workdays' => 'İş Günleri', 'sabah' => 'Sadece Sabah',
      'aksam' => 'Sadece Akşam', 'gece' => 'Sadece Gece', _ => 'Her Gün',
    };
  }
  String get challengeLabel => switch (challenge) { 'math' => 'Matematik Çöz', 'image' => 'Resim Bul (3x)', _ => 'Normal Kapat' };
}

class VardiyaApp extends StatelessWidget {
  const VardiyaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Vardiya Takvimi', debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: C.bg, colorScheme: const ColorScheme.dark(primary: C.sky, secondary: Color(0xFFFBBF24), surface: C.surface)),
    home: const HomeShell(),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  static const _pkg = 'com.vardiya.takvim.vardiya_takvimi', _alarmCh = MethodChannel('$_pkg/alarm');
  static const _mTr = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
  static const _mShort = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];
  static const _wShort = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
  static const _wFull = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
  static const _cycle = [ShiftType.sabah, ShiftType.sabah, ShiftType.aksam, ShiftType.aksam, ShiftType.gece, ShiftType.gece, ShiftType.izin, ShiftType.izin];

  int _tab = 0; // 0: Takvim, 1: Alarm, 2: Notlar, 3: Dışa Aktar
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month, 1), _anchor = DateTime(2026, 12, 4);
  int _expYear = DateTime.now().year;
  bool _expYearly = false, _exporting = false;
  Map<String, String> _overrides = {}, _notes = {};
  List<AlarmItem> _alarms = [];
  bool _loading = true, _permsOk = true;
  Offset? _dragStart;
  AlarmItem? _ringing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (Platform.isAndroid) {
      _alarmCh.setMethodCallHandler((c) async {
        if (c.method == 'onAlarmRinging' && c.arguments is String) _openRingingJson(c.arguments as String);
      });
    }
    _loadData();
  }

  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed && !_loading) { _syncWidgets(); _checkRinging(); _checkPerms(); _reloadNativeAlarms(); }
  }

  void _openRingingJson(String s) { try { setState(() => _ringing = AlarmItem.fromJson(Map<String, dynamic>.from(jsonDecode(s)))); } catch (_) {} }
  Future<void> _checkRinging() async { if (!Platform.isAndroid) return; try { final r = await _alarmCh.invokeMethod<String>('getRingingAlarm'); if (r != null && r.isNotEmpty) _openRingingJson(r); } catch (_) {} }
  Future<void> _checkPerms() async {
    if (!Platform.isAndroid) return;
    try { final r = await _alarmCh.invokeMethod<Map>('checkPermissions'); if (r != null && mounted) setState(() => _permsOk = r['notifications'] == true && r['exactAlarm'] == true && r['fullScreenIntent'] == true); } catch (_) {}
  }
  Future<void> _requestPerms() async {
    if (!Platform.isAndroid) return;
    try { await _alarmCh.invokeMethod('requestPermissions'); await Future.delayed(const Duration(milliseconds: 500)); await _checkPerms(); } catch (_) {}
  }
  Future<void> _reloadNativeAlarms() async {
    if (!Platform.isAndroid) return;
    try {
      final raw = await _alarmCh.invokeMethod<String>('getAlarmsJson');
      if (raw != null && raw.isNotEmpty) {
        final list = (jsonDecode(raw) as List).map((e) => AlarmItem.fromJson(Map<String, dynamic>.from(e))).toList();
        if (mounted) setState(() => _alarms = list);
        final p = await SharedPreferences.getInstance(); await p.setString('alarms', raw);
      }
    } catch (_) {}
  }

  String _dk(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _loadData() async {
    final p = await SharedPreferences.getInstance();
    final o = p.getString('overrides'), n = p.getString('notes'), a = p.getString('anchorDate'), al = p.getString('alarms');
    setState(() {
      if (o != null) _overrides = Map<String, String>.from(jsonDecode(o));
      if (n != null) _notes = Map<String, String>.from(jsonDecode(n));
      if (a != null) _anchor = DateTime.tryParse(a) ?? _anchor;
      if (al != null) _alarms = (jsonDecode(al) as List).map((e) => AlarmItem.fromJson(Map<String, dynamic>.from(e))).toList();
      _loading = false;
    });
    await _syncWidgets(); await _syncAlarms(); await _checkRinging(); await _checkPerms();
  }

  Future<void> _saveData() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('overrides', jsonEncode(_overrides)); await p.setString('notes', jsonEncode(_notes));
    await p.setString('anchorDate', _anchor.toIso8601String());
    await _syncWidgets(); await _syncAlarms();
  }

  Future<void> _saveAlarms() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('alarms', jsonEncode(_alarms.map((a) => a.toJson()).toList()));
    await _syncAlarms();
  }

  Future<void> _syncAlarms() async {
    if (!Platform.isAndroid) return;
    try { await _alarmCh.invokeMethod('syncAlarms', {'alarmsJson': jsonEncode(_alarms.map((a) => a.toJson()).toList())}); } catch (_) {}
  }

  Future<void> _syncWidgets() async {
    if (!Platform.isAndroid) return;
    try {
      await HomeWidget.saveWidgetData<String>('anchorDate', _anchor.toIso8601String());
      await HomeWidget.saveWidgetData<String>('overrides', jsonEncode(_overrides));
      await HomeWidget.saveWidgetData<String>('notes', jsonEncode(_notes));
      await HomeWidget.saveWidgetData<String>('overtime', '{}');
      for (final p in ['AyWidgetProvider', 'HaftaWidgetProvider', 'BugunWidgetProvider']) {
        await HomeWidget.updateWidget(androidName: p, qualifiedAndroidName: '$_pkg.$p');
      }
    } catch (_) {}
  }

  Future<void> _pinWidget(String prov, String title) async {
    if (!Platform.isAndroid) return;
    try {
      await _syncWidgets();
      if (await HomeWidget.isRequestPinWidgetSupported() == true) {
        await HomeWidget.requestPinWidget(name: prov, androidName: prov, qualifiedAndroidName: '$_pkg.$prov');
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$title için ana ekrana ekleme açıldı.')));
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ana ekrana basılı tutup Widgetlar menüsünden ekleyebilirsiniz.')));
      }
    } catch (_) {}
  }

  ShiftType _autoShift(DateTime d) {
    final diff = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(_anchor.year, _anchor.month, _anchor.day)).inDays;
    return _cycle[((diff % 8) + 8) % 8];
  }

  ShiftType _shiftFor(DateTime d) => ShiftTypeExt.fromKey(_overrides[_dk(d)]) ?? _autoShift(d);

  String _nextAlarmSummary(AlarmItem a) {
    if (!a.enabled) return 'Kapalı';
    final now = DateTime.now();
    for (int off = 0; off <= 30; off++) {
      final d = DateTime(now.year, now.month, now.day + off, a.hour, a.minute);
      if (!d.isAfter(now)) continue;
      final s = _shiftFor(d);
      final ok = switch (a.repeatMode) {
        'once' || 'daily' => true, 'weekdays' => a.days.contains(d.weekday),
        'workdays' => !s.isLeave, 'sabah' || 'aksam' || 'gece' => s.name == a.repeatMode, _ => true,
      };
      if (!ok) continue;
      final df = d.difference(now);
      if (off == 0) return 'Bugün • ${df.inHours} sa ${df.inMinutes % 60} dk sonra';
      if (off == 1) return 'Yarın ${a.formattedTime} • ${df.inHours} sa ${df.inMinutes % 60} dk sonra';
      return '${d.day} ${_mShort[d.month - 1]} (${_wShort[d.weekday - 1]}) • ${a.formattedTime}';
    }
    return '30 günde eşleşme yok';
  }

  Widget _handle() => Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))));
  InputDecoration _inDec(String label, {String? hint}) => InputDecoration(
    labelText: label, alignLabelWithHint: true, hintText: hint, hintStyle: const TextStyle(color: Colors.white24),
    labelStyle: const TextStyle(color: C.muted), filled: true, fillColor: C.surface2,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.border)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.border)),
  );
  void _changeMonth(int d) => setState(() => _month = DateTime(_month.year, _month.month + d, 1));
  void _goToToday() => setState(() { _month = DateTime(DateTime.now().year, DateTime.now().month, 1); _tab = 0; });

  Map<ShiftType, int> _yearLeaves(int yr) {
    int y = 0, m = 0, i = 0; final pre = '$yr-';
    for (final e in _overrides.entries) {
      if (!e.key.startsWith(pre)) continue;
      if (e.value == ShiftType.yillikIzin.name) y++;
      if (e.value == ShiftType.mazeretIzin.name) m++;
      if (e.value == ShiftType.idariIzin.name) i++;
    }
    return {ShiftType.yillikIzin: y, ShiftType.mazeretIzin: m, ShiftType.idariIzin: i};
  }

  Future<void> _openLeaveSheet() async {
    final now = DateTime.now();
    DateTimeRange range = DateTimeRange(start: DateTime(now.year, now.month, now.day), end: DateTime(now.year, now.month, now.day));
    ShiftType? sel = ShiftType.yillikIzin;
    bool skipHol = true;
    final noteCtrl = TextEditingController();
    await showModalBottomSheet(
      context: context, useSafeArea: true, isScrollControlled: true, backgroundColor: C.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final kb = MediaQuery.of(ctx).viewInsets.bottom, sb = MediaQuery.of(ctx).viewPadding.bottom, counts = _yearLeaves(_month.year);
        int cnt = 0;
        for (var d = range.start; !d.isAfter(range.end); d = DateTime(d.year, d.month, d.day + 1)) {
          if (sel != null && skipHol && TurkeyHolidays.forDate(d) != null) continue;
          cnt++;
        }
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, (kb > sb ? kb : sb) + 22),
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            _handle(), const SizedBox(height: 14),
            const Text('İzin Ekle / Günleri Kapat', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('${_month.year} Toplam: ${counts[ShiftType.yillikIzin]}g Yıllık • ${counts[ShiftType.mazeretIzin]}g Mazeret • ${counts[ShiftType.idariIzin]}g İdari', style: const TextStyle(fontSize: 12, color: C.sky, fontWeight: FontWeight.w600)),
            const SizedBox(height: 14),
            const Text('İzin Türü Seçin', style: TextStyle(color: C.muted, fontSize: 13, fontWeight: FontWeight.w600)), const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in [ShiftType.yillikIzin, ShiftType.mazeretIzin, ShiftType.idariIzin])
                ChoiceChip(avatar: Icon(s.icon, size: 16, color: sel == s ? s.accent : C.muted), label: Text(s.label), selected: sel == s, selectedColor: s.pillBg, backgroundColor: C.surface2, side: BorderSide(color: sel == s ? s.accent : C.border), labelStyle: TextStyle(color: sel == s ? s.accent : C.txt, fontWeight: FontWeight.w600), onSelected: (_) => setS(() => sel = s)),
              ChoiceChip(avatar: Icon(Icons.restore_rounded, size: 16, color: sel == null ? C.sky : C.muted), label: const Text('İzni Kaldır (Otomatik)'), selected: sel == null, selectedColor: C.sky.withAlpha(35), backgroundColor: C.surface2, side: BorderSide(color: sel == null ? C.sky : C.border), labelStyle: TextStyle(color: sel == null ? C.sky : C.txt), onSelected: (_) => setS(() => sel = null)),
            ]),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async { final p = await showDateRangePicker(context: ctx, firstDate: DateTime(2020), lastDate: DateTime(2035), initialDateRange: range, helpText: 'İzin Tarih Aralığı', saveText: 'Seç'); if (p != null) setS(() => range = p); },
              child: Container(width: double.infinity, padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: C.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.sky.withAlpha(110))), child: Row(children: [
                const Icon(Icons.date_range_rounded, color: C.sky), const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${range.start.day} ${_mShort[range.start.month - 1]} ${range.start.year}  →  ${range.end.day} ${_mShort[range.end.month - 1]} ${range.end.year}', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold)),
                  Text('Tarih aralığını seçmek için dokunun ($cnt gün)', style: const TextStyle(fontSize: 12, color: C.muted)),
                ])),
              ])),
            ),
            if (sel != null) ...[
              const SizedBox(height: 6),
              SwitchListTile(contentPadding: EdgeInsets.zero, dense: true, title: const Text('Resmî tatilleri atla', style: TextStyle(fontSize: 13.5)), subtitle: const Text('Tatil günlerini izin olarak kapatmaz', style: TextStyle(fontSize: 11, color: C.muted)), value: skipHol, activeThumbColor: C.sky, onChanged: (v) => setS(() => skipHol = v)),
              const SizedBox(height: 6),
              TextField(controller: noteCtrl, decoration: _inDec('İzin Notu (isteğe bağlı)', hint: 'Notunuzu buraya yazabilirsiniz...')),
            ],
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, height: 50, child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: sel?.accent ?? C.sky, foregroundColor: C.bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: () async {
                final nt = noteCtrl.text.trim();
                setState(() {
                  for (var d = range.start; !d.isAfter(range.end); d = DateTime(d.year, d.month, d.day + 1)) {
                    final k = _dk(d);
                    if (sel == null) { _overrides.remove(k); } else { if (skipHol && TurkeyHolidays.forDate(d) != null) continue; _overrides[k] = sel!.name; if (nt.isNotEmpty) _notes[k] = nt; }
                  }
                });
                await _saveData(); if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(sel == null ? 'Seçilen Günleri Aç ($cnt gün)' : '${sel!.label} Olarak Kapat ($cnt gün)', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            )),
          ])),
        );
      }),
    );
  }

  void _openWidgetSheet() {
    showModalBottomSheet(
      context: context, useSafeArea: true, isScrollControlled: true, backgroundColor: C.surface, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewPadding.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          _handle(), const SizedBox(height: 16),
          const Text('Ana Ekran Widget\'ları', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)), const SizedBox(height: 14),
          _wCard('4x3', 'Aylık Vardiya Takvimi', 'Bugün/Yarın şeridiyle tüm ayı görün.', Icons.calendar_view_month_rounded, () { Navigator.pop(ctx); _pinWidget('AyWidgetProvider', '4x3 Ay Widget'); }),
          const SizedBox(height: 10),
          _wCard('4x2', 'Haftalık Vardiya Şeridi', '7 günlük vardiya planı.', Icons.view_week_rounded, () { Navigator.pop(ctx); _pinWidget('HaftaWidgetProvider', '4x2 Hafta Widget'); }),
          const SizedBox(height: 10),
          _wCard('2x2', 'Bugün Vardiya Özeti', 'Bugünün vardiyası ve yarın.', Icons.today_rounded, () { Navigator.pop(ctx); _pinWidget('BugunWidgetProvider', '2x2 Bugün Widget'); }),
        ]),
      ),
    );
  }

  Widget _wCard(String b, String t, String s, IconData ic, VoidCallback onTap) => Container(
    padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: C.surface2, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.border)),
    child: Row(children: [
      Container(width: 46, height: 46, decoration: BoxDecoration(color: C.sky.withAlpha(28), borderRadius: BorderRadius.circular(12), border: Border.all(color: C.sky.withAlpha(110))), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(ic, size: 18, color: C.sky), Text(b, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: C.sky))])),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)), Text(s, style: const TextStyle(fontSize: 11.5, color: C.muted))])),
      ElevatedButton(onPressed: onTap, style: ElevatedButton.styleFrom(backgroundColor: C.sky, foregroundColor: C.bg, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))), child: const Text('Ekle', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
    ]),
  );

  void _openCycleSettings() {
    showModalBottomSheet(
      context: context, useSafeArea: true, backgroundColor: C.surface, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewPadding.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          _handle(), const SizedBox(height: 16),
          const Text('Vardiya Döngü Ayarı', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)), const SizedBox(height: 4),
          const Text('2 Sabah → 2 Akşam → 2 Gece → 2 İzin', style: TextStyle(color: C.sky, fontSize: 13)), const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: C.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Sabah 1. Gün Referansı', style: TextStyle(fontSize: 12, color: C.muted)), const SizedBox(height: 4),
                Text('${_anchor.day} ${_mTr[_anchor.month - 1]} ${_anchor.year}', style: const TextStyle(color: Color(0xFFFBBF24), fontSize: 15, fontWeight: FontWeight.bold)),
              ])),
              ElevatedButton(onPressed: () async { final p = await showDatePicker(context: context, initialDate: _anchor, firstDate: DateTime(2020), lastDate: DateTime(2035)); if (p != null) { setState(() => _anchor = p); setS(() {}); await _saveData(); } }, style: ElevatedButton.styleFrom(backgroundColor: C.sky, foregroundColor: C.bg), child: const Text('Değiştir', style: TextStyle(fontWeight: FontWeight.bold))),
            ]),
          ),
        ]),
      )),
    );
  }

  Future<void> _openMonthYearPicker() async {
    int yr = _month.year; final now = DateTime.now();
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
      backgroundColor: C.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: C.border)),
      title: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [IconButton(icon: const Icon(Icons.chevron_left_rounded), onPressed: () => setD(() => yr--)), Text('$yr', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), IconButton(icon: const Icon(Icons.chevron_right_rounded), onPressed: () => setD(() => yr++))]),
      content: SizedBox(width: 300, child: GridView.builder(
        shrinkWrap: true, itemCount: 12, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 2.1),
        itemBuilder: (_, i) {
          final m = i + 1, sel = yr == _month.year && m == _month.month;
          return InkWell(borderRadius: BorderRadius.circular(12), onTap: () { setState(() => _month = DateTime(yr, m, 1)); Navigator.pop(ctx); }, child: Container(alignment: Alignment.center, decoration: BoxDecoration(color: sel ? C.sky.withAlpha(45) : C.surface2, borderRadius: BorderRadius.circular(12), border: Border.all(color: sel ? C.sky : C.border)), child: Text(_mShort[i], style: TextStyle(fontWeight: sel ? FontWeight.bold : FontWeight.w500, color: sel ? C.sky : C.txt))));
        },
      )),
      actions: [TextButton(onPressed: () { setState(() => _month = DateTime(now.year, now.month, 1)); Navigator.pop(ctx); }, child: const Text('Bugüne Git', style: TextStyle(color: C.sky))), TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat', style: TextStyle(color: C.muted)))],
    )));
  }

  Future<void> _onDayTap(DateTime date) async {
    final key = _dk(date), noteCtrl = TextEditingController(text: _notes[key] ?? '');
    ShiftType sel = _shiftFor(date); bool useAuto = !_overrides.containsKey(key);
    final hol = TurkeyHolidays.forDate(date), rel = TurkeyHolidays.religiousForDate(date);
    await showModalBottomSheet(
      context: context, useSafeArea: true, isScrollControlled: true, backgroundColor: C.surface, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final kb = MediaQuery.of(ctx).viewInsets.bottom, sb = MediaQuery.of(ctx).viewPadding.bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, (kb > sb ? kb : sb) + 22),
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            _handle(), const SizedBox(height: 16),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${date.day} ${_mTr[date.month - 1]} ${date.year}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), Text('${sel.code} • ${sel.timeRange}', style: const TextStyle(color: C.muted, fontSize: 12))])),
              Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: sel.pillBg, borderRadius: BorderRadius.circular(10), border: Border.all(color: sel.pillBorder)), child: Row(children: [Icon(sel.icon, size: 16, color: sel.accent), const SizedBox(width: 6), Text(sel.label, style: TextStyle(color: sel.accent, fontWeight: FontWeight.bold))])),
            ]),
            if (hol != null) ...[const SizedBox(height: 10), Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: C.holFill, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.holBorder)), child: Row(children: [Icon(hol.$3 ? Icons.flag_rounded : Icons.nights_stay_rounded, size: 16, color: C.holBorder), const SizedBox(width: 8), Expanded(child: Text('Resmî Tatil: ${hol.$2}', style: const TextStyle(color: C.holTxt, fontWeight: FontWeight.bold, fontSize: 12.5)))]))],
            if (rel != null) ...[const SizedBox(height: 10), Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: C.relFill, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.relBorder)), child: Row(children: [const Icon(Icons.nights_stay_rounded, size: 16, color: C.relBorder), const SizedBox(width: 8), Expanded(child: Text('Dini Gün: ${rel.$2}', style: const TextStyle(color: C.relTxt, fontWeight: FontWeight.bold, fontSize: 12.5)))]))],
            const SizedBox(height: 16),
            const Text('Vardiya / İzin Durumu', style: TextStyle(color: C.muted, fontSize: 13, fontWeight: FontWeight.w600)), const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ...ShiftType.values.map((s) {
                final active = !useAuto && sel == s;
                return ChoiceChip(label: Text(s.label), selected: active, selectedColor: s.pillBg, backgroundColor: C.surface2, side: BorderSide(color: active ? s.accent : C.border), labelStyle: TextStyle(color: active ? s.accent : C.txt, fontWeight: FontWeight.w600, fontSize: 12.5), onSelected: (_) => setS(() { useAuto = false; sel = s; }));
              }),
              ChoiceChip(label: Text('Otomatik (${_autoShift(date).label})'), selected: useAuto, selectedColor: C.sky.withAlpha(35), backgroundColor: C.surface2, side: BorderSide(color: useAuto ? C.sky : C.border), labelStyle: TextStyle(color: useAuto ? C.sky : C.txt, fontSize: 12.5), onSelected: (_) => setS(() { useAuto = true; sel = _autoShift(date); })),
            ]),
            const SizedBox(height: 16),
            TextField(controller: noteCtrl, minLines: 3, maxLines: 5, keyboardType: TextInputType.multiline, textInputAction: TextInputAction.newline, decoration: _inDec('Uçuş / Gün Notu', hint: 'Notunuzu buraya yazabilirsiniz...')),
            const SizedBox(height: 18),
            SizedBox(width: double.infinity, height: 50, child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: C.sky, foregroundColor: C.bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: () async {
                setState(() { if (useAuto) { _overrides.remove(key); } else { _overrides[key] = sel.name; } final txt = noteCtrl.text.trim(); if (txt.isEmpty) { _notes.remove(key); } else { _notes[key] = txt; } });
                await _saveData(); if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Kaydet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            )),
          ])),
        );
      }),
    );
  }

  void _openSearchDialog() {
    String q = '';
    showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
      final res = _notes.entries.where((e) => e.value.toLowerCase().contains(q.toLowerCase())).toList()..sort((a, b) => a.key.compareTo(b.key));
      return AlertDialog(
        backgroundColor: C.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: C.border)), title: const Text('Notlarda Ara'),
        content: SizedBox(width: double.maxFinite, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(autofocus: true, decoration: InputDecoration(hintText: 'Not kelimesi yazın...', prefixIcon: const Icon(Icons.search), filled: true, fillColor: C.surface2, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)), onChanged: (v) => setD(() => q = v)),
          const SizedBox(height: 12),
          if (res.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Kayıtlı not bulunamadı.', style: TextStyle(color: C.muted)))
          else SizedBox(height: 200, child: ListView.builder(itemCount: res.length, itemBuilder: (_, i) { final d = DateTime.parse(res[i].key); return ListTile(dense: true, title: Text(res[i].value), subtitle: Text('${d.day} ${_mTr[d.month - 1]} ${d.year} • ${_shiftFor(d).label}', style: const TextStyle(color: C.muted)), onTap: () { setState(() { _month = DateTime(d.year, d.month, 1); _tab = 0; }); Navigator.pop(ctx); }); })),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat', style: TextStyle(color: C.sky)))],
      );
    }));
  }

  Future<Map<String, String>?> _pickPhoneSound(String curUri, String curTitle) async {
    final sounds = <Map<String, String>>[{'title': 'Varsayılan Alarm Sesi', 'uri': '', 'type': 'Sistem'}];
    if (Platform.isAndroid) { try { final raw = await _alarmCh.invokeMethod<List>('getSystemSounds'); if (raw != null) { for (final it in raw) { final m = Map<String, dynamic>.from(it as Map); sounds.add({'title': '${m['title'] ?? 'Ses'}', 'uri': '${m['uri'] ?? ''}', 'type': '${m['type'] ?? ''}'}); } } } catch (_) {} }
    if (!mounted) return null;
    String sUri = curUri, sTitle = curTitle;
    final picked = await showModalBottomSheet<Map<String, String>>(
      context: context, useSafeArea: true, isScrollControlled: true, backgroundColor: C.surface, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => SizedBox(height: MediaQuery.of(ctx).size.height * 0.68, child: Padding(padding: EdgeInsets.fromLTRB(18, 14, 18, MediaQuery.of(ctx).viewPadding.bottom + 16), child: Column(children: [
        _handle(), const SizedBox(height: 12),
        Row(children: [const Expanded(child: Text('Telefon Alarm / Zil Sesleri', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))), ElevatedButton(onPressed: () { if (Platform.isAndroid) _alarmCh.invokeMethod('stopPreview'); Navigator.pop(ctx, {'uri': sUri, 'title': sTitle}); }, style: ElevatedButton.styleFrom(backgroundColor: C.sky, foregroundColor: C.bg), child: const Text('Seç', style: TextStyle(fontWeight: FontWeight.bold)))]),
        const SizedBox(height: 8),
        Expanded(child: ListView.builder(itemCount: sounds.length, itemBuilder: (_, i) { final s = sounds[i], act = s['uri'] == sUri; return ListTile(dense: true, leading: Icon(act ? Icons.radio_button_checked : Icons.music_note_rounded, color: act ? C.sky : C.muted), title: Text(s['title']!, style: TextStyle(fontWeight: act ? FontWeight.bold : FontWeight.normal, color: act ? C.sky : C.txt)), subtitle: Text(s['type']!, style: const TextStyle(fontSize: 11, color: C.muted)), onTap: () { setS(() { sUri = s['uri']!; sTitle = s['title']!; }); if (Platform.isAndroid) _alarmCh.invokeMethod('previewSound', {'uri': sUri}); }); })),
      ])))),
    );
    if (Platform.isAndroid) { try { await _alarmCh.invokeMethod('stopPreview'); } catch (_) {} }
    return picked;
  }

  Future<void> _openAlarmEditor({AlarmItem? existing}) async {
    TimeOfDay picked = existing != null ? TimeOfDay(hour: existing.hour, minute: existing.minute) : const TimeOfDay(hour: 7, minute: 0);
    final labelCtrl = TextEditingController(text: existing?.label ?? 'Alarm');
    String rep = existing?.repeatMode ?? 'weekdays', chal = existing?.challenge ?? 'math', sUri = existing?.soundUri ?? '', sTitle = existing?.soundTitle ?? 'Varsayılan Alarm Sesi';
    final days = List<int>.from(existing?.days ?? [1, 2, 3, 4, 5]);
    bool vib = existing?.vibrate ?? true; int snooze = existing?.snoozeMinutes ?? 5;
    await showModalBottomSheet(
      context: context, useSafeArea: true, isScrollControlled: true, backgroundColor: C.surface, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final kb = MediaQuery.of(ctx).viewInsets.bottom, sb = MediaQuery.of(ctx).viewPadding.bottom;
        return Padding(padding: EdgeInsets.fromLTRB(20, 14, 20, (kb > sb ? kb : sb) + 22), child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          _handle(), const SizedBox(height: 14),
          Text(existing == null ? 'Yeni Alarm Kur' : 'Alarmı Düzenle', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 12),
          InkWell(borderRadius: BorderRadius.circular(16), onTap: () async { final t = await showTimePicker(context: ctx, initialTime: picked); if (t != null) setS(() => picked = t); }, child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 14), decoration: BoxDecoration(color: C.surface2, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.sky.withAlpha(110))), child: Column(children: [Text('${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: C.sky)), const Text('Saati değiştirmek için dokunun', style: TextStyle(fontSize: 12, color: C.muted))]))),
          const SizedBox(height: 12), TextField(controller: labelCtrl, decoration: _inDec('Alarm Adı')), const SizedBox(height: 14),
          const Text('Normal Günler / Vardiya Modu', style: TextStyle(color: C.muted, fontSize: 13, fontWeight: FontWeight.w600)), const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final e in [('weekdays', 'Gün Seç'), ('daily', 'Her Gün'), ('once', 'Tek Sefer'), ('sabah', 'Sadece Sabah'), ('aksam', 'Sadece Akşam'), ('gece', 'Sadece Gece'), ('workdays', 'İş Günleri')]) ChoiceChip(label: Text(e.$2), selected: rep == e.$1, selectedColor: C.sky.withAlpha(38), backgroundColor: C.surface2, side: BorderSide(color: rep == e.$1 ? C.sky : C.border), labelStyle: TextStyle(color: rep == e.$1 ? C.sky : C.txt, fontWeight: FontWeight.w600, fontSize: 12), onSelected: (_) => setS(() => rep = e.$1))]),
          if (rep == 'weekdays') ...[const SizedBox(height: 10), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate(7, (i) { final dv = i + 1, sel = days.contains(dv); return InkWell(borderRadius: BorderRadius.circular(10), onTap: () => setS(() { if (sel && days.length > 1) days.remove(dv); else if (!sel) days.add(dv); }), child: Container(width: 40, height: 36, alignment: Alignment.center, decoration: BoxDecoration(color: sel ? C.sky.withAlpha(45) : C.surface2, borderRadius: BorderRadius.circular(10), border: Border.all(color: sel ? C.sky : C.border)), child: Text(_wShort[i], style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: sel ? C.sky : C.muted)))); }))],
          const SizedBox(height: 14),
          InkWell(borderRadius: BorderRadius.circular(12), onTap: () async { final r = await _pickPhoneSound(sUri, sTitle); if (r != null) setS(() { sUri = r['uri'] ?? ''; sTitle = r['title'] ?? 'Varsayılan Alarm Sesi'; }); }, child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), decoration: BoxDecoration(color: C.surface2, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.border)), child: Row(children: [const Icon(Icons.music_note_rounded, color: C.sky, size: 20), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Alarm Sesi (Telefon Sesleri)', style: TextStyle(fontSize: 11, color: C.muted)), Text(sTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600))])), const Icon(Icons.chevron_right_rounded, color: C.muted)]))),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: SwitchListTile(contentPadding: EdgeInsets.zero, dense: true, title: const Text('Titreşim', style: TextStyle(fontSize: 13)), value: vib, activeThumbColor: C.sky, onChanged: (v) => setS(() => vib = v))),
            DropdownButton<int>(value: snooze, dropdownColor: C.surface2, underline: const SizedBox(), items: const [DropdownMenuItem(value: 5, child: Text('Ertele: 5 dk', style: TextStyle(fontSize: 13))), DropdownMenuItem(value: 10, child: Text('Ertele: 10 dk', style: TextStyle(fontSize: 13))), DropdownMenuItem(value: 15, child: Text('Ertele: 15 dk', style: TextStyle(fontSize: 13)))], onChanged: (v) { if (v != null) setS(() => snooze = v); }),
          ]),
          const SizedBox(height: 6), const Text('Alarm Kapatma Seçeneği', style: TextStyle(color: C.muted, fontSize: 13, fontWeight: FontWeight.w600)), const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final c in [('math', 'Matematik Hesap', Icons.calculate_rounded), ('image', 'Resim Bul (3x)', Icons.image_search_rounded), ('none', 'Normal Kapat', Icons.touch_app_rounded)]) ChoiceChip(avatar: Icon(c.$3, size: 16, color: chal == c.$1 ? const Color(0xFFFBBF24) : C.muted), label: Text(c.$2), selected: chal == c.$1, selectedColor: const Color(0xFFFBBF24).withAlpha(35), backgroundColor: C.surface2, side: BorderSide(color: chal == c.$1 ? const Color(0xFFFBBF24) : C.border), labelStyle: TextStyle(color: chal == c.$1 ? const Color(0xFFFBBF24) : C.txt, fontWeight: FontWeight.w600, fontSize: 12), onSelected: (_) => setS(() => chal = c.$1))]),
          const SizedBox(height: 18),
          SizedBox(width: double.infinity, height: 50, child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: C.sky, foregroundColor: C.bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            onPressed: () async {
              await _requestPerms();
              final item = AlarmItem(id: existing?.id ?? (DateTime.now().millisecondsSinceEpoch % 1000000), hour: picked.hour, minute: picked.minute, label: labelCtrl.text.trim().isEmpty ? 'Alarm' : labelCtrl.text.trim(), enabled: true, repeatMode: rep, challenge: chal, days: days, soundUri: sUri, soundTitle: sTitle, vibrate: vib, snoozeMinutes: snooze);
              setState(() { if (existing == null) { _alarms.add(item); } else { final i = _alarms.indexWhere((a) => a.id == existing.id); if (i != -1) _alarms[i] = item; } _alarms.sort((a, b) => a.hour != b.hour ? a.hour.compareTo(b.hour) : a.minute.compareTo(b.minute)); });
              await _saveAlarms(); if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Alarmı Kaydet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          )),
        ])));
      }),
    );
  }

  Future<void> _testAlarm(AlarmItem a) async { if (Platform.isAndroid) { try { await _alarmCh.invokeMethod('testAlarmNow', {'alarmJson': jsonEncode(a.toJson())}); } catch (_) {} } setState(() => _ringing = a); }
  Future<void> _stopRinging() async { if (Platform.isAndroid) { try { await _alarmCh.invokeMethod('stopRinging'); } catch (_) {} } setState(() => _ringing = null); await _reloadNativeAlarms(); }
  Future<void> _snoozeRinging() async { final m = _ringing?.snoozeMinutes ?? 5; if (Platform.isAndroid) { try { await _alarmCh.invokeMethod('snoozeRinging', {'minutes': m}); } catch (_) {} } setState(() => _ringing = null); if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Alarm $m dakika ertelendi.'))); }

  // --- OFFSCREEN EXPORT RENDERER (Ayni Goruntude PNG & PDF) ---
  Future<Uint8List> _captureWidget(Widget w, Size size, double ratio) async {
    final key = GlobalKey();
    final entry = OverlayEntry(builder: (_) => Stack(children: [
      Positioned(left: 0, top: 0, child: Material(type: MaterialType.transparency, child: SizedBox(width: size.width, height: size.height, child: RepaintBoundary(key: key, child: w)))),
      Positioned.fill(child: Container(color: C.bg.withAlpha(240), child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(color: C.sky), SizedBox(height: 12), Text('Takvim hazırlanıyor...', style: TextStyle(color: C.txt, fontWeight: FontWeight.bold))])))),
    ]));
    Overlay.of(context).insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      await Future.delayed(const Duration(milliseconds: 50));
      final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await boundary.toImage(pixelRatio: ratio);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      entry.remove();
    }
  }

  Widget _exportMonthCard(int year, int month, {bool compact = false}) {
    final lead = DateTime(year, month, 1).weekday - 1, days = DateTime(year, month + 1, 0).day, wks = ((lead + days) / 7).ceil();
    final now = DateTime.now();
    return Container(
      padding: EdgeInsets.all(compact ? 6 : 12),
      decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(compact ? 12 : 18), border: Border.all(color: C.border)),
      child: Column(children: [
        Row(children: [
          Text('${_mTr[month - 1]} $year', style: TextStyle(fontSize: compact ? 12 : 19, fontWeight: FontWeight.bold, color: C.txt)),
          const Spacer(),
          Text(compact ? 'FLIGHT OPS' : 'FLIGHT OPS • ROSTER', style: TextStyle(fontSize: compact ? 7.5 : 10, letterSpacing: 1.1, fontWeight: FontWeight.w700, color: C.sky)),
        ]),
        SizedBox(height: compact ? 4 : 8),
        Container(
          padding: EdgeInsets.symmetric(vertical: compact ? 3 : 6),
          decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.vertical(top: Radius.circular(compact ? 8 : 14)), border: Border.all(color: C.border, width: 0.7)),
          child: Row(children: _wShort.asMap().entries.map((e) => Expanded(child: Center(child: Text(e.value, style: TextStyle(color: e.key >= 5 ? C.sky : C.muted, fontWeight: FontWeight.w700, fontSize: compact ? 7.5 : 10.5))))).toList()),
        ),
        Expanded(child: Container(
          padding: EdgeInsets.all(compact ? 2 : 4),
          decoration: BoxDecoration(color: C.surface.withAlpha(200), borderRadius: BorderRadius.vertical(bottom: Radius.circular(compact ? 8 : 14)), border: const Border(left: BorderSide(color: C.border, width: 0.7), right: BorderSide(color: C.border, width: 0.7), bottom: BorderSide(color: C.border, width: 0.7))),
          child: Column(children: List.generate(wks, (w) => Expanded(child: Container(
            decoration: BoxDecoration(border: w < wks - 1 ? const Border(bottom: BorderSide(color: C.border, width: 0.5)) : null),
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: List.generate(7, (c) {
              final dn = w * 7 + c - lead + 1;
              if (dn < 1 || dn > days) return const Expanded(child: SizedBox());
              final date = DateTime(year, month, dn), s = _shiftFor(date), note = _notes[_dk(date)], hol = TurkeyHolidays.forDate(date), rel = TurkeyHolidays.religiousForDate(date);
              final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
              BoxDecoration? dec;
              if (s.isSpecialLeave) { dec = BoxDecoration(color: s.cellFill, borderRadius: BorderRadius.circular(compact ? 5 : 8), border: Border.all(color: isToday ? C.sky : s.accent.withAlpha(190), width: 0.9)); }
              else if (hol != null) { dec = BoxDecoration(color: C.holFill, borderRadius: BorderRadius.circular(compact ? 5 : 8), border: Border.all(color: isToday ? C.sky : C.holBorder.withAlpha(190), width: 0.9)); }
              else if (rel != null) { dec = BoxDecoration(color: C.relFill, borderRadius: BorderRadius.circular(compact ? 5 : 8), border: Border.all(color: isToday ? C.sky : C.relBorder.withAlpha(190), width: 0.9)); }
              else if (isToday) { dec = BoxDecoration(color: C.sky.withAlpha(24), borderRadius: BorderRadius.circular(compact ? 5 : 8), border: Border.all(color: C.sky)); }
              final nc = isToday ? C.sky : (s.isSpecialLeave ? s.accent : (hol != null ? C.holTxt : (rel != null ? C.relTxt : C.txt)));
              return Expanded(child: Container(
                margin: EdgeInsets.all(compact ? 0.5 : 1), padding: EdgeInsets.symmetric(horizontal: 1, vertical: compact ? 1 : 2.5), decoration: dec,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('$dn', style: TextStyle(fontSize: compact ? 8 : 11.5, fontWeight: FontWeight.bold, color: nc)),
                  SizedBox(height: compact ? 1 : 2.5),
                  Container(width: double.infinity, padding: EdgeInsets.symmetric(horizontal: 1, vertical: compact ? 1 : 2), decoration: BoxDecoration(color: s.pillBg, borderRadius: BorderRadius.circular(compact ? 3 : 5), border: Border.all(color: s.pillBorder, width: 0.6)), child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(s.shortLabel, maxLines: 1, style: TextStyle(fontSize: compact ? 6.5 : 9.5, fontWeight: FontWeight.w700, color: s.accent))))),
                  if (!compact && hol != null) ...[const SizedBox(height: 1.5), FittedBox(fit: BoxFit.scaleDown, child: Text(hol.$1, maxLines: 1, style: const TextStyle(fontSize: 7.5, fontWeight: FontWeight.w700, color: C.holTxt)))],
                  if (!compact && rel != null) ...[const SizedBox(height: 1.5), FittedBox(fit: BoxFit.scaleDown, child: Text(rel.$1, maxLines: 1, style: const TextStyle(fontSize: 7.5, fontWeight: FontWeight.w700, color: C.relTxt)))],
                  if (!compact && note != null && note.isNotEmpty) ...[const SizedBox(height: 1), Flexible(child: Text('• $note', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8, color: C.txt)))],
                ]),
              ));
            })),
          )))),
        )),
        if (!compact) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, alignment: WrapAlignment.center, children: [
            for (final s in ShiftType.values) Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 8, height: 8, decoration: BoxDecoration(color: s.accent, borderRadius: BorderRadius.circular(2))), const SizedBox(width: 4), Text(s.shortLabel, style: const TextStyle(fontSize: 9, color: C.muted))]),
            Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 8, height: 8, decoration: BoxDecoration(color: C.holBorder, borderRadius: BorderRadius.circular(2))), const SizedBox(width: 4), const Text('Resmî Tatil', style: TextStyle(fontSize: 9, color: C.muted))]),
            Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 8, height: 8, decoration: BoxDecoration(color: C.relBorder, borderRadius: BorderRadius.circular(2))), const SizedBox(width: 4), const Text('Dini Gün', style: TextStyle(fontSize: 9, color: C.muted))]),
          ]),
        ],
      ]),
    );
  }

  Widget _exportYearPoster(int year) => Container(
    color: C.bg, padding: const EdgeInsets.all(18),
    child: Column(children: [
      Row(children: [
        Text('$year YILLIK VARDİYA TAKVİMİ', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: C.txt)),
        const Spacer(),
        const Text('FLIGHT OPS • ROSTER', style: TextStyle(fontSize: 13, letterSpacing: 1.5, fontWeight: FontWeight.bold, color: C.sky)),
      ]),
      const SizedBox(height: 10),
      Expanded(child: Column(children: List.generate(4, (r) => Expanded(child: Padding(
        padding: EdgeInsets.only(bottom: r < 3 ? 10 : 0),
        child: Row(children: List.generate(3, (c) => Expanded(child: Padding(
          padding: EdgeInsets.only(right: c < 2 ? 10 : 0),
          child: _exportMonthCard(year, r * 3 + c + 1, compact: true),
        )))),
      ))))),
      const SizedBox(height: 10),
      Wrap(spacing: 14, runSpacing: 6, alignment: WrapAlignment.center, children: [
        for (final s in ShiftType.values) Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 11, height: 11, decoration: BoxDecoration(color: s.accent, borderRadius: BorderRadius.circular(3))), const SizedBox(width: 5), Text(s.label, style: const TextStyle(fontSize: 12, color: C.txt))]),
        Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 11, height: 11, decoration: BoxDecoration(color: C.holBorder, borderRadius: BorderRadius.circular(3))), const SizedBox(width: 5), const Text('Resmî Tatil', style: TextStyle(fontSize: 12, color: C.txt))]),
        Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 11, height: 11, decoration: BoxDecoration(color: C.relBorder, borderRadius: BorderRadius.circular(3))), const SizedBox(width: 5), const Text('Dini Gün', style: TextStyle(fontSize: 12, color: C.txt))]),
      ]),
    ]),
  );

  Future<void> _runExport({required bool asPdf}) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final dir = await getTemporaryDirectory();
      final name = _expYearly ? 'Vardiya_Takvimi_$_expYear' : 'Vardiya_Takvimi_${_month.year}_${_month.month.toString().padLeft(2, '0')}';
      late File outFile;
      if (!asPdf) {
        final bytes = _expYearly
            ? await _captureWidget(_exportYearPoster(_expYear), const Size(1050, 1485), 2.0)
            : await _captureWidget(_exportMonthCard(_month.year, _month.month), const Size(440, 622), 2.5);
        outFile = File('${dir.path}/$name.png');
        await outFile.writeAsBytes(bytes);
      } else {
        final doc = pw.Document();
        final months = _expYearly ? List.generate(12, (i) => DateTime(_expYear, i + 1, 1)) : [_month];
        for (final m in months) {
          final png = await _captureWidget(_exportMonthCard(m.year, m.month), const Size(440, 622), _expYearly ? 1.8 : 2.5);
          doc.addPage(pw.Page(
            pageFormat: PdfPageFormat.a4, margin: pw.EdgeInsets.zero,
            build: (_) => pw.Container(color: PdfColor.fromInt(0xFF080D16), padding: const pw.EdgeInsets.all(14), child: pw.Center(child: pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.contain))),
          ));
        }
        outFile = File('${dir.path}/$name.pdf');
        await outFile.writeAsBytes(await doc.save());
      }
      await SharePlus.instance.share(ShareParams(files: [XFile(outFile.path)], subject: name));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Aktarım hatası: $e')));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: C.sky)));
    if (_ringing != null) return _AlarmRingingScreen(alarm: _ringing!, onDismissed: _stopRinging, onSnooze: _snoozeRinging);
    return Scaffold(
      body: SafeArea(bottom: false, child: IndexedStack(index: _tab, children: [_buildCal(), _buildAlarms(), _buildNotes(), _buildExport()])),
      bottomNavigationBar: SafeArea(top: false, child: Container(
        margin: const EdgeInsets.fromLTRB(10, 6, 10, 10), padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: C.border), boxShadow: [BoxShadow(color: Colors.black.withAlpha(90), blurRadius: 16, offset: const Offset(0, 6))]),
        child: Row(children: [
          _navBtn(Icons.alarm_rounded, 'Alarm', _tab == 1, () => setState(() => _tab = 1)),
          _navBtn(Icons.sticky_note_2_rounded, 'Notlar', _tab == 2, () => setState(() => _tab = 2)),
          _navBtn(Icons.today_rounded, 'Bugün', _tab == 0, _goToToday),
          _navBtn(Icons.widgets_rounded, 'Widget', false, _openWidgetSheet),
          _navBtn(Icons.ios_share_rounded, 'Dışa Aktar', _tab == 3, () => setState(() { _tab = 3; _expYear = _month.year; })),
        ]),
      )),
    );
  }

  Widget _navBtn(IconData ic, String lbl, bool act, VoidCallback onTap) {
    final c = act ? C.sky : C.muted;
    return Expanded(child: InkWell(borderRadius: BorderRadius.circular(14), onTap: onTap, child: AnimatedContainer(
      duration: const Duration(milliseconds: 180), padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(color: act ? C.sky.withAlpha(28) : Colors.transparent, borderRadius: BorderRadius.circular(14)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(ic, size: 20, color: c), const SizedBox(height: 3), Text(lbl, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, fontWeight: act ? FontWeight.w700 : FontWeight.w500, color: c))]),
    )));
  }

  Widget _buildCal() {
    final y = _month.year, m = _month.month, lead = DateTime(y, m, 1).weekday - 1, days = DateTime(y, m + 1, 0).day, wks = ((lead + days) / 7).ceil();
    final now = DateTime.now(), ts = _shiftFor(now), tms = _shiftFor(now.add(const Duration(days: 1)));
    final th = TurkeyHolidays.forDate(now), tr = TurkeyHolidays.religiousForDate(now), extra = th?.$1 ?? tr?.$1;
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 10, 14, 8), child: Row(children: [
        Expanded(child: InkWell(borderRadius: BorderRadius.circular(12), onTap: _openMonthYearPicker, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [Text('${_mTr[m - 1]} $y', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: -0.3)), const SizedBox(width: 4), const Icon(Icons.keyboard_arrow_down_rounded, color: C.sky, size: 24)]),
          const Row(children: [Icon(Icons.flight_rounded, size: 11, color: C.sky), SizedBox(width: 4), Text('FLIGHT OPS • ROSTER', style: TextStyle(fontSize: 10, letterSpacing: 1.4, fontWeight: FontWeight.w600, color: C.muted))]),
        ])))),
        Container(padding: const EdgeInsets.symmetric(horizontal: 2), decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.border)), child: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(icon: const Icon(Icons.event_available_rounded, size: 20, color: Color(0xFF34D399)), onPressed: _openLeaveSheet, constraints: const BoxConstraints(minWidth: 38, minHeight: 38), padding: EdgeInsets.zero),
          IconButton(icon: const Icon(Icons.tune_rounded, size: 20, color: C.sky), onPressed: _openCycleSettings, constraints: const BoxConstraints(minWidth: 38, minHeight: 38), padding: EdgeInsets.zero),
        ])),
      ])),
      Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 8), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.border)),
        child: Row(children: [
          Icon(ts.icon, size: 15, color: ts.accent), const SizedBox(width: 6),
          Flexible(child: Text(extra != null ? 'Bugün: ${ts.label} ($extra)' : 'Bugün: ${ts.label}', overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: ts.accent))),
          Container(margin: const EdgeInsets.symmetric(horizontal: 10), width: 1, height: 12, color: C.border),
          Text('Yarın: ${tms.shortLabel}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: tms.accent.withAlpha(220))),
          const SizedBox(width: 6), Icon(tms.icon, size: 14, color: tms.accent.withAlpha(220)),
        ]),
      ),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 10), padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: C.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(18)), border: Border.all(color: C.border, width: 0.8)),
        child: Row(children: _wShort.asMap().entries.map((e) => Expanded(child: Center(child: Text(e.value, style: TextStyle(color: e.key >= 5 ? C.sky.withAlpha(190) : C.muted, fontWeight: FontWeight.w600, fontSize: 12))))).toList()),
      ),
      Expanded(child: Listener(
        onPointerDown: (e) => _dragStart = e.position,
        onPointerUp: (e) { if (_dragStart == null) return; final d = e.position - _dragStart!; _dragStart = null; if (d.distance < 36) return; if (d.dy.abs() >= d.dx.abs()) { _changeMonth(d.dy > 0 ? -1 : 1); } else { _changeMonth(d.dx > 0 ? -1 : 1); } },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 10), padding: const EdgeInsets.fromLTRB(4, 2, 4, 4),
          decoration: BoxDecoration(color: C.surface.withAlpha(180), borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)), border: const Border(left: BorderSide(color: C.border, width: 0.8), right: BorderSide(color: C.border, width: 0.8), bottom: BorderSide(color: C.border, width: 0.8))),
          child: Column(children: List.generate(wks, (w) => Expanded(child: Container(
            decoration: BoxDecoration(border: w < wks - 1 ? const Border(bottom: BorderSide(color: C.border, width: 0.6)) : null),
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: List.generate(7, (c) {
              final dn = w * 7 + c - lead + 1;
              if (dn < 1 || dn > days) return const Expanded(child: SizedBox());
              final date = DateTime(y, m, dn), s = _shiftFor(date), note = _notes[_dk(date)], hol = TurkeyHolidays.forDate(date), rel = TurkeyHolidays.religiousForDate(date);
              final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
              BoxDecoration? dec;
              if (s.isSpecialLeave) { dec = BoxDecoration(color: s.cellFill, borderRadius: BorderRadius.circular(10), border: Border.all(color: isToday ? C.sky : s.accent.withAlpha(190), width: isToday ? 1.5 : 1)); }
              else if (hol != null) { dec = BoxDecoration(color: C.holFill, borderRadius: BorderRadius.circular(10), border: Border.all(color: isToday ? C.sky : C.holBorder.withAlpha(190), width: isToday ? 1.5 : 1)); }
              else if (rel != null) { dec = BoxDecoration(color: C.relFill, borderRadius: BorderRadius.circular(10), border: Border.all(color: isToday ? C.sky : C.relBorder.withAlpha(190), width: isToday ? 1.5 : 1)); }
              else if (isToday) { dec = BoxDecoration(color: C.sky.withAlpha(22), borderRadius: BorderRadius.circular(10), border: Border.all(color: C.sky.withAlpha(160))); }
              final nc = isToday ? C.sky : (s.isSpecialLeave ? s.accent : (hol != null ? C.holTxt : (rel != null ? C.relTxt : C.txt)));
              return Expanded(child: InkWell(borderRadius: BorderRadius.circular(10), onTap: () => _onDayTap(date), child: Container(
                margin: const EdgeInsets.all(1), padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 3), decoration: dec,
                child: Column(children: [
                  Text('$dn', style: TextStyle(fontSize: 13, fontWeight: (isToday || hol != null || rel != null || s.isSpecialLeave) ? FontWeight.bold : FontWeight.w500, color: nc)),
                  const SizedBox(height: 3),
                  Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2.5), decoration: BoxDecoration(color: s.pillBg, borderRadius: BorderRadius.circular(6), border: Border.all(color: s.pillBorder, width: 0.8)), child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text(s.shortLabel, maxLines: 1, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: s.accent))))),
                  if (hol != null) ...[const SizedBox(height: 2), FittedBox(fit: BoxFit.scaleDown, child: Text(hol.$1, maxLines: 1, style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: C.holTxt)))],
                  if (rel != null) ...[const SizedBox(height: 2), FittedBox(fit: BoxFit.scaleDown, child: Text(rel.$1, maxLines: 1, style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: C.relTxt)))],
                  if (note != null && note.isNotEmpty) ...[const SizedBox(height: 1.5), Flexible(child: Text('• $note', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w500)))],
                ]),
              )));
            })),
          )))),
        ),
      )),
    ]);
  }

  Widget _buildAlarms() => Column(children: [
    Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 10), child: Row(children: [
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Alarmlar', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)), Text('Vardiya & Günlük Alarmlar', style: TextStyle(fontSize: 11, color: C.muted, fontWeight: FontWeight.w600))])),
      ElevatedButton.icon(onPressed: () => _openAlarmEditor(), icon: const Icon(Icons.add_alarm_rounded, size: 18), label: const Text('Alarm Kur', style: TextStyle(fontWeight: FontWeight.bold)), style: ElevatedButton.styleFrom(backgroundColor: C.sky, foregroundColor: C.bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
    ])),
    if (!_permsOk) Container(margin: const EdgeInsets.fromLTRB(16, 0, 16, 10), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFBBF24).withAlpha(24), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFFBBF24).withAlpha(110))), child: Row(children: [const Icon(Icons.notifications_active_rounded, color: Color(0xFFFBBF24)), const SizedBox(width: 10), const Expanded(child: Text('Alarmların telefon kilitliyken çalması için izinleri onaylayın.', style: TextStyle(fontSize: 12))), TextButton(onPressed: _requestPerms, child: const Text('İzin Ver', style: TextStyle(color: Color(0xFFFBBF24), fontWeight: FontWeight.bold)))])),
    Expanded(child: _alarms.isEmpty
      ? Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.alarm_add_rounded, size: 56, color: C.sky.withAlpha(140)), const SizedBox(height: 12), const Text('Henüz kurulu alarm yok', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)), const SizedBox(height: 6), const Text('Hem normal günler hem vardiya günleri için telefonunuzdaki seslerle alarm kurabilirsiniz.', textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontSize: 13))])))
      : ListView.builder(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), itemCount: _alarms.length, itemBuilder: (_, i) {
          final a = _alarms[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 10), decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: a.enabled ? C.sky.withAlpha(100) : C.border)),
            child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () => _openAlarmEditor(existing: a), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(a.formattedTime, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: a.enabled ? C.txt : C.muted)), Text(a.label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600))])),
                IconButton(icon: const Icon(Icons.play_arrow_rounded, color: Color(0xFFFBBF24)), onPressed: () => _testAlarm(a)),
                IconButton(icon: const Icon(Icons.delete_outline_rounded, color: C.muted), onPressed: () async { setState(() => _alarms.removeWhere((x) => x.id == a.id)); await _saveAlarms(); }),
                Switch(value: a.enabled, activeThumbColor: C.sky, onChanged: (v) async { setState(() => _alarms[i] = a.copyWith(enabled: v)); await _saveAlarms(); }),
              ]),
              const SizedBox(height: 6), Text(_nextAlarmSummary(a), style: TextStyle(fontSize: 11.5, color: a.enabled ? C.sky : C.muted, fontWeight: FontWeight.w600)), const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [_tag(a.repeatLabel, C.sky), _tag(a.challengeLabel, const Color(0xFFFBBF24)), _tag(a.soundTitle, C.muted)]),
            ]))),
          );
        })),
  ]);

  Widget _tag(String t, Color c) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: c.withAlpha(24), borderRadius: BorderRadius.circular(8), border: Border.all(color: c.withAlpha(80))), child: Text(t, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: c, fontWeight: FontWeight.w600)));

  Widget _buildNotes() {
    final entries = _notes.entries.where((e) => e.value.trim().isNotEmpty).toList()..sort((a, b) => b.key.compareTo(a.key));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 10), child: Row(children: [
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Etkinlik Notları', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)), Text('FLIGHT & DUTY NOTES LOG', style: TextStyle(fontSize: 10, letterSpacing: 1.4, color: C.muted, fontWeight: FontWeight.w600))])),
        IconButton(icon: const Icon(Icons.search_rounded, color: C.sky), onPressed: _openSearchDialog, tooltip: 'Notlarda Ara'),
        Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: C.border)), child: Text('${entries.length} not', style: const TextStyle(color: C.sky, fontWeight: FontWeight.bold, fontSize: 12))),
      ])),
      Expanded(child: entries.isEmpty
        ? Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.sticky_note_2_outlined, size: 54, color: C.sky.withAlpha(140)), const SizedBox(height: 12), const Text('Henüz kayıtlı not yok', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)), const SizedBox(height: 6), const Text('Takvimde bir güne dokunarak eklediğiniz tüm notlar burada tarihleriyle listelenir.', textAlign: TextAlign.center, style: TextStyle(color: C.muted, fontSize: 13))])))
        : ListView.builder(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), itemCount: entries.length, itemBuilder: (_, i) {
            final d = DateTime.tryParse(entries[i].key); if (d == null) return const SizedBox.shrink();
            final s = _shiftFor(d);
            return Container(margin: const EdgeInsets.only(bottom: 10), decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.border)), child: InkWell(borderRadius: BorderRadius.circular(16), onTap: () => _onDayTap(d), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text('${d.day} ${_mTr[d.month - 1]} ${d.year} • ${_wFull[d.weekday - 1]}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: C.sky))),
                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: s.pillBg, borderRadius: BorderRadius.circular(8), border: Border.all(color: s.pillBorder)), child: Text(s.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: s.accent))),
              ]),
              const SizedBox(height: 8), Text(entries[i].value, style: const TextStyle(fontSize: 14.5, height: 1.4)), const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                TextButton.icon(onPressed: () => setState(() { _month = DateTime(d.year, d.month, 1); _tab = 0; }), icon: const Icon(Icons.calendar_today_rounded, size: 14), label: const Text('Takvimde Gör', style: TextStyle(fontSize: 12)), style: TextButton.styleFrom(foregroundColor: C.muted, padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap)),
                const SizedBox(width: 8),
                TextButton.icon(onPressed: () => _onDayTap(d), icon: const Icon(Icons.edit_rounded, size: 14), label: const Text('Düzenle', style: TextStyle(fontSize: 12)), style: TextButton.styleFrom(foregroundColor: C.sky, padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap)),
              ]),
            ]))));
          })),
    ]);
  }

  Widget _buildExport() => Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const Text('Dışa Aktar', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
    const Text('PDF & RESİM (AYNI GÖRÜNÜM)', style: TextStyle(fontSize: 10, letterSpacing: 1.4, color: C.muted, fontWeight: FontWeight.w600)),
    const SizedBox(height: 12),
    Row(children: [
      Expanded(child: ChoiceChip(label: const Center(child: Text('Aylık Takvim')), selected: !_expYearly, selectedColor: C.sky.withAlpha(38), backgroundColor: C.surface, side: BorderSide(color: !_expYearly ? C.sky : C.border), labelStyle: TextStyle(color: !_expYearly ? C.sky : C.txt, fontWeight: FontWeight.bold), onSelected: (_) => setState(() => _expYearly = false))),
      const SizedBox(width: 10),
      Expanded(child: ChoiceChip(label: const Center(child: Text('Yıllık Takvim')), selected: _expYearly, selectedColor: C.sky.withAlpha(38), backgroundColor: C.surface, side: BorderSide(color: _expYearly ? C.sky : C.border), labelStyle: TextStyle(color: _expYearly ? C.sky : C.txt, fontWeight: FontWeight.bold), onSelected: (_) => setState(() => _expYearly = true))),
    ]),
    const SizedBox(height: 10),
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        IconButton(icon: const Icon(Icons.chevron_left_rounded), onPressed: () => setState(() { if (_expYearly) _expYear--; else _changeMonth(-1); })),
        Text(_expYearly ? '$_expYear Yılı (12 Ay)' : '${_mTr[_month.month - 1]} ${_month.year}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: C.sky)),
        IconButton(icon: const Icon(Icons.chevron_right_rounded), onPressed: () => setState(() { if (_expYearly) _expYear++; else _changeMonth(1); })),
      ]),
    ),
    const SizedBox(height: 10),
    Expanded(child: FittedBox(fit: BoxFit.contain, child: SizedBox(
      width: _expYearly ? 1050 : 440, height: _expYearly ? 1485 : 622,
      child: _expYearly ? _exportYearPoster(_expYear) : _exportMonthCard(_month.year, _month.month),
    ))),
    const SizedBox(height: 12),
    Row(children: [
      Expanded(child: SizedBox(height: 50, child: ElevatedButton.icon(
        onPressed: _exporting ? null : () => _runExport(asPdf: false),
        icon: const Icon(Icons.image_rounded), label: const Text('Resim (PNG)', style: TextStyle(fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(backgroundColor: C.surface2, foregroundColor: C.sky, side: const BorderSide(color: C.sky), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      ))),
      const SizedBox(width: 10),
      Expanded(child: SizedBox(height: 50, child: ElevatedButton.icon(
        onPressed: _exporting ? null : () => _runExport(asPdf: true),
        icon: const Icon(Icons.picture_as_pdf_rounded), label: const Text('PDF Aktar', style: TextStyle(fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(backgroundColor: C.sky, foregroundColor: C.bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
      ))),
    ]),
  ]));
}

class _AlarmRingingScreen extends StatefulWidget {
  final AlarmItem alarm;
  final Future<void> Function() onDismissed, onSnooze;
  const _AlarmRingingScreen({required this.alarm, required this.onDismissed, required this.onSnooze});
  @override
  State<_AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _CIcon { final String name; final IconData icon; final Color color; const _CIcon(this.name, this.icon, this.color); }

class _AlarmRingingScreenState extends State<_AlarmRingingScreen> {
  static const _icons = [
    _CIcon('Uçak', Icons.flight_rounded, Color(0xFF38BDF8)), _CIcon('Kahve', Icons.coffee_rounded, Color(0xFFFBBF24)),
    _CIcon('Anahtar', Icons.key_rounded, Color(0xFFFB923C)), _CIcon('Saat', Icons.access_time_filled_rounded, Color(0xFF60A5FA)),
    _CIcon('Ay', Icons.nightlight_round, Color(0xFFA78BFA)), _CIcon('Güneş', Icons.wb_sunny_rounded, Color(0xFFFACC15)),
    _CIcon('Araba', Icons.directions_car_rounded, Color(0xFF34D399)), _CIcon('Çapa', Icons.anchor_rounded, Color(0xFF2DD4BF)),
    _CIcon('Kulaklık', Icons.headphones_rounded, Color(0xFFF472B6)), _CIcon('Pusula', Icons.explore_rounded, Color(0xFF38BDF8)),
    _CIcon('Pil', Icons.battery_charging_full_rounded, Color(0xFF4ADE80)), _CIcon('Zil', Icons.notifications_active_rounded, Color(0xFFF87171)),
  ];
  final _rng = Random();
  late int _a, _b, _c, _ans;
  final _mc = TextEditingController();
  String? _err;
  late _CIcon _target;
  late List<_CIcon> _grid;
  int _found = 0;

  @override
  void initState() {
    super.initState();
    _a = 12 + _rng.nextInt(38); _b = 11 + _rng.nextInt(29); _c = 2 + _rng.nextInt(7); _ans = _a + _b + _c;
    _target = _icons[_rng.nextInt(_icons.length)];
    _grid = List<_CIcon>.from(_icons)..shuffle(_rng);
  }
  @override
  void dispose() { _mc.dispose(); super.dispose(); }
  void _checkMath() { if (int.tryParse(_mc.text.trim()) == _ans) { widget.onDismissed(); } else { setState(() { _err = 'Yanlış sonuç! Tekrar deneyin.'; _mc.clear(); }); } }
  void _tapIcon(_CIcon it) {
    if (it.name == _target.name) { if (_found + 1 >= 3) { widget.onDismissed(); } else { setState(() { _found++; _err = null; _grid.shuffle(_rng); }); } }
    else { setState(() { _err = 'Yanlış resim! "${_target.name}" resmine dokunun.'; _grid.shuffle(_rng); }); }
  }

  @override
  Widget build(BuildContext context) {
    final now = TimeOfDay.now();
    return Scaffold(backgroundColor: C.bg, body: SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
      const SizedBox(height: 10),
      Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), decoration: BoxDecoration(color: const Color(0xFFFBBF24).withAlpha(30), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFFBBF24))), child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.alarm_on_rounded, size: 16, color: Color(0xFFFBBF24)), SizedBox(width: 6), Text('ALARM ÇALIYOR', style: TextStyle(color: Color(0xFFFBBF24), fontWeight: FontWeight.bold, letterSpacing: 1.2, fontSize: 12))])),
      const SizedBox(height: 14),
      Text('${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 54, fontWeight: FontWeight.bold)),
      Text(widget.alarm.label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: C.sky)),
      const SizedBox(height: 20),
      Expanded(child: Center(child: SingleChildScrollView(child: _box()))),
      if (_err != null) ...[Text(_err!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFF87171), fontWeight: FontWeight.bold)), const SizedBox(height: 10)],
      TextButton.icon(onPressed: widget.onSnooze, icon: const Icon(Icons.snooze_rounded), label: Text('${widget.alarm.snoozeMinutes} Dakika Ertele'), style: TextButton.styleFrom(foregroundColor: C.muted)),
    ]))));
  }

  Widget _box() {
    if (widget.alarm.challenge == 'math') {
      return Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: C.border)), child: Column(children: [
        const Text('Kapatmak için işlemi çözün', style: TextStyle(color: C.muted, fontSize: 13)), const SizedBox(height: 14),
        Text('$_a + $_b + $_c = ?', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFFFBBF24))), const SizedBox(height: 16),
        TextField(controller: _mc, autofocus: true, keyboardType: TextInputType.number, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold), decoration: InputDecoration(hintText: 'Sonuç', filled: true, fillColor: C.surface2, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.border))), onSubmitted: (_) => _checkMath()),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, height: 52, child: ElevatedButton(onPressed: _checkMath, style: ElevatedButton.styleFrom(backgroundColor: C.sky, foregroundColor: C.bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), child: const Text('Cevapla ve Alarmı Kapat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)))),
      ]));
    }
    if (widget.alarm.challenge == 'image') {
      return Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: C.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: C.border)), child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(_target.icon, color: _target.color, size: 24), const SizedBox(width: 8), Text('"${_target.name}" resmini bul ($_found/3)', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))]),
        const SizedBox(height: 14),
        GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: _grid.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 1), itemBuilder: (_, i) {
          final it = _grid[i];
          return InkWell(borderRadius: BorderRadius.circular(14), onTap: () => _tapIcon(it), child: Container(decoration: BoxDecoration(color: C.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: C.border)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(it.icon, color: it.color, size: 28), const SizedBox(height: 3), Text(it.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9.5, color: C.muted))])));
        }),
      ]));
    }
    return SizedBox(width: double.infinity, height: 60, child: ElevatedButton.icon(onPressed: widget.onDismissed, icon: const Icon(Icons.alarm_off_rounded, size: 26), label: const Text('Alarmı Kapat', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), style: ElevatedButton.styleFrom(backgroundColor: C.sky, foregroundColor: C.bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)))));
  }
}
