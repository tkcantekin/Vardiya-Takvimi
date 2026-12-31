import 'dart:convert';
import 'dart:io';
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

// Havacılık Kokpit / Gece Uçuşu Renk Paleti
class CockpitColors {
  static const Color bg = Color(0xFF080D16);
  static const Color surface = Color(0xFF101826);
  static const Color surfaceLight = Color(0xFF172236);
  static const Color border = Color(0xFF1E2D45);
  static const Color skyAccent = Color(0xFF38BDF8);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF94A3B8);
}

enum ShiftType {
  sabah,
  aksam,
  gece,
  izin,
}

extension ShiftTypeExt on ShiftType {
  String get label {
    switch (this) {
      case ShiftType.sabah:
        return 'Sabah';
      case ShiftType.aksam:
        return 'Akşam';
      case ShiftType.gece:
        return 'Gece';
      case ShiftType.izin:
        return 'İzin';
    }
  }

  String get aviationCode {
    switch (this) {
      case ShiftType.sabah:
        return 'AM OPS';
      case ShiftType.aksam:
        return 'PM OPS';
      case ShiftType.gece:
        return 'NIGHT OPS';
      case ShiftType.izin:
        return 'OFF DUTY';
    }
  }

  String get defaultTimeRange {
    switch (this) {
      case ShiftType.sabah:
        return '08:00 - 16:00';
      case ShiftType.aksam:
        return '16:00 - 00:00';
      case ShiftType.gece:
        return '00:00 - 08:00';
      case ShiftType.izin:
        return 'Dinlenme / İstirahat';
    }
  }

  IconData get icon {
    switch (this) {
      case ShiftType.sabah:
        return Icons.wb_twilight_rounded;
      case ShiftType.aksam:
        return Icons.flight_takeoff_rounded;
      case ShiftType.gece:
        return Icons.nights_stay_rounded;
      case ShiftType.izin:
        return Icons.airplanemode_inactive_rounded;
    }
  }

  Color get accentColor {
    switch (this) {
      case ShiftType.sabah:
        return const Color(0xFFFBBF24); // Amber Gold
      case ShiftType.aksam:
        return const Color(0xFFFB923C); // Sunset Orange
      case ShiftType.gece:
        return const Color(0xFF60A5FA); // Night Sky Blue
      case ShiftType.izin:
        return const Color(0xFF2DD4BF); // Radar Teal
    }
  }

  Color get pillBg => accentColor.withAlpha(36);
  Color get pillBorder => accentColor.withAlpha(115);

  String get keyName => name;

  static ShiftType? fromKey(String? key) {
    if (key == null) return null;
    for (final v in ShiftType.values) {
      if (v.name == key) return v;
    }
    return null;
  }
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
  static const String _androidPackage = 'com.vardiya.takvim.vardiya_takvimi';

  static const List<String> _monthsTr = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  static const List<String> _monthsShort = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];

  static const List<String> _weekDaysShort = [
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
    'Paz',
  ];

  // 8 günlük çalışma döngüsü: 2 Sabah, 2 Akşam, 2 Gece, 2 İzin
  static const List<ShiftType> _cyclePattern = [
    ShiftType.sabah,
    ShiftType.sabah,
    ShiftType.aksam,
    ShiftType.aksam,
    ShiftType.gece,
    ShiftType.gece,
    ShiftType.izin,
    ShiftType.izin,
  ];

  // 0: Takvim, 1: Paylaş
  int _selectedTab = 0;
  DateTime _currentMonth =
      DateTime(DateTime.now().year, DateTime.now().month, 1);

  // 4 Aralık 2026 = Sabah 1. gün referansı
  DateTime _anchorDate = DateTime(2026, 12, 4);

  Map<String, String> _overrides = {};
  Map<String, String> _notes = {};

  bool _isPaintMode = false;
  ShiftType? _paintShift;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    }
  }

  String _dateKey(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final overridesRaw = prefs.getString('overrides');
    final notesRaw = prefs.getString('notes');
    final anchorRaw = prefs.getString('anchorDate');

    setState(() {
      if (overridesRaw != null) {
        _overrides = Map<String, String>.from(jsonDecode(overridesRaw));
      }
      if (notesRaw != null) {
        _notes = Map<String, String>.from(jsonDecode(notesRaw));
      }
      if (anchorRaw != null) {
        final parsed = DateTime.tryParse(anchorRaw);
        if (parsed != null) _anchorDate = parsed;
      }
      _isLoading = false;
    });

    await _syncHomeWidgets();
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('overrides', jsonEncode(_overrides));
    await prefs.setString('notes', jsonEncode(_notes));
    await prefs.setString('anchorDate', _anchorDate.toIso8601String());
    await _syncHomeWidgets();
  }

  Future<void> _syncHomeWidgets() async {
    if (!Platform.isAndroid) return;
    try {
      await HomeWidget.saveWidgetData<String>(
          'anchorDate', _anchorDate.toIso8601String());
      await HomeWidget.saveWidgetData<String>(
          'overrides', jsonEncode(_overrides));
      await HomeWidget.saveWidgetData<String>('notes', jsonEncode(_notes));
      await HomeWidget.saveWidgetData<String>('overtime', '{}');

      await Future.wait([
        HomeWidget.updateWidget(
          androidName: 'AyWidgetProvider',
          qualifiedAndroidName: '$_androidPackage.AyWidgetProvider',
        ),
        HomeWidget.updateWidget(
          androidName: 'HaftaWidgetProvider',
          qualifiedAndroidName: '$_androidPackage.HaftaWidgetProvider',
        ),
        HomeWidget.updateWidget(
          androidName: 'BugunWidgetProvider',
          qualifiedAndroidName: '$_androidPackage.BugunWidgetProvider',
        ),
      ]);
    } catch (_) {
      // Widget henüz kurulu değilse sessizce geç
    }
  }

  Future<void> _pinHomeWidget(String providerClassName, String title) async {
    if (!Platform.isAndroid) return;
    try {
      await _syncHomeWidgets();
      final supported = await HomeWidget.isRequestPinWidgetSupported();
      if (supported == true) {
        await HomeWidget.requestPinWidget(
          name: providerClassName,
          androidName: providerClassName,
          qualifiedAndroidName: '$_androidPackage.$providerClassName',
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '$title için ana ekrana ekleme penceresi açıldı.',
              ),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Cihazınız tek dokunuşla eklemeyi desteklemiyor. Ana ekrana basılı tutup Widgetlar menüsünden ekleyebilirsiniz.',
              ),
            ),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Ana ekrana basılı tutup Widgetlar menüsünden Vardiya Takvimi widget\'ını seçebilirsiniz.',
            ),
          ),
        );
      }
    }
  }

  void _openWidgetGallerySheet() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: CockpitColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final bottomPad = MediaQuery.of(ctx).viewPadding.bottom + 24;
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, bottomPad),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Icon(Icons.widgets_rounded,
                        color: CockpitColors.skyAccent, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'Ana Ekran Widget\'ları',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: CockpitColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Eklemek istediğiniz widget boyutunu seçin. Ayrıca telefonun ana ekranına basılı tutup Widgetlar bölümünden de ekleyebilirsiniz.',
                  style:
                      TextStyle(color: CockpitColors.textMuted, fontSize: 12.5),
                ),
                const SizedBox(height: 16),
                _widgetOptionCard(
                  sizeBadge: '4x6',
                  title: 'Aylık Vardiya Takvimi',
                  subtitle: 'Tüm ayı, vardiyaları ve notları tek bakışta görün.',
                  icon: Icons.calendar_view_month_rounded,
                  onTap: () {
                    Navigator.pop(ctx);
                    _pinHomeWidget('AyWidgetProvider', '4x6 Ay Widget');
                  },
                ),
                const SizedBox(height: 10),
                _widgetOptionCard(
                  sizeBadge: '4x2',
                  title: 'Haftalık Vardiya Şeridi',
                  subtitle:
                      'İçinde bulunduğunuz haftanın 7 günlük vardiya planı.',
                  icon: Icons.view_week_rounded,
                  onTap: () {
                    Navigator.pop(ctx);
                    _pinHomeWidget('HaftaWidgetProvider', '4x2 Hafta Widget');
                  },
                ),
                const SizedBox(height: 10),
                _widgetOptionCard(
                  sizeBadge: '2x2',
                  title: 'Bugün Vardiya Özeti',
                  subtitle: 'Bugünün vardiyası, saati, notu ve yarınki görev.',
                  icon: Icons.today_rounded,
                  onTap: () {
                    Navigator.pop(ctx);
                    _pinHomeWidget('BugunWidgetProvider', '2x2 Bugün Widget');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _widgetOptionCard({
    required String sizeBadge,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CockpitColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CockpitColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: CockpitColors.skyAccent.withAlpha(28),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CockpitColors.skyAccent.withAlpha(110)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: CockpitColors.skyAccent),
                Text(
                  sizeBadge,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: CockpitColors.skyAccent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: CockpitColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: CockpitColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: CockpitColors.skyAccent,
              foregroundColor: CockpitColors.bg,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Ekle',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _openCycleSettingsSheet() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: CockpitColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final bottomPad = MediaQuery.of(ctx).viewPadding.bottom + 24;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, bottomPad),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Vardiya Döngü Ayarı',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: CockpitColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '2 Sabah → 2 Akşam → 2 Gece → 2 İzin',
                    style:
                        TextStyle(color: CockpitColors.skyAccent, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: CockpitColors.surfaceLight,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: CockpitColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Sabah 1. Gün Referansı',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: CockpitColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_anchorDate.day} ${_monthsTr[_anchorDate.month - 1]} ${_anchorDate.year}',
                                style: const TextStyle(
                                  color: Color(0xFFFBBF24),
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _anchorDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setState(() => _anchorDate = picked);
                              setSheetState(() {});
                              await _saveData();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: CockpitColors.skyAccent,
                            foregroundColor: CockpitColors.bg,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Değiştir',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  ShiftType _autoShiftForDate(DateTime date) {
    final utcDate = DateTime.utc(date.year, date.month, date.day);
    final utcAnchor =
        DateTime.utc(_anchorDate.year, _anchorDate.month, _anchorDate.day);
    final diff = utcDate.difference(utcAnchor).inDays;
    final idx = ((diff % 8) + 8) % 8;
    return _cyclePattern[idx];
  }

  ShiftType _shiftForDate(DateTime date) {
    final overrideKey = _overrides[_dateKey(date)];
    return ShiftTypeExt.fromKey(overrideKey) ?? _autoShiftForDate(date);
  }

  void _changeMonth(int delta) {
    setState(() {
      _currentMonth =
          DateTime(_currentMonth.year, _currentMonth.month + delta, 1);
    });
  }

  void _goToToday() {
    final now = DateTime.now();
    setState(() {
      _currentMonth = DateTime(now.year, now.month, 1);
      _selectedTab = 0;
    });
  }

  Future<void> _openMonthYearPicker() async {
    int pickedYear = _currentMonth.year;
    final now = DateTime.now();

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: CockpitColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: const BorderSide(color: CockpitColors.border),
              ),
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded,
                        color: CockpitColors.textPrimary),
                    onPressed: () => setDialogState(() => pickedYear--),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.flight_rounded,
                          size: 18, color: CockpitColors.skyAccent),
                      const SizedBox(width: 8),
                      Text(
                        '$pickedYear',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: CockpitColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded,
                        color: CockpitColors.textPrimary),
                    onPressed: () => setDialogState(() => pickedYear++),
                  ),
                ],
              ),
              content: SizedBox(
                width: 300,
                child: GridView.builder(
                  shrinkWrap: true,
                  itemCount: 12,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.1,
                  ),
                  itemBuilder: (_, idx) {
                    final m = idx + 1;
                    final isSelected = pickedYear == _currentMonth.year &&
                        m == _currentMonth.month;
                    final isCurrentRealMonth =
                        pickedYear == now.year && m == now.month;

                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        setState(() {
                          _currentMonth = DateTime(pickedYear, m, 1);
                        });
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? CockpitColors.skyAccent.withAlpha(45)
                              : CockpitColors.surfaceLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? CockpitColors.skyAccent
                                : (isCurrentRealMonth
                                    ? Colors.white30
                                    : CockpitColors.border),
                          ),
                        ),
                        child: Text(
                          _monthsShort[idx],
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? CockpitColors.skyAccent
                                : CockpitColors.textPrimary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    setState(() {
                      _currentMonth = DateTime(now.year, now.month, 1);
                    });
                    Navigator.pop(ctx);
                  },
                  child: const Text('Bugüne Git',
                      style: TextStyle(color: CockpitColors.skyAccent)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Kapat',
                      style: TextStyle(color: CockpitColors.textMuted)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _onDayTap(DateTime date) async {
    final key = _dateKey(date);

    if (_isPaintMode) {
      setState(() {
        if (_paintShift == null) {
          _overrides.remove(key);
        } else {
          _overrides[key] = _paintShift!.keyName;
        }
      });
      await _saveData();
      return;
    }

    final currentShift = _shiftForDate(date);
    final isOverridden = _overrides.containsKey(key);
    final noteController = TextEditingController(text: _notes[key] ?? '');
    ShiftType selectedShift = currentShift;
    bool useAuto = !isOverridden;

    await showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: CockpitColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final kb = MediaQuery.of(ctx).viewInsets.bottom;
            final sysBar = MediaQuery.of(ctx).viewPadding.bottom;
            final bottomPad = (kb > sysBar ? kb : sysBar) + 22;

            return Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, bottomPad),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${date.day} ${_monthsTr[date.month - 1]} ${date.year}',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: CockpitColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${selectedShift.aviationCode} • ${selectedShift.defaultTimeRange}',
                                style: const TextStyle(
                                    color: CockpitColors.textMuted,
                                    fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: selectedShift.pillBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: selectedShift.pillBorder),
                          ),
                          child: Row(
                            children: [
                              Icon(selectedShift.icon,
                                  size: 16, color: selectedShift.accentColor),
                              const SizedBox(width: 6),
                              Text(
                                selectedShift.label,
                                style: TextStyle(
                                  color: selectedShift.accentColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Vardiyayı Değiştir',
                      style: TextStyle(
                          color: CockpitColors.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...ShiftType.values.map((s) {
                          final active = !useAuto && selectedShift == s;
                          return ChoiceChip(
                            label: Text(s.label),
                            selected: active,
                            selectedColor: s.pillBg,
                            backgroundColor: CockpitColors.surfaceLight,
                            side: BorderSide(
                              color:
                                  active ? s.accentColor : CockpitColors.border,
                            ),
                            labelStyle: TextStyle(
                              color: active
                                  ? s.accentColor
                                  : CockpitColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) {
                              setSheetState(() {
                                useAuto = false;
                                selectedShift = s;
                              });
                            },
                          );
                        }),
                        ChoiceChip(
                          label: Text(
                              'Otomatik (${_autoShiftForDate(date).label})'),
                          selected: useAuto,
                          selectedColor: CockpitColors.skyAccent.withAlpha(35),
                          backgroundColor: CockpitColors.surfaceLight,
                          side: BorderSide(
                            color: useAuto
                                ? CockpitColors.skyAccent
                                : CockpitColors.border,
                          ),
                          labelStyle: TextStyle(
                            color: useAuto
                                ? CockpitColors.skyAccent
                                : CockpitColors.textPrimary,
                          ),
                          onSelected: (_) {
                            setSheetState(() {
                              useAuto = true;
                              selectedShift = _autoShiftForDate(date);
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: noteController,
                      minLines: 3,
                      maxLines: 5,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      style: const TextStyle(color: CockpitColors.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Uçuş / Gün Notu',
                        alignLabelWithHint: true,
                        hintText: 'Örn: geylan, T/O, sağlık kontrolü...',
                        hintStyle: const TextStyle(color: Colors.white24),
                        labelStyle:
                            const TextStyle(color: CockpitColors.textMuted),
                        filled: true,
                        fillColor: CockpitColors.surfaceLight,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: CockpitColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              const BorderSide(color: CockpitColors.border),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: CockpitColors.skyAccent,
                          foregroundColor: CockpitColors.bg,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () async {
                          setState(() {
                            if (useAuto) {
                              _overrides.remove(key);
                            } else {
                              _overrides[key] = selectedShift.keyName;
                            }

                            final noteText = noteController.text.trim();
                            if (noteText.isEmpty) {
                              _notes.remove(key);
                            } else {
                              _notes[key] = noteText;
                            }
                          });
                          await _saveData();
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: const Text(
                          'Kaydet',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openSearchDialog() {
    String query = '';
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            final results = _notes.entries
                .where(
                    (e) => e.value.toLowerCase().contains(query.toLowerCase()))
                .toList()
              ..sort((a, b) => a.key.compareTo(b.key));

            return AlertDialog(
              backgroundColor: CockpitColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: CockpitColors.border),
              ),
              title: const Text('Notlarda Ara'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'Not kelimesi yazın...',
                        prefixIcon: const Icon(Icons.search),
                        filled: true,
                        fillColor: CockpitColors.surfaceLight,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (val) => setDialogState(() => query = val),
                    ),
                    const SizedBox(height: 12),
                    if (results.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Kayıtlı not bulunamadı.',
                            style: TextStyle(color: CockpitColors.textMuted)),
                      )
                    else
                      SizedBox(
                        height: 200,
                        child: ListView.builder(
                          itemCount: results.length,
                          itemBuilder: (context, i) {
                            final item = results[i];
                            final date = DateTime.parse(item.key);
                            final shift = _shiftForDate(date);
                            return ListTile(
                              dense: true,
                              title: Text(item.value),
                              subtitle: Text(
                                '${date.day} ${_monthsTr[date.month - 1]} ${date.year} • ${shift.label}',
                                style: const TextStyle(
                                    color: CockpitColors.textMuted),
                              ),
                              onTap: () {
                                setState(() {
                                  _currentMonth =
                                      DateTime(date.year, date.month, 1);
                                  _selectedTab = 0;
                                });
                                Navigator.pop(ctx);
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Kapat',
                      style: TextStyle(color: CockpitColors.skyAccent)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: CockpitColors.skyAccent),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _selectedTab,
          children: [
            _buildCalendarPage(),
            _buildSharePage(),
          ],
        ),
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
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(90),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              _bottomBarItem(
                icon: Icons.calendar_month_rounded,
                label: 'Takvim',
                active: _selectedTab == 0 && !_isPaintMode,
                onTap: () => setState(() => _selectedTab = 0),
              ),
              _bottomBarItem(
                icon: _isPaintMode
                    ? Icons.check_circle_rounded
                    : Icons.brush_rounded,
                label: _isPaintMode ? 'Bitti' : 'Boya',
                active: _isPaintMode,
                onTap: () {
                  setState(() {
                    _selectedTab = 0;
                    _isPaintMode = !_isPaintMode;
                    if (_isPaintMode && _paintShift == null) {
                      _paintShift = ShiftType.sabah;
                    }
                  });
                },
              ),
              _bottomBarItem(
                icon: Icons.search_rounded,
                label: 'Ara',
                active: false,
                onTap: _openSearchDialog,
              ),
              _bottomBarItem(
                icon: Icons.today_rounded,
                label: 'Bugün',
                active: false,
                onTap: _goToToday,
              ),
              _bottomBarItem(
                icon: Icons.widgets_rounded,
                label: 'Widget',
                active: false,
                onTap: _openWidgetGallerySheet,
              ),
              _bottomBarItem(
                icon: Icons.ios_share_rounded,
                label: 'Paylaş',
                active: _selectedTab == 1,
                onTap: () => setState(() => _selectedTab = 1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomBarItem({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final color = active ? CockpitColors.skyAccent : CockpitColors.textMuted;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: active
                ? CockpitColors.skyAccent.withAlpha(28)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalendarPage() {
    final year = _currentMonth.year;
    final month = _currentMonth.month;
    final firstDay = DateTime(year, month, 1);
    final leadingEmpty = firstDay.weekday - 1;
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final totalCells = leadingEmpty + daysInMonth;
    final weekCount = (totalCells / 7).ceil();
    final now = DateTime.now();
    final todayShift = _shiftForDate(now);
    final tomorrowShift = _shiftForDate(now.add(const Duration(days: 1)));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 14, 8),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _openMonthYearPicker,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${_monthsTr[month - 1]} $year',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: CockpitColors.textPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: CockpitColors.skyAccent,
                              size: 24,
                            ),
                          ],
                        ),
                        const Row(
                          children: [
                            Icon(Icons.flight_rounded,
                                size: 11, color: CockpitColors.skyAccent),
                            SizedBox(width: 4),
                            Text(
                              'FLIGHT OPS • ROSTER',
                              style: TextStyle(
                                fontSize: 10,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w600,
                                color: CockpitColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: CockpitColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: CockpitColors.border),
                ),
                child: IconButton(
                  icon: const Icon(Icons.tune_rounded,
                      size: 20, color: CockpitColors.skyAccent),
                  onPressed: _openCycleSettingsSheet,
                  tooltip: 'Vardiya Döngü Ayarı',
                  constraints:
                      const BoxConstraints(minWidth: 40, minHeight: 40),
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ),

        if (!_isPaintMode)
          Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: CockpitColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CockpitColors.border),
            ),
            child: Row(
              children: [
                Icon(todayShift.icon, size: 15, color: todayShift.accentColor),
                const SizedBox(width: 6),
                Text(
                  'Bugün: ${todayShift.label}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: todayShift.accentColor,
                  ),
                ),
                const Spacer(),
                Container(
                  width: 1,
                  height: 12,
                  color: CockpitColors.border,
                ),
                const Spacer(),
                Text(
                  'Yarın: ${tomorrowShift.label}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: tomorrowShift.accentColor.withAlpha(220),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(tomorrowShift.icon,
                    size: 14, color: tomorrowShift.accentColor.withAlpha(220)),
              ],
            ),
          ),

        if (_isPaintMode)
          Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: CockpitColors.surfaceLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: CockpitColors.skyAccent.withAlpha(100)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hızlı Boyama Aktif — Seçip günlere dokunun',
                  style:
                      TextStyle(fontSize: 11, color: CockpitColors.skyAccent),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ...ShiftType.values.map((s) {
                        final selected = _paintShift == s;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(s.label),
                            selected: selected,
                            selectedColor: s.pillBg,
                            backgroundColor: CockpitColors.surface,
                            side: BorderSide(
                              color: selected
                                  ? s.accentColor
                                  : CockpitColors.border,
                            ),
                            labelStyle: TextStyle(
                              color: selected
                                  ? s.accentColor
                                  : CockpitColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                            onSelected: (_) => setState(() => _paintShift = s),
                          ),
                        );
                      }),
                      ChoiceChip(
                        label: const Text('Otomatik'),
                        selected: _paintShift == null,
                        selectedColor: CockpitColors.skyAccent.withAlpha(35),
                        backgroundColor: CockpitColors.surface,
                        side: BorderSide(
                          color: _paintShift == null
                              ? CockpitColors.skyAccent
                              : CockpitColors.border,
                        ),
                        labelStyle: TextStyle(
                          color: _paintShift == null
                              ? CockpitColors.skyAccent
                              : CockpitColors.textPrimary,
                          fontSize: 12,
                        ),
                        onSelected: (_) => setState(() => _paintShift = null),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

        Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: CockpitColors.surface,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(18)),
            border: Border.all(color: CockpitColors.border, width: 0.8),
          ),
          child: Row(
            children: _weekDaysShort.asMap().entries.map((entry) {
              final isWeekend = entry.key >= 5;
              return Expanded(
                child: Center(
                  child: Text(
                    entry.value,
                    style: TextStyle(
                      color: isWeekend
                          ? CockpitColors.skyAccent.withAlpha(190)
                          : CockpitColors.textMuted,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        Expanded(
          child: GestureDetector(
            onHorizontalDragEnd: (details) {
              if (details.primaryVelocity == null) return;
              if (details.primaryVelocity! < -250) {
                _changeMonth(1);
              } else if (details.primaryVelocity! > 250) {
                _changeMonth(-1);
              }
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 10),
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 4),
              decoration: BoxDecoration(
                color: CockpitColors.surface.withAlpha(180),
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(18)),
                border: const Border(
                  left: BorderSide(color: CockpitColors.border, width: 0.8),
                  right: BorderSide(color: CockpitColors.border, width: 0.8),
                  bottom: BorderSide(color: CockpitColors.border, width: 0.8),
                ),
              ),
              child: Column(
                children: List.generate(weekCount, (weekIdx) {
                  return Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        border: weekIdx < weekCount - 1
                            ? const Border(
                                bottom: BorderSide(
                                    color: CockpitColors.border, width: 0.6),
                              )
                            : null,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: List.generate(7, (dayCol) {
                          final cellIndex = weekIdx * 7 + dayCol;
                          final dayNum = cellIndex - leadingEmpty + 1;

                          if (dayNum < 1 || dayNum > daysInMonth) {
                            return const Expanded(child: SizedBox());
                          }

                          final date = DateTime(year, month, dayNum);
                          final key = _dateKey(date);
                          final shift = _shiftForDate(date);
                          final note = _notes[key];
                          final isToday = date.year == now.year &&
                              date.month == now.month &&
                              date.day == now.day;

                          return Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _onDayTap(date),
                              child: Container(
                                margin: const EdgeInsets.all(1),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 1.5, vertical: 3),
                                decoration: isToday
                                    ? BoxDecoration(
                                        color: CockpitColors.skyAccent
                                            .withAlpha(22),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: CockpitColors.skyAccent
                                              .withAlpha(160),
                                          width: 1,
                                        ),
                                      )
                                    : null,
                                child: Column(
                                  children: [
                                    Text(
                                      '$dayNum',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: isToday
                                            ? FontWeight.bold
                                            : FontWeight.w500,
                                        color: isToday
                                            ? CockpitColors.skyAccent
                                            : CockpitColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 2, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: shift.pillBg,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: shift.pillBorder,
                                          width: 0.8,
                                        ),
                                      ),
                                      child: Center(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            shift.label,
                                            maxLines: 1,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: shift.accentColor,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (note != null && note.isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Flexible(
                                        child: Text(
                                          '• $note',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 9.5,
                                            color: CockpitColors.textPrimary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSharePage() {
    final year = _currentMonth.year;
    final month = _currentMonth.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;

    final buffer = StringBuffer();
    buffer.writeln('✈️ *${_monthsTr[month - 1]} $year Vardiya Programı*');
    buffer.writeln('');
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(year, month, d);
      final s = _shiftForDate(date);
      final note = _notes[_dateKey(date)];
      final notePart = (note != null && note.isNotEmpty) ? ' ($note)' : '';
      buffer.writeln(
          '${d.toString().padLeft(2, '0')} ${_monthsTr[month - 1]}: ${s.label}$notePart');
    }
    final shareText = buffer.toString();

    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_monthsTr[month - 1]} $year Paylaşımı',
            style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Aylık uçuş/vardiya çizelgenizi tek dokunuşla kopyalayıp WhatsApp veya ekip arkadaşlarınızla paylaşın.',
            style: TextStyle(color: CockpitColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: CockpitColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: CockpitColors.border),
              ),
              child: SingleChildScrollView(
                child: Text(
                  shareText,
                  style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.55,
                      color: CockpitColors.textPrimary),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.copy_rounded),
              label: const Text(
                'Roster Listesini Kopyala',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: CockpitColors.skyAccent,
                foregroundColor: CockpitColors.bg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: shareText));
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Vardiya listesi panoya kopyalandı!'),
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
