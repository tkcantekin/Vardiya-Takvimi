import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF080D16),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const VardiyaApp());
}

class CockpitColors {
  static const Color bg = Color(0xFF080D16);
  static const Color surface = Color(0xFF101826);
  static const Color surfaceLight = Color(0xFF172236);
  static const Color border = Color(0xFF1E2D45);
  static const Color skyAccent = Color(0xFF38BDF8);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color holidayFill = Color(0x55E11D48);
  static const Color holidayBorder = Color(0xFFFB7185);
  static const Color holidayText = Color(0xFFFFCDD5);
}

enum ShiftType { sabah, aksam, gece, izin }

extension ShiftTypeExt on ShiftType {
  String get label => switch (this) {
        ShiftType.sabah => 'Sabah',
        ShiftType.aksam => 'Akşam',
        ShiftType.gece => 'Gece',
        ShiftType.izin => 'İzin',
      };

  String get aviationCode => switch (this) {
        ShiftType.sabah => 'AM OPS',
        ShiftType.aksam => 'PM OPS',
        ShiftType.gece => 'NIGHT OPS',
        ShiftType.izin => 'OFF DUTY',
      };

  String get defaultTimeRange => switch (this) {
        ShiftType.sabah => '08:00 - 16:00',
        ShiftType.aksam => '16:00 - 00:00',
        ShiftType.gece => '00:00 - 08:00',
        ShiftType.izin => 'Dinlenme / İstirahat',
      };

  IconData get icon => switch (this) {
        ShiftType.sabah => Icons.wb_twilight_rounded,
        ShiftType.aksam => Icons.flight_takeoff_rounded,
        ShiftType.gece => Icons.nights_stay_rounded,
        ShiftType.izin => Icons.airplanemode_inactive_rounded,
      };

  Color get accentColor => switch (this) {
        ShiftType.sabah => const Color(0xFFFBBF24),
        ShiftType.aksam => const Color(0xFFFB923C),
        ShiftType.gece => const Color(0xFF60A5FA),
        ShiftType.izin => const Color(0xFF2DD4BF),
      };

  Color get pillBg => accentColor.withAlpha(36);
  Color get pillBorder => accentColor.withAlpha(115);
  String get keyName => name;

  static ShiftType? fromKey(String? key) {
    for (final v in ShiftType.values) {
      if (v.name == key) return v;
    }
    return null;
  }
}

class HolidayInfo {
  final String shortName, fullName;
  const HolidayInfo(this.shortName, this.fullName);
}

class TurkeyHolidays {
  static const Map<String, HolidayInfo> _dated = {
    '2026-03-19': HolidayInfo('Arife', 'Ramazan Bayramı Arifesi (Yarım Gün)'),
    '2026-03-20': HolidayInfo('Ramazan 1', 'Ramazan Bayramı 1. Gün'),
    '2026-03-21': HolidayInfo('Ramazan 2', 'Ramazan Bayramı 2. Gün'),
    '2026-03-22': HolidayInfo('Ramazan 3', 'Ramazan Bayramı 3. Gün'),
    '2026-05-26': HolidayInfo('Arife', 'Kurban Bayramı Arifesi (Yarım Gün)'),
    '2026-05-27': HolidayInfo('Kurban 1', 'Kurban Bayramı 1. Gün'),
    '2026-05-28': HolidayInfo('Kurban 2', 'Kurban Bayramı 2. Gün'),
    '2026-05-29': HolidayInfo('Kurban 3', 'Kurban Bayramı 3. Gün'),
    '2026-05-30': HolidayInfo('Kurban 4', 'Kurban Bayramı 4. Gün'),
    '2027-03-08': HolidayInfo('Arife', 'Ramazan Bayramı Arifesi (Yarım Gün)'),
    '2027-03-09': HolidayInfo('Ramazan 1', 'Ramazan Bayramı 1. Gün'),
    '2027-03-10': HolidayInfo('Ramazan 2', 'Ramazan Bayramı 2. Gün'),
    '2027-03-11': HolidayInfo('Ramazan 3', 'Ramazan Bayramı 3. Gün'),
    '2027-05-15': HolidayInfo('Arife', 'Kurban Bayramı Arifesi (Yarım Gün)'),
    '2027-05-16': HolidayInfo('Kurban 1', 'Kurban Bayramı 1. Gün'),
    '2027-05-17': HolidayInfo('Kurban 2', 'Kurban Bayramı 2. Gün'),
    '2027-05-18': HolidayInfo('Kurban 3', 'Kurban Bayramı 3. Gün'),
    '2027-05-19': HolidayInfo('19 May/K4', '19 Mayıs & Kurban Bayramı 4. Gün'),
    '2028-02-25': HolidayInfo('Arife', 'Ramazan Bayramı Arifesi (Yarım Gün)'),
    '2028-02-26': HolidayInfo('Ramazan 1', 'Ramazan Bayramı 1. Gün'),
    '2028-02-27': HolidayInfo('Ramazan 2', 'Ramazan Bayramı 2. Gün'),
    '2028-02-28': HolidayInfo('Ramazan 3', 'Ramazan Bayramı 3. Gün'),
    '2028-05-04': HolidayInfo('Arife', 'Kurban Bayramı Arifesi (Yarım Gün)'),
    '2028-05-05': HolidayInfo('Kurban 1', 'Kurban Bayramı 1. Gün'),
    '2028-05-06': HolidayInfo('Kurban 2', 'Kurban Bayramı 2. Gün'),
    '2028-05-07': HolidayInfo('Kurban 3', 'Kurban Bayramı 3. Gün'),
    '2028-05-08': HolidayInfo('Kurban 4', 'Kurban Bayramı 4. Gün'),
    '2029-02-13': HolidayInfo('Arife', 'Ramazan Bayramı Arifesi (Yarım Gün)'),
    '2029-02-14': HolidayInfo('Ramazan 1', 'Ramazan Bayramı 1. Gün'),
    '2029-02-15': HolidayInfo('Ramazan 2', 'Ramazan Bayramı 2. Gün'),
    '2029-02-16': HolidayInfo('Ramazan 3', 'Ramazan Bayramı 3. Gün'),
    '2029-04-23': HolidayInfo('23 Nisan', '23 Nisan & Kurban Bayramı Arifesi'),
    '2029-04-24': HolidayInfo('Kurban 1', 'Kurban Bayramı 1. Gün'),
    '2029-04-25': HolidayInfo('Kurban 2', 'Kurban Bayramı 2. Gün'),
    '2029-04-26': HolidayInfo('Kurban 3', 'Kurban Bayramı 3. Gün'),
    '2029-04-27': HolidayInfo('Kurban 4', 'Kurban Bayramı 4. Gün'),
    '2030-02-03': HolidayInfo('Arife', 'Ramazan Bayramı Arifesi (Yarım Gün)'),
    '2030-02-04': HolidayInfo('Ramazan 1', 'Ramazan Bayramı 1. Gün'),
    '2030-02-05': HolidayInfo('Ramazan 2', 'Ramazan Bayramı 2. Gün'),
    '2030-02-06': HolidayInfo('Ramazan 3', 'Ramazan Bayramı 3. Gün'),
    '2030-04-12': HolidayInfo('Arife', 'Kurban Bayramı Arifesi (Yarım Gün)'),
    '2030-04-13': HolidayInfo('Kurban 1', 'Kurban Bayramı 1. Gün'),
    '2030-04-14': HolidayInfo('Kurban 2', 'Kurban Bayramı 2. Gün'),
    '2030-04-15': HolidayInfo('Kurban 3', 'Kurban Bayramı 3. Gün'),
    '2030-04-16': HolidayInfo('Kurban 4', 'Kurban Bayramı 4. Gün'),
  };

  static const Map<String, HolidayInfo> _fixed = {
    '01-01': HolidayInfo('Yılbaşı', 'Yılbaşı Tatili'),
    '04-23': HolidayInfo('23 Nisan', 'Ulusal Egemenlik ve Çocuk Bayramı'),
    '05-01': HolidayInfo('1 Mayıs', 'Emek ve Dayanışma Günü'),
    '05-19': HolidayInfo('19 Mayıs', 'Atatürk\'ü Anma, Gençlik ve Spor Bayramı'),
    '07-15': HolidayInfo('15 Tem', 'Demokrasi ve Millî Birlik Günü'),
    '08-30': HolidayInfo('30 Ağu', 'Zafer Bayramı'),
    '10-28': HolidayInfo('Arife', 'Cumhuriyet Bayramı Arifesi (Yarım Gün)'),
    '10-29': HolidayInfo('29 Ekim', 'Cumhuriyet Bayramı'),
  };

  static HolidayInfo? forDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return _dated['${d.year}-$m-$day'] ?? _fixed['$m-$day'];
  }
}

class AlarmItem {
  final int id, hour, minute, snoozeMinutes;
  final String label, repeatMode, challenge, soundUri, soundTitle;
  final bool enabled, vibrate;
  final List<int> days; // 1=Pzt..7=Paz

  const AlarmItem({
    required this.id,
    required this.hour,
    required this.minute,
    required this.label,
    required this.enabled,
    required this.repeatMode,
    required this.challenge,
    this.days = const [1, 2, 3, 4, 5],
    this.soundUri = '',
    this.soundTitle = 'Varsayılan Alarm Sesi',
    this.vibrate = true,
    this.snoozeMinutes = 5,
  });

  AlarmItem copyWith({bool? enabled}) => AlarmItem(
        id: id,
        hour: hour,
        minute: minute,
        label: label,
        enabled: enabled ?? this.enabled,
        repeatMode: repeatMode,
        challenge: challenge,
        days: days,
        soundUri: soundUri,
        soundTitle: soundTitle,
        vibrate: vibrate,
        snoozeMinutes: snoozeMinutes,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'hour': hour,
        'minute': minute,
        'label': label,
        'enabled': enabled,
        'repeatMode': repeatMode,
        'challenge': challenge,
        'days': days,
        'soundUri': soundUri,
        'soundTitle': soundTitle,
        'vibrate': vibrate,
        'snoozeMinutes': snoozeMinutes,
      };

  factory AlarmItem.fromJson(Map<String, dynamic> j) => AlarmItem(
        id: (j['id'] as num).toInt(),
        hour: (j['hour'] as num).toInt(),
        minute: (j['minute'] as num).toInt(),
        label: (j['label'] as String?) ?? 'Alarm',
        enabled: (j['enabled'] as bool?) ?? true,
        repeatMode: (j['repeatMode'] as String?) ?? 'daily',
        challenge: (j['challenge'] as String?) ?? 'math',
        days: (j['days'] as List?)?.map((e) => (e as num).toInt()).toList() ?? const [1, 2, 3, 4, 5],
        soundUri: (j['soundUri'] as String?) ?? '',
        soundTitle: (j['soundTitle'] as String?) ?? 'Varsayılan Alarm Sesi',
        vibrate: (j['vibrate'] as bool?) ?? true,
        snoozeMinutes: (j['snoozeMinutes'] as num?)?.toInt() ?? 5,
      );

  String get formattedTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  static const _dn = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

  String get repeatLabel {
    if (repeatMode == 'weekdays') {
      if (days.length == 7) return 'Her Gün';
      if (days.length == 5 && !days.contains(6) && !days.contains(7)) return 'Hafta İçi';
      if (days.length == 2 && days.contains(6) && days.contains(7)) return 'Hafta Sonu';
      if (days.isEmpty) return 'Gün Seçilmedi';
      final s = List<int>.from(days)..sort();
      return s.map((d) => _dn[d - 1]).join(', ');
    }
    return switch (repeatMode) {
      'once' => 'Tek Sefer',
      'workdays' => 'İş Günleri',
      'sabah' => 'Sadece Sabah',
      'aksam' => 'Sadece Akşam',
      'gece' => 'Sadece Gece',
      _ => 'Her Gün',
    };
  }

  String get challengeLabel => switch (challenge) {
        'math' => 'Matematik Çöz',
        'image' => 'Resim Bul (3x)',
        _ => 'Normal Kapat',
      };
}

class VardiyaApp extends StatelessWidget {
  const VardiyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vardiya Takvimi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: CockpitColors.bg,
        colorScheme: const ColorScheme.dark(
          primary: CockpitColors.skyAccent,
          secondary: Color(0xFFFBBF24),
          surface: CockpitColors.surface,
        ),
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  static const String _androidPkg = 'com.vardiya.takvim.vardiya_takvimi';
  static const MethodChannel _alarmCh = MethodChannel('$_androidPkg/alarm');

  static const _monthsTr = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];
  static const _monthsShort = [
    'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
    'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
  ];
  static const _weekDaysShort = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];
  static const _weekDaysFull = [
    'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar',
  ];
  static const _cycle = [
    ShiftType.sabah, ShiftType.sabah, ShiftType.aksam, ShiftType.aksam,
    ShiftType.gece, ShiftType.gece, ShiftType.izin, ShiftType.izin,
  ];

  int _selectedTab = 0;
  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _anchorDate = DateTime(2026, 12, 4);
  Map<String, String> _overrides = {};
  Map<String, String> _notes = {};
  List<AlarmItem> _alarms = [];
  bool _isLoading = true;
  Offset? _dragStart;
  AlarmItem? _ringingAlarm;
  bool _hasAlarmPerms = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (Platform.isAndroid) {
      _alarmCh.setMethodCallHandler((call) async {
        if (call.method == 'onAlarmRinging' && call.arguments is String) {
          _openRingingJson(call.arguments as String);
        }
      });
    }
    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_isLoading) {
      _syncHomeWidgets();
      _checkRinging();
      _checkAlarmPerms();
      _reloadAlarmsFromNative();
    }
  }

  void _openRingingJson(String s) {
    try {
      setState(() => _ringingAlarm = AlarmItem.fromJson(Map<String, dynamic>.from(jsonDecode(s))));
    } catch (_) {}
  }

  Future<void> _checkRinging() async {
    if (!Platform.isAndroid) return;
    try {
      final res = await _alarmCh.invokeMethod<String>('getRingingAlarm');
      if (res != null && res.isNotEmpty) _openRingingJson(res);
    } catch (_) {}
  }

  Future<void> _checkAlarmPerms() async {
    if (!Platform.isAndroid) return;
    try {
      final r = await _alarmCh.invokeMethod<Map>('checkPermissions');
      if (r != null && mounted) {
        setState(() => _hasAlarmPerms =
            r['notifications'] == true && r['exactAlarm'] == true && r['fullScreenIntent'] == true);
      }
    } catch (_) {}
  }

  Future<void> _requestAlarmPerms() async {
    if (!Platform.isAndroid) return;
    try {
      await _alarmCh.invokeMethod('requestPermissions');
      await Future.delayed(const Duration(milliseconds: 500));
      await _checkAlarmPerms();
    } catch (_) {}
  }

  Future<void> _reloadAlarmsFromNative() async {
    if (!Platform.isAndroid) return;
    try {
      final raw = await _alarmCh.invokeMethod<String>('getAlarmsJson');
      if (raw != null && raw.isNotEmpty) {
        final list = (jsonDecode(raw) as List)
            .map((e) => AlarmItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        if (mounted) setState(() => _alarms = list);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('alarms', raw);
      }
    } catch (_) {}
  }

  String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final o = prefs.getString('overrides');
    final n = prefs.getString('notes');
    final a = prefs.getString('anchorDate');
    final al = prefs.getString('alarms');
    setState(() {
      if (o != null) _overrides = Map<String, String>.from(jsonDecode(o));
      if (n != null) _notes = Map<String, String>.from(jsonDecode(n));
      if (a != null) _anchorDate = DateTime.tryParse(a) ?? _anchorDate;
      if (al != null) {
        _alarms = (jsonDecode(al) as List)
            .map((e) => AlarmItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      _isLoading = false;
    });
    await _syncHomeWidgets();
    await _syncAlarms();
    await _checkRinging();
    await _checkAlarmPerms();
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('overrides', jsonEncode(_overrides));
    await prefs.setString('notes', jsonEncode(_notes));
    await prefs.setString('anchorDate', _anchorDate.toIso8601String());
    await _syncHomeWidgets();
    await _syncAlarms();
  }

  Future<void> _saveAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('alarms', jsonEncode(_alarms.map((a) => a.toJson()).toList()));
    await _syncAlarms();
  }

  Future<void> _syncAlarms() async {
    if (!Platform.isAndroid) return;
    try {
      await _alarmCh.invokeMethod(
          'syncAlarms', {'alarmsJson': jsonEncode(_alarms.map((a) => a.toJson()).toList())});
    } catch (_) {}
  }

  Future<void> _syncHomeWidgets() async {
    if (!Platform.isAndroid) return;
    try {
      await HomeWidget.saveWidgetData<String>('anchorDate', _anchorDate.toIso8601String());
      await HomeWidget.saveWidgetData<String>('overrides', jsonEncode(_overrides));
      await HomeWidget.saveWidgetData<String>('notes', jsonEncode(_notes));
      await HomeWidget.saveWidgetData<String>('overtime', '{}');
      for (final p in ['AyWidgetProvider', 'HaftaWidgetProvider', 'BugunWidgetProvider']) {
        await HomeWidget.updateWidget(androidName: p, qualifiedAndroidName: '$_androidPkg.$p');
      }
    } catch (_) {}
  }

  Future<void> _pinWidget(String provider, String title) async {
    if (!Platform.isAndroid) return;
    try {
      await _syncHomeWidgets();
      if (await HomeWidget.isRequestPinWidgetSupported() == true) {
        await HomeWidget.requestPinWidget(
            name: provider, androidName: provider, qualifiedAndroidName: '$_androidPkg.$provider');
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('$title için ana ekrana ekleme açıldı.')));
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Ana ekrana basılı tutup Widgetlar menüsünden ekleyebilirsiniz.')));
      }
    } catch (_) {}
  }

  ShiftType _autoShift(DateTime d) {
    final diff = DateTime.utc(d.year, d.month, d.day)
        .difference(DateTime.utc(_anchorDate.year, _anchorDate.month, _anchorDate.day))
        .inDays;
    return _cycle[((diff % 8) + 8) % 8];
  }

  ShiftType _shiftFor(DateTime d) =>
      ShiftTypeExt.fromKey(_overrides[_dateKey(d)]) ?? _autoShift(d);

  String _nextAlarmSummary(AlarmItem a) {
    if (!a.enabled) return 'Kapalı';
    final now = DateTime.now();
    for (int off = 0; off <= 30; off++) {
      final d = DateTime(now.year, now.month, now.day + off, a.hour, a.minute);
      if (!d.isAfter(now)) continue;
      final sk = _shiftFor(d).keyName;
      final ok = switch (a.repeatMode) {
        'once' || 'daily' => true,
        'weekdays' => a.days.contains(d.weekday),
        'workdays' => sk != 'izin',
        'sabah' || 'aksam' || 'gece' => sk == a.repeatMode,
        _ => true,
      };
      if (!ok) continue;
      final diff = d.difference(now);
      final hrs = diff.inHours;
      final mins = diff.inMinutes % 60;
      if (off == 0) return 'Bugün • $hrs sa $mins dk sonra';
      if (off == 1) return 'Yarın ${a.formattedTime} • $hrs sa $mins dk sonra';
      return '${d.day} ${_monthsShort[d.month - 1]} (${_weekDaysShort[d.weekday - 1]}) • ${a.formattedTime}';
    }
    return '30 günde eşleşme yok';
  }

  void _changeMonth(int delta) => setState(
      () => _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + delta, 1));

  void _goToToday() {
    final now = DateTime.now();
    setState(() {
      _currentMonth = DateTime(now.year, now.month, 1);
      _selectedTab = 0;
    });
  }

  void _openWidgetSheet() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: CockpitColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        final bp = MediaQuery.of(ctx).viewPadding.bottom + 24;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, bp),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              const Text('Ana Ekran Widget\'ları', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              _widgetCard('4x6', 'Aylık Vardiya Takvimi', 'Tüm ayı ve notları görün.', Icons.calendar_view_month_rounded, () {
                Navigator.pop(ctx);
                _pinWidget('AyWidgetProvider', '4x6 Ay Widget');
              }),
              const SizedBox(height: 10),
              _widgetCard('4x2', 'Haftalık Vardiya Şeridi', '7 günlük vardiya planı.', Icons.view_week_rounded, () {
                Navigator.pop(ctx);
                _pinWidget('HaftaWidgetProvider', '4x2 Hafta Widget');
              }),
              const SizedBox(height: 10),
              _widgetCard('2x2', 'Bugün Vardiya Özeti', 'Bugünün vardiyası ve yarın.', Icons.today_rounded, () {
                Navigator.pop(ctx);
                _pinWidget('BugunWidgetProvider', '2x2 Bugün Widget');
              }),
            ]),
          ),
        );
      },
    );
  }

  Widget _widgetCard(String badge, String title, String sub, IconData icon, VoidCallback onTap) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: CockpitColors.surfaceLight, borderRadius: BorderRadius.circular(16), border: Border.all(color: CockpitColors.border)),
      child: Row(children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: CockpitColors.skyAccent.withAlpha(28), borderRadius: BorderRadius.circular(12), border: Border.all(color: CockpitColors.skyAccent.withAlpha(110))),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: CockpitColors.skyAccent),
            Text(badge, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: CockpitColors.skyAccent)),
          ]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
            Text(sub, style: const TextStyle(fontSize: 11.5, color: CockpitColors.textMuted)),
          ]),
        ),
        ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: CockpitColors.skyAccent,
            foregroundColor: CockpitColors.bg,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Ekle', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ),
      ]),
    );
  }

  void _openCycleSettings() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: CockpitColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        final bp = MediaQuery.of(ctx).viewPadding.bottom + 24;
        return StatefulBuilder(builder: (ctx, setS) {
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, bp),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              const Text('Vardiya Döngü Ayarı', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('2 Sabah → 2 Akşam → 2 Gece → 2 İzin', style: TextStyle(color: CockpitColors.skyAccent, fontSize: 13)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: CockpitColors.surfaceLight, borderRadius: BorderRadius.circular(14), border: Border.all(color: CockpitColors.border)),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Sabah 1. Gün Referansı', style: TextStyle(fontSize: 12, color: CockpitColors.textMuted)),
                      const SizedBox(height: 4),
                      Text('${_anchorDate.day} ${_monthsTr[_anchorDate.month - 1]} ${_anchorDate.year}',
                          style: const TextStyle(color: Color(0xFFFBBF24), fontSize: 15, fontWeight: FontWeight.bold)),
                    ]),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      final p = await showDatePicker(
                          context: context, initialDate: _anchorDate, firstDate: DateTime(2020), lastDate: DateTime(2035));
                      if (p != null) {
                        setState(() => _anchorDate = p);
                        setS(() {});
                        await _saveData();
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: CockpitColors.skyAccent, foregroundColor: CockpitColors.bg),
                    child: const Text('Değiştir', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ]),
              ),
            ]),
          );
        });
      },
    );
  }

  Future<void> _openMonthYearPicker() async {
    int yr = _currentMonth.year;
    final now = DateTime.now();
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: CockpitColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: CockpitColors.border)),
          title: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            IconButton(icon: const Icon(Icons.chevron_left_rounded), onPressed: () => setD(() => yr--)),
            Text('$yr', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            IconButton(icon: const Icon(Icons.chevron_right_rounded), onPressed: () => setD(() => yr++)),
          ]),
          content: SizedBox(
            width: 300,
            child: GridView.builder(
              shrinkWrap: true,
              itemCount: 12,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 2.1),
              itemBuilder: (_, i) {
                final m = i + 1;
                final sel = yr == _currentMonth.year && m == _currentMonth.month;
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    setState(() => _currentMonth = DateTime(yr, m, 1));
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel ? CockpitColors.skyAccent.withAlpha(45) : CockpitColors.surfaceLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: sel ? CockpitColors.skyAccent : CockpitColors.border),
                    ),
                    child: Text(_monthsShort[i],
                        style: TextStyle(fontWeight: sel ? FontWeight.bold : FontWeight.w500, color: sel ? CockpitColors.skyAccent : CockpitColors.textPrimary)),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(onPressed: () { setState(() => _currentMonth = DateTime(now.year, now.month, 1)); Navigator.pop(ctx); }, child: const Text('Bugüne Git', style: TextStyle(color: CockpitColors.skyAccent))),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat', style: TextStyle(color: CockpitColors.textMuted))),
          ],
        ),
      ),
    );
  }

  Future<void> _onDayTap(DateTime date) async {
    final key = _dateKey(date);
    final noteCtrl = TextEditingController(text: _notes[key] ?? '');
    ShiftType selectedShift = _shiftFor(date);
    bool useAuto = !_overrides.containsKey(key);
    final holiday = TurkeyHolidays.forDate(date);

    await showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: CockpitColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final kb = MediaQuery.of(ctx).viewInsets.bottom;
        final sysBar = MediaQuery.of(ctx).viewPadding.bottom;
        final bottomPad = (kb > sysBar ? kb : sysBar) + 22;

        return Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, bottomPad),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${date.day} ${_monthsTr[date.month - 1]} ${date.year}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    Text('${selectedShift.aviationCode} • ${selectedShift.defaultTimeRange}', style: const TextStyle(color: CockpitColors.textMuted, fontSize: 12)),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: selectedShift.pillBg, borderRadius: BorderRadius.circular(10), border: Border.all(color: selectedShift.pillBorder)),
                  child: Row(children: [
                    Icon(selectedShift.icon, size: 16, color: selectedShift.accentColor),
                    const SizedBox(width: 6),
                    Text(selectedShift.label, style: TextStyle(color: selectedShift.accentColor, fontWeight: FontWeight.bold)),
                  ]),
                ),
              ]),
              if (holiday != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: CockpitColors.holidayFill, borderRadius: BorderRadius.circular(12), border: Border.all(color: CockpitColors.holidayBorder)),
                  child: Row(children: [
                    const Icon(Icons.flag_rounded, size: 16, color: CockpitColors.holidayBorder),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Resmî Tatil: ${holiday.fullName}', style: const TextStyle(color: CockpitColors.holidayText, fontWeight: FontWeight.bold, fontSize: 12.5))),
                  ]),
                ),
              ],
              const SizedBox(height: 16),
              const Text('Vardiyayı Değiştir', style: TextStyle(color: CockpitColors.textMuted, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                ...ShiftType.values.map((s) {
                  final active = !useAuto && selectedShift == s;
                  return ChoiceChip(
                    label: Text(s.label),
                    selected: active,
                    selectedColor: s.pillBg,
                    backgroundColor: CockpitColors.surfaceLight,
                    side: BorderSide(color: active ? s.accentColor : CockpitColors.border),
                    labelStyle: TextStyle(color: active ? s.accentColor : CockpitColors.textPrimary, fontWeight: FontWeight.w600),
                    onSelected: (_) => setS(() { useAuto = false; selectedShift = s; }),
                  );
                }),
                ChoiceChip(
                  label: Text('Otomatik (${_autoShift(date).label})'),
                  selected: useAuto,
                  selectedColor: CockpitColors.skyAccent.withAlpha(35),
                  backgroundColor: CockpitColors.surfaceLight,
                  side: BorderSide(color: useAuto ? CockpitColors.skyAccent : CockpitColors.border),
                  labelStyle: TextStyle(color: useAuto ? CockpitColors.skyAccent : CockpitColors.textPrimary),
                  onSelected: (_) => setS(() { useAuto = true; selectedShift = _autoShift(date); }),
                ),
              ]),
              const SizedBox(height: 16),
              TextField(
                controller: noteCtrl,
                minLines: 3,
                maxLines: 5,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  labelText: 'Uçuş / Gün Notu',
                  alignLabelWithHint: true,
                  hintText: 'Örn: geylan, T/O, sağlık kontrolü...',
                  hintStyle: const TextStyle(color: Colors.white24),
                  labelStyle: const TextStyle(color: CockpitColors.textMuted),
                  filled: true,
                  fillColor: CockpitColors.surfaceLight,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: CockpitColors.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: CockpitColors.border)),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: CockpitColors.skyAccent, foregroundColor: CockpitColors.bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: () async {
                    setState(() {
                      if (useAuto) {
                        _overrides.remove(key);
                      } else {
                        _overrides[key] = selectedShift.keyName;
                      }
                      final txt = noteCtrl.text.trim();
                      if (txt.isEmpty) {
                        _notes.remove(key);
                      } else {
                        _notes[key] = txt;
                      }
                    });
                    await _saveData();
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Kaydet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ]),
          ),
        );
      }),
    );
  }

  void _openSearchDialog() {
    String query = '';
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        final results = _notes.entries.where((e) => e.value.toLowerCase().contains(query.toLowerCase())).toList()
          ..sort((a, b) => a.key.compareTo(b.key));
        return AlertDialog(
          backgroundColor: CockpitColors.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: CockpitColors.border)),
          title: const Text('Notlarda Ara'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Not kelimesi yazın...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: CockpitColors.surfaceLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                onChanged: (v) => setD(() => query = v),
              ),
              const SizedBox(height: 12),
              if (results.isEmpty)
                const Padding(padding: EdgeInsets.all(12), child: Text('Kayıtlı not bulunamadı.', style: TextStyle(color: CockpitColors.textMuted)))
              else
                SizedBox(
                  height: 200,
                  child: ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (_, i) {
                      final d = DateTime.parse(results[i].key);
                      return ListTile(
                        dense: true,
                        title: Text(results[i].value),
                        subtitle: Text('${d.day} ${_monthsTr[d.month - 1]} ${d.year} • ${_shiftFor(d).label}', style: const TextStyle(color: CockpitColors.textMuted)),
                        onTap: () {
                          setState(() {
                            _currentMonth = DateTime(d.year, d.month, 1);
                            _selectedTab = 0;
                          });
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat', style: TextStyle(color: CockpitColors.skyAccent)))],
        );
      }),
    );
  }

  Future<Map<String, String>?> _pickPhoneSound(String currentUri, String currentTitle) async {
    List<Map<String, String>> sounds = [
      {'title': 'Varsayılan Alarm Sesi', 'uri': '', 'type': 'Sistem'}
    ];
    if (Platform.isAndroid) {
      try {
        final raw = await _alarmCh.invokeMethod<List>('getSystemSounds');
        if (raw != null) {
          for (final item in raw) {
            final m = Map<String, dynamic>.from(item as Map);
            sounds.add({
              'title': (m['title'] ?? 'Ses').toString(),
              'uri': (m['uri'] ?? '').toString(),
              'type': (m['type'] ?? '').toString(),
            });
          }
        }
      } catch (_) {}
    }

    if (!mounted) return null;
    String selUri = currentUri;
    String selTitle = currentTitle;

    final picked = await showModalBottomSheet<Map<String, String>>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: CockpitColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final bp = MediaQuery.of(ctx).viewPadding.bottom + 16;
        return SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.68,
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, 14, 18, bp),
            child: Column(children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 12),
              Row(children: [
                const Expanded(child: Text('Telefon Alarm / Zil Sesleri', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                ElevatedButton(
                  onPressed: () {
                    if (Platform.isAndroid) _alarmCh.invokeMethod('stopPreview');
                    Navigator.pop(ctx, {'uri': selUri, 'title': selTitle});
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: CockpitColors.skyAccent, foregroundColor: CockpitColors.bg),
                  child: const Text('Seç', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ]),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: sounds.length,
                  itemBuilder: (_, i) {
                    final s = sounds[i];
                    final active = s['uri'] == selUri;
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        active ? Icons.radio_button_checked : Icons.music_note_rounded,
                        color: active ? CockpitColors.skyAccent : CockpitColors.textMuted,
                      ),
                      title: Text(s['title']!, style: TextStyle(fontWeight: active ? FontWeight.bold : FontWeight.normal, color: active ? CockpitColors.skyAccent : CockpitColors.textPrimary)),
                      subtitle: Text(s['type']!, style: const TextStyle(fontSize: 11, color: CockpitColors.textMuted)),
                      onTap: () {
                        setS(() {
                          selUri = s['uri']!;
                          selTitle = s['title']!;
                        });
                        if (Platform.isAndroid) {
                          _alarmCh.invokeMethod('previewSound', {'uri': selUri});
                        }
                      },
                    );
                  },
                ),
              ),
            ]),
          ),
        );
      }),
    );

    if (Platform.isAndroid) {
      try { await _alarmCh.invokeMethod('stopPreview'); } catch (_) {}
    }
    return picked;
  }

  Future<void> _openAlarmEditor({AlarmItem? existing}) async {
    TimeOfDay picked = existing != null ? TimeOfDay(hour: existing.hour, minute: existing.minute) : const TimeOfDay(hour: 7, minute: 0);
    final labelCtrl = TextEditingController(text: existing?.label ?? 'Alarm');
    String repeatMode = existing?.repeatMode ?? 'weekdays';
    String challenge = existing?.challenge ?? 'math';
    List<int> days = List<int>.from(existing?.days ?? [1, 2, 3, 4, 5]);
    String soundUri = existing?.soundUri ?? '';
    String soundTitle = existing?.soundTitle ?? 'Varsayılan Alarm Sesi';
    bool vibrate = existing?.vibrate ?? true;
    int snoozeMin = existing?.snoozeMinutes ?? 5;

    await showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: CockpitColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        final kb = MediaQuery.of(ctx).viewInsets.bottom;
        final sysBar = MediaQuery.of(ctx).viewPadding.bottom;
        final bottomPad = (kb > sysBar ? kb : sysBar) + 22;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, bottomPad),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 14),
              Text(existing == null ? 'Yeni Alarm Kur' : 'Alarmı Düzenle', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () async {
                  final t = await showTimePicker(context: ctx, initialTime: picked);
                  if (t != null) setS(() => picked = t);
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(color: CockpitColors.surfaceLight, borderRadius: BorderRadius.circular(16), border: Border.all(color: CockpitColors.skyAccent.withAlpha(110))),
                  child: Column(children: [
                    Text('${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}',
                        style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: CockpitColors.skyAccent)),
                    const Text('Saati değiştirmek için dokunun', style: TextStyle(fontSize: 12, color: CockpitColors.textMuted)),
                  ]),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: labelCtrl,
                decoration: InputDecoration(
                  labelText: 'Alarm Adı',
                  labelStyle: const TextStyle(color: CockpitColors.textMuted),
                  filled: true,
                  fillColor: CockpitColors.surfaceLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: CockpitColors.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: CockpitColors.border)),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Normal Günler / Vardiya Modu', style: TextStyle(color: CockpitColors.textMuted, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _rChip('weekdays', 'Gün Seç', repeatMode, (v) => setS(() => repeatMode = v)),
                _rChip('daily', 'Her Gün', repeatMode, (v) => setS(() => repeatMode = v)),
                _rChip('once', 'Tek Sefer', repeatMode, (v) => setS(() => repeatMode = v)),
                _rChip('sabah', 'Sadece Sabah', repeatMode, (v) => setS(() => repeatMode = v)),
                _rChip('aksam', 'Sadece Akşam', repeatMode, (v) => setS(() => repeatMode = v)),
                _rChip('gece', 'Sadece Gece', repeatMode, (v) => setS(() => repeatMode = v)),
                _rChip('workdays', 'İş Günleri', repeatMode, (v) => setS(() => repeatMode = v)),
              ]),
              if (repeatMode == 'weekdays') ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(7, (i) {
                    final dayVal = i + 1;
                    final sel = days.contains(dayVal);
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setS(() {
                        if (sel && days.length > 1) {
                          days.remove(dayVal);
                        } else if (!sel) {
                          days.add(dayVal);
                        }
                      }),
                      child: Container(
                        width: 40,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: sel ? CockpitColors.skyAccent.withAlpha(45) : CockpitColors.surfaceLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: sel ? CockpitColors.skyAccent : CockpitColors.border),
                        ),
                        child: Text(_weekDaysShort[i], style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: sel ? CockpitColors.skyAccent : CockpitColors.textMuted)),
                      ),
                    );
                  }),
                ),
              ],
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final res = await _pickPhoneSound(soundUri, soundTitle);
                  if (res != null) {
                    setS(() {
                      soundUri = res['uri'] ?? '';
                      soundTitle = res['title'] ?? 'Varsayılan Alarm Sesi';
                    });
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: CockpitColors.surfaceLight, borderRadius: BorderRadius.circular(12), border: Border.all(color: CockpitColors.border)),
                  child: Row(children: [
                    const Icon(Icons.music_note_rounded, color: CockpitColors.skyAccent, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Alarm Sesi (Telefon Sesleri)', style: TextStyle(fontSize: 11, color: CockpitColors.textMuted)),
                        Text(soundTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: CockpitColors.textMuted),
                  ]),
                ),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('Titreşim', style: TextStyle(fontSize: 13)),
                    value: vibrate,
                    activeThumbColor: CockpitColors.skyAccent,
                    onChanged: (v) => setS(() => vibrate = v),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<int>(
                  value: snoozeMin,
                  dropdownColor: CockpitColors.surfaceLight,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 5, child: Text('Ertele: 5 dk', style: TextStyle(fontSize: 13))),
                    DropdownMenuItem(value: 10, child: Text('Ertele: 10 dk', style: TextStyle(fontSize: 13))),
                    DropdownMenuItem(value: 15, child: Text('Ertele: 15 dk', style: TextStyle(fontSize: 13))),
                  ],
                  onChanged: (v) { if (v != null) setS(() => snoozeMin = v); },
                ),
              ]),
              const SizedBox(height: 8),
              const Text('Alarm Kapatma Seçeneği', style: TextStyle(color: CockpitColors.textMuted, fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _cChip('math', 'Matematik Hesap', Icons.calculate_rounded, challenge, (v) => setS(() => challenge = v)),
                _cChip('image', 'Resim Bul (3x)', Icons.image_search_rounded, challenge, (v) => setS(() => challenge = v)),
                _cChip('none', 'Normal Kapat', Icons.touch_app_rounded, challenge, (v) => setS(() => challenge = v)),
              ]),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: CockpitColors.skyAccent, foregroundColor: CockpitColors.bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: () async {
                    await _requestAlarmPerms();
                    final item = AlarmItem(
                      id: existing?.id ?? (DateTime.now().millisecondsSinceEpoch % 1000000),
                      hour: picked.hour,
                      minute: picked.minute,
                      label: labelCtrl.text.trim().isEmpty ? 'Alarm' : labelCtrl.text.trim(),
                      enabled: true,
                      repeatMode: repeatMode,
                      challenge: challenge,
                      days: days,
                      soundUri: soundUri,
                      soundTitle: soundTitle,
                      vibrate: vibrate,
                      snoozeMinutes: snoozeMin,
                    );
                    setState(() {
                      if (existing == null) {
                        _alarms.add(item);
                      } else {
                        final idx = _alarms.indexWhere((a) => a.id == existing.id);
                        if (idx != -1) _alarms[idx] = item;
                      }
                      _alarms.sort((a, b) => a.hour != b.hour ? a.hour.compareTo(b.hour) : a.minute.compareTo(b.minute));
                    });
                    await _saveAlarms();
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Alarmı Kaydet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ]),
          ),
        );
      }),
    );
  }

  Widget _rChip(String val, String title, String sel, ValueChanged<String> onSel) {
    final active = val == sel;
    return ChoiceChip(
      label: Text(title),
      selected: active,
      selectedColor: CockpitColors.skyAccent.withAlpha(38),
      backgroundColor: CockpitColors.surfaceLight,
      side: BorderSide(color: active ? CockpitColors.skyAccent : CockpitColors.border),
      labelStyle: TextStyle(color: active ? CockpitColors.skyAccent : CockpitColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 12),
      onSelected: (_) => onSel(val),
    );
  }

  Widget _cChip(String val, String title, IconData icon, String sel, ValueChanged<String> onSel) {
    final active = val == sel;
    return ChoiceChip(
      avatar: Icon(icon, size: 16, color: active ? const Color(0xFFFBBF24) : CockpitColors.textMuted),
      label: Text(title),
      selected: active,
      selectedColor: const Color(0xFFFBBF24).withAlpha(35),
      backgroundColor: CockpitColors.surfaceLight,
      side: BorderSide(color: active ? const Color(0xFFFBBF24) : CockpitColors.border),
      labelStyle: TextStyle(color: active ? const Color(0xFFFBBF24) : CockpitColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 12),
      onSelected: (_) => onSel(val),
    );
  }

  Future<void> _testAlarm(AlarmItem a) async {
    if (Platform.isAndroid) {
      try {
        await _alarmCh.invokeMethod('testAlarmNow', {'alarmJson': jsonEncode(a.toJson())});
      } catch (_) {}
    }
    setState(() => _ringingAlarm = a);
  }

  Future<void> _stopRinging() async {
    if (Platform.isAndroid) {
      try { await _alarmCh.invokeMethod('stopRinging'); } catch (_) {}
    }
    setState(() => _ringingAlarm = null);
    await _reloadAlarmsFromNative();
  }

  Future<void> _snoozeRinging() async {
    final min = _ringingAlarm?.snoozeMinutes ?? 5;
    if (Platform.isAndroid) {
      try { await _alarmCh.invokeMethod('snoozeRinging', {'minutes': min}); } catch (_) {}
    }
    setState(() => _ringingAlarm = null);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Alarm $min dakika ertelendi.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: CockpitColors.skyAccent)));
    }
    if (_ringingAlarm != null) {
      return _AlarmRingingScreen(alarm: _ringingAlarm!, onDismissed: _stopRinging, onSnooze: _snoozeRinging);
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: _selectedTab, children: [_buildCalendarPage(), _buildAlarmPage(), _buildNotesPage()]),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.fromLTRB(10, 6, 10, 10),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            color: CockpitColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: CockpitColors.border),
            boxShadow: [BoxShadow(color: Colors.black.withAlpha(90), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Row(children: [
            _navBtn(Icons.alarm_rounded, 'Alarm', _selectedTab == 1, () => setState(() => _selectedTab = 1)),
            _navBtn(Icons.search_rounded, 'Ara', false, _openSearchDialog),
            _navBtn(Icons.today_rounded, 'Bugün', _selectedTab == 0, _goToToday),
            _navBtn(Icons.widgets_rounded, 'Widget', false, _openWidgetSheet),
            _navBtn(Icons.sticky_note_2_rounded, 'Notlar', _selectedTab == 2, () => setState(() => _selectedTab = 2)),
          ]),
        ),
      ),
    );
  }

  Widget _navBtn(IconData icon, String label, bool active, VoidCallback onTap) {
    final c = active ? CockpitColors.skyAccent : CockpitColors.textMuted;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
              color: active ? CockpitColors.skyAccent.withAlpha(28) : Colors.transparent,
              borderRadius: BorderRadius.circular(14)),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 20, color: c),
            const SizedBox(height: 3),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: c)),
          ]),
        ),
      ),
    );
  }

  Widget _buildCalendarPage() {
    final year = _currentMonth.year, month = _currentMonth.month;
    final leading = DateTime(year, month, 1).weekday - 1;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final weekCount = ((leading + daysInMonth) / 7).ceil();
    final now = DateTime.now();
    final todayShift = _shiftFor(now);
    final tomorrowShift = _shiftFor(now.add(const Duration(days: 1)));
    final todayHoliday = TurkeyHolidays.forDate(now);

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 14, 8),
        child: Row(children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _openMonthYearPicker,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('${_monthsTr[month - 1]} $year', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: -0.3)),
                    const SizedBox(width: 4),
                    const Icon(Icons.keyboard_arrow_down_rounded, color: CockpitColors.skyAccent, size: 24),
                  ]),
                  const Row(children: [
                    Icon(Icons.flight_rounded, size: 11, color: CockpitColors.skyAccent),
                    SizedBox(width: 4),
                    Text('FLIGHT OPS • ROSTER', style: TextStyle(fontSize: 10, letterSpacing: 1.4, fontWeight: FontWeight.w600, color: CockpitColors.textMuted)),
                  ]),
                ]),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(color: CockpitColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: CockpitColors.border)),
            child: IconButton(
              icon: const Icon(Icons.tune_rounded, size: 20, color: CockpitColors.skyAccent),
              onPressed: _openCycleSettings,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              padding: EdgeInsets.zero,
            ),
          ),
        ]),
      ),
      Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: CockpitColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: CockpitColors.border)),
        child: Row(children: [
          Icon(todayShift.icon, size: 15, color: todayShift.accentColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              todayHoliday != null ? 'Bugün: ${todayShift.label} (${todayHoliday.shortName})' : 'Bugün: ${todayShift.label}',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: todayShift.accentColor),
            ),
          ),
          Container(margin: const EdgeInsets.symmetric(horizontal: 10), width: 1, height: 12, color: CockpitColors.border),
          Text('Yarın: ${tomorrowShift.label}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: tomorrowShift.accentColor.withAlpha(220))),
          const SizedBox(width: 6),
          Icon(tomorrowShift.icon, size: 14, color: tomorrowShift.accentColor.withAlpha(220)),
        ]),
      ),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 10),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: CockpitColors.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(18)), border: Border.all(color: CockpitColors.border, width: 0.8)),
        child: Row(
          children: _weekDaysShort.asMap().entries.map((e) => Expanded(
            child: Center(
              child: Text(e.value, style: TextStyle(color: e.key >= 5 ? CockpitColors.skyAccent.withAlpha(190) : CockpitColors.textMuted, fontWeight: FontWeight.w600, fontSize: 12)),
            ),
          )).toList(),
        ),
      ),
      Expanded(
        child: Listener(
          onPointerDown: (e) => _dragStart = e.position,
          onPointerUp: (e) {
            if (_dragStart == null) return;
            final d = e.position - _dragStart!;
            _dragStart = null;
            if (d.distance < 36) return;
            if (d.dy.abs() >= d.dx.abs()) {
              _changeMonth(d.dy > 0 ? -1 : 1);
            } else {
              _changeMonth(d.dx > 0 ? -1 : 1);
            }
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 4),
            decoration: BoxDecoration(
              color: CockpitColors.surface.withAlpha(180),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
              border: const Border(
                left: BorderSide(color: CockpitColors.border, width: 0.8),
                right: BorderSide(color: CockpitColors.border, width: 0.8),
                bottom: BorderSide(color: CockpitColors.border, width: 0.8),
              ),
            ),
            child: Column(
              children: List.generate(weekCount, (w) => Expanded(
                child: Container(
                  decoration: BoxDecoration(border: w < weekCount - 1 ? const Border(bottom: BorderSide(color: CockpitColors.border, width: 0.6)) : null),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: List.generate(7, (c) {
                      final dayNum = w * 7 + c - leading + 1;
                      if (dayNum < 1 || dayNum > daysInMonth) return const Expanded(child: SizedBox());
                      final date = DateTime(year, month, dayNum);
                      final shift = _shiftFor(date);
                      final note = _notes[_dateKey(date)];
                      final holiday = TurkeyHolidays.forDate(date);
                      final isToday = date.year == now.year && date.month == now.month && date.day == now.day;

                      BoxDecoration? cellDecoration;
                      if (holiday != null) {
                        cellDecoration = BoxDecoration(
                          color: CockpitColors.holidayFill,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isToday ? CockpitColors.skyAccent : CockpitColors.holidayBorder.withAlpha(190),
                            width: isToday ? 1.5 : 1,
                          ),
                        );
                      } else if (isToday) {
                        cellDecoration = BoxDecoration(
                          color: CockpitColors.skyAccent.withAlpha(22),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: CockpitColors.skyAccent.withAlpha(160)),
                        );
                      }

                      return Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _onDayTap(date),
                          child: Container(
                            margin: const EdgeInsets.all(1),
                            padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 3),
                            decoration: cellDecoration,
                            child: Column(children: [
                              Text(
                                '$dayNum',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: (isToday || holiday != null) ? FontWeight.bold : FontWeight.w500,
                                  color: isToday ? CockpitColors.skyAccent : (holiday != null ? CockpitColors.holidayText : CockpitColors.textPrimary),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2.5),
                                decoration: BoxDecoration(color: shift.pillBg, borderRadius: BorderRadius.circular(6), border: Border.all(color: shift.pillBorder, width: 0.8)),
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(shift.label, maxLines: 1, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: shift.accentColor)),
                                  ),
                                ),
                              ),
                              if (holiday != null) ...[
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(holiday.shortName, maxLines: 1, style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w700, color: CockpitColors.holidayText)),
                                ),
                              ],
                              if (note != null && note.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Flexible(child: Text('• $note', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w500))),
                              ],
                            ]),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              )),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _buildAlarmPage() {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
        child: Row(children: [
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Alarmlar', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
              Text('Vardiya & Günlük Alarmlar', style: TextStyle(fontSize: 11, color: CockpitColors.textMuted, fontWeight: FontWeight.w600)),
            ]),
          ),
          ElevatedButton.icon(
            onPressed: () => _openAlarmEditor(),
            icon: const Icon(Icons.add_alarm_rounded, size: 18),
            label: const Text('Alarm Kur', style: TextStyle(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(backgroundColor: CockpitColors.skyAccent, foregroundColor: CockpitColors.bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          ),
        ]),
      ),
      if (!_hasAlarmPerms)
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFFBBF24).withAlpha(24), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFFBBF24).withAlpha(110))),
          child: Row(children: [
            const Icon(Icons.notifications_active_rounded, color: Color(0xFFFBBF24)),
            const SizedBox(width: 10),
            const Expanded(child: Text('Alarmların telefon kilitliyken çalması için izinleri onaylayın.', style: TextStyle(fontSize: 12))),
            TextButton(onPressed: _requestAlarmPerms, child: const Text('İzin Ver', style: TextStyle(color: Color(0xFFFBBF24), fontWeight: FontWeight.bold))),
          ]),
        ),
      Expanded(
        child: _alarms.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.alarm_add_rounded, size: 56, color: CockpitColors.skyAccent.withAlpha(140)),
                    const SizedBox(height: 12),
                    const Text('Henüz kurulu alarm yok', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    const Text('Hem normal günler hem vardiya günleri için telefonunuzdaki seslerle alarm kurabilirsiniz.',
                        textAlign: TextAlign.center, style: TextStyle(color: CockpitColors.textMuted, fontSize: 13)),
                  ]),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                itemCount: _alarms.length,
                itemBuilder: (_, i) {
                  final a = _alarms[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: CockpitColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: a.enabled ? CockpitColors.skyAccent.withAlpha(100) : CockpitColors.border),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => _openAlarmEditor(existing: a),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(a.formattedTime, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: a.enabled ? CockpitColors.textPrimary : CockpitColors.textMuted)),
                                Text(a.label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                              ]),
                            ),
                            IconButton(icon: const Icon(Icons.play_arrow_rounded, color: Color(0xFFFBBF24)), onPressed: () => _testAlarm(a)),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: CockpitColors.textMuted),
                              onPressed: () async {
                                setState(() => _alarms.removeWhere((x) => x.id == a.id));
                                await _saveAlarms();
                              },
                            ),
                            Switch(
                              value: a.enabled,
                              activeThumbColor: CockpitColors.skyAccent,
                              onChanged: (v) async {
                                setState(() => _alarms[i] = a.copyWith(enabled: v));
                                await _saveAlarms();
                              },
                            ),
                          ]),
                          const SizedBox(height: 6),
                          Text(_nextAlarmSummary(a), style: TextStyle(fontSize: 11.5, color: a.enabled ? CockpitColors.skyAccent : CockpitColors.textMuted, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          Wrap(spacing: 6, runSpacing: 6, children: [
                            _tag(a.repeatLabel, CockpitColors.skyAccent),
                            _tag(a.challengeLabel, const Color(0xFFFBBF24)),
                            _tag(a.soundTitle, CockpitColors.textMuted),
                          ]),
                        ]),
                      ),
                    ),
                  );
                },
              ),
      ),
    ]);
  }

  Widget _tag(String txt, Color col) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: col.withAlpha(24), borderRadius: BorderRadius.circular(8), border: Border.all(color: col.withAlpha(80))),
      child: Text(txt, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: col, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildNotesPage() {
    final entries = _notes.entries.where((e) => e.value.trim().isNotEmpty).toList()
      ..sort((a, b) => b.key.compareTo(a.key));

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
        child: Row(children: [
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Etkinlik Notları', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
              Text('FLIGHT & DUTY NOTES LOG', style: TextStyle(fontSize: 10, letterSpacing: 1.4, color: CockpitColors.textMuted, fontWeight: FontWeight.w600)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: CockpitColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: CockpitColors.border)),
            child: Text('${entries.length} not', style: const TextStyle(color: CockpitColors.skyAccent, fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ]),
      ),
      Expanded(
        child: entries.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.sticky_note_2_outlined, size: 54, color: CockpitColors.skyAccent.withAlpha(140)),
                    const SizedBox(height: 12),
                    const Text('Henüz kayıtlı not yok', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    const Text('Takvimde bir güne dokunarak eklediğiniz tüm notlar burada tarihleriyle listelenir.',
                        textAlign: TextAlign.center, style: TextStyle(color: CockpitColors.textMuted, fontSize: 13)),
                  ]),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                itemCount: entries.length,
                itemBuilder: (_, i) {
                  final d = DateTime.tryParse(entries[i].key);
                  if (d == null) return const SizedBox.shrink();
                  final shift = _shiftFor(d);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(color: CockpitColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: CockpitColors.border)),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _onDayTap(d),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                              child: Text('${d.day} ${_monthsTr[d.month - 1]} ${d.year} • ${_weekDaysFull[d.weekday - 1]}',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: CockpitColors.skyAccent)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: shift.pillBg, borderRadius: BorderRadius.circular(8), border: Border.all(color: shift.pillBorder)),
                              child: Text(shift.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: shift.accentColor)),
                            ),
                          ]),
                          const SizedBox(height: 8),
                          Text(entries[i].value, style: const TextStyle(fontSize: 14.5, height: 1.4)),
                          const SizedBox(height: 8),
                          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                            TextButton.icon(
                              onPressed: () => setState(() { _currentMonth = DateTime(d.year, d.month, 1); _selectedTab = 0; }),
                              icon: const Icon(Icons.calendar_today_rounded, size: 14),
                              label: const Text('Takvimde Gör', style: TextStyle(fontSize: 12)),
                              style: TextButton.styleFrom(foregroundColor: CockpitColors.textMuted, padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: () => _onDayTap(d),
                              icon: const Icon(Icons.edit_rounded, size: 14),
                              label: const Text('Düzenle', style: TextStyle(fontSize: 12)),
                              style: TextButton.styleFrom(foregroundColor: CockpitColors.skyAccent, padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                            ),
                          ]),
                        ]),
                      ),
                    ),
                  );
                },
              ),
      ),
    ]);
  }
}

class _AlarmRingingScreen extends StatefulWidget {
  final AlarmItem alarm;
  final Future<void> Function() onDismissed, onSnooze;
  const _AlarmRingingScreen({required this.alarm, required this.onDismissed, required this.onSnooze});

  @override
  State<_AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _ChallengeIcon {
  final String name;
  final IconData icon;
  final Color color;
  const _ChallengeIcon(this.name, this.icon, this.color);
}

class _AlarmRingingScreenState extends State<_AlarmRingingScreen> {
  static const _icons = [
    _ChallengeIcon('Uçak', Icons.flight_rounded, Color(0xFF38BDF8)),
    _ChallengeIcon('Kahve', Icons.coffee_rounded, Color(0xFFFBBF24)),
    _ChallengeIcon('Anahtar', Icons.key_rounded, Color(0xFFFB923C)),
    _ChallengeIcon('Saat', Icons.access_time_filled_rounded, Color(0xFF60A5FA)),
    _ChallengeIcon('Ay', Icons.nightlight_round, Color(0xFFA78BFA)),
    _ChallengeIcon('Güneş', Icons.wb_sunny_rounded, Color(0xFFFACC15)),
    _ChallengeIcon('Araba', Icons.directions_car_rounded, Color(0xFF34D399)),
    _ChallengeIcon('Çapa', Icons.anchor_rounded, Color(0xFF2DD4BF)),
    _ChallengeIcon('Kulaklık', Icons.headphones_rounded, Color(0xFFF472B6)),
    _ChallengeIcon('Pusula', Icons.explore_rounded, Color(0xFF38BDF8)),
    _ChallengeIcon('Pil', Icons.battery_charging_full_rounded, Color(0xFF4ADE80)),
    _ChallengeIcon('Zil', Icons.notifications_active_rounded, Color(0xFFF87171)),
  ];

  final _rng = Random();
  late int _a, _b, _c, _ans;
  final _mathCtrl = TextEditingController();
  String? _err;
  late _ChallengeIcon _target;
  late List<_ChallengeIcon> _grid;
  int _found = 0;

  @override
  void initState() {
    super.initState();
    _a = 12 + _rng.nextInt(38);
    _b = 11 + _rng.nextInt(29);
    _c = 2 + _rng.nextInt(7);
    _ans = _a + _b + _c;
    _target = _icons[_rng.nextInt(_icons.length)];
    _grid = List<_ChallengeIcon>.from(_icons)..shuffle(_rng);
  }

  @override
  void dispose() {
    _mathCtrl.dispose();
    super.dispose();
  }

  void _checkMath() {
    if (int.tryParse(_mathCtrl.text.trim()) == _ans) {
      widget.onDismissed();
    } else {
      setState(() { _err = 'Yanlış sonuç! Tekrar deneyin.'; _mathCtrl.clear(); });
    }
  }

  void _tapIcon(_ChallengeIcon item) {
    if (item.name == _target.name) {
      if (_found + 1 >= 3) {
        widget.onDismissed();
      } else {
        setState(() { _found++; _err = null; _grid.shuffle(_rng); });
      }
    } else {
      setState(() { _err = 'Yanlış resim! "${_target.name}" resmine dokunun.'; _grid.shuffle(_rng); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = TimeOfDay.now();
    return Scaffold(
      backgroundColor: CockpitColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(color: const Color(0xFFFBBF24).withAlpha(30), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFFBBF24))),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.alarm_on_rounded, size: 16, color: Color(0xFFFBBF24)),
                SizedBox(width: 6),
                Text('ALARM ÇALIYOR', style: TextStyle(color: Color(0xFFFBBF24), fontWeight: FontWeight.bold, letterSpacing: 1.2, fontSize: 12)),
              ]),
            ),
            const SizedBox(height: 14),
            Text('${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
                style: const TextStyle(fontSize: 54, fontWeight: FontWeight.bold)),
            Text(widget.alarm.label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: CockpitColors.skyAccent)),
            const SizedBox(height: 20),
            Expanded(child: Center(child: SingleChildScrollView(child: _challengeBox()))),
            if (_err != null) ...[
              Text(_err!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFF87171), fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
            ],
            TextButton.icon(
              onPressed: widget.onSnooze,
              icon: const Icon(Icons.snooze_rounded),
              label: Text('${widget.alarm.snoozeMinutes} Dakika Ertele'),
              style: TextButton.styleFrom(foregroundColor: CockpitColors.textMuted),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _challengeBox() {
    if (widget.alarm.challenge == 'math') {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: CockpitColors.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: CockpitColors.border)),
        child: Column(children: [
          const Text('Kapatmak için işlemi çözün', style: TextStyle(color: CockpitColors.textMuted, fontSize: 13)),
          const SizedBox(height: 14),
          Text('$_a + $_b + $_c = ?', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFFFBBF24))),
          const SizedBox(height: 16),
          TextField(
            controller: _mathCtrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              hintText: 'Sonuç',
              filled: true,
              fillColor: CockpitColors.surfaceLight,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: CockpitColors.border)),
            ),
            onSubmitted: (_) => _checkMath(),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _checkMath,
              style: ElevatedButton.styleFrom(backgroundColor: CockpitColors.skyAccent, foregroundColor: CockpitColors.bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              child: const Text('Cevapla ve Alarmı Kapat', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ]),
      );
    }

    if (widget.alarm.challenge == 'image') {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: CockpitColors.surface, borderRadius: BorderRadius.circular(22), border: Border.all(color: CockpitColors.border)),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(_target.icon, color: _target.color, size: 24),
            const SizedBox(width: 8),
            Text('"${_target.name}" resmini bul ($_found/3)', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _grid.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 1),
            itemBuilder: (_, i) {
              final it = _grid[i];
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _tapIcon(it),
                child: Container(
                  decoration: BoxDecoration(color: CockpitColors.surfaceLight, borderRadius: BorderRadius.circular(14), border: Border.all(color: CockpitColors.border)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(it.icon, color: it.color, size: 28),
                    const SizedBox(height: 3),
                    Text(it.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9.5, color: CockpitColors.textMuted)),
                  ]),
                ),
              );
            },
          ),
        ]),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton.icon(
        onPressed: widget.onDismissed,
        icon: const Icon(Icons.alarm_off_rounded, size: 26),
        label: const Text('Alarmı Kapat', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(backgroundColor: CockpitColors.skyAccent, foregroundColor: CockpitColors.bg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
      ),
    );
  }
}
