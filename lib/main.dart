import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const VardiyaApp());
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

  String get defaultTimeRange {
    switch (this) {
      case ShiftType.sabah:
        return '08:00 - 16:00';
      case ShiftType.aksam:
        return '16:00 - 00:00';
      case ShiftType.gece:
        return '00:00 - 08:00';
      case ShiftType.izin:
        return 'İzinli Gün';
    }
  }

  Color get bgColor {
    switch (this) {
      case ShiftType.sabah:
        return const Color(0xFFE7C443);
      case ShiftType.aksam:
        return const Color(0xFFE36B14);
      case ShiftType.gece:
        return const Color(0xFF1D76D2);
      case ShiftType.izin:
        return const Color(0xFF42B2BA);
    }
  }

  Color get textColor {
    switch (this) {
      case ShiftType.sabah:
        return const Color(0xFF1A1A1A);
      case ShiftType.aksam:
      case ShiftType.gece:
      case ShiftType.izin:
        return Colors.white;
    }
  }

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
        scaffoldBackgroundColor: const Color(0xFF0A0A0C),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF1D76D2),
          secondary: Color(0xFFE7C443),
          surface: Color(0xFF16161A),
        ),
        dialogBackgroundColor: const Color(0xFF1C1C21),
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

class _HomeShellState extends State<HomeShell> {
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

  static const List<String> _weekDaysShort = [
    'P',
    'S',
    'Ç',
    'P',
    'C',
    'C',
    'P',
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

  int _selectedTab = 0;
  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);

  // Ekran görüntüsündeki 4 Aralık 2026 = Sabah 1. gün referansı
  DateTime _anchorDate = DateTime(2026, 12, 4);

  Map<String, String> _overrides = {};
  Map<String, String> _notes = {};
  Map<String, double> _overtimeHours = {};
  int _dailyShiftHours = 8;

  bool _isPaintMode = false;
  ShiftType? _paintShift; // null => Otomatiğe döndür
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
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
    final overtimeRaw = prefs.getString('overtime');
    final anchorRaw = prefs.getString('anchorDate');
    final hours = prefs.getInt('dailyShiftHours');

    setState(() {
      if (overridesRaw != null) {
        _overrides = Map<String, String>.from(jsonDecode(overridesRaw));
      }
      if (notesRaw != null) {
        _notes = Map<String, String>.from(jsonDecode(notesRaw));
      }
      if (overtimeRaw != null) {
        final decoded = Map<String, dynamic>.from(jsonDecode(overtimeRaw));
        _overtimeHours =
            decoded.map((k, v) => MapEntry(k, (v as num).toDouble()));
      }
      if (anchorRaw != null) {
        final parsed = DateTime.tryParse(anchorRaw);
        if (parsed != null) _anchorDate = parsed;
      }
      if (hours != null) {
        _dailyShiftHours = hours;
      }
      _isLoading = false;
    });
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('overrides', jsonEncode(_overrides));
    await prefs.setString('notes', jsonEncode(_notes));
    await prefs.setString('overtime', jsonEncode(_overtimeHours));
    await prefs.setString('anchorDate', _anchorDate.toIso8601String());
    await prefs.setInt('dailyShiftHours', _dailyShiftHours);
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
    final overtimeController = TextEditingController(
      text: (_overtimeHours[key] ?? 0) > 0
          ? _overtimeHours[key]!.toString()
          : '',
    );
    ShiftType selectedShift = currentShift;
    bool useAuto = !isOverridden;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF18181D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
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
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${date.day} ${_monthsTr[date.month - 1]} ${date.year}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: selectedShift.bgColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            selectedShift.label,
                            style: TextStyle(
                              color: selectedShift.textColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Saat: ${selectedShift.defaultTimeRange}',
                      style: const TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Vardiyayı Değiştir (Bu Güne Özel)',
                      style: TextStyle(
                          color: Colors.white70, fontWeight: FontWeight.w600),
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
                            selectedColor: s.bgColor,
                            backgroundColor: const Color(0xFF25252C),
                            labelStyle: TextStyle(
                              color: active ? s.textColor : Colors.white,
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
                          selectedColor: Colors.white24,
                          backgroundColor: const Color(0xFF25252C),
                          labelStyle: const TextStyle(color: Colors.white),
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
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Gün Notu (örn: geylan)',
                        labelStyle: const TextStyle(color: Colors.white60),
                        filled: true,
                        fillColor: const Color(0xFF24242B),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: overtimeController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Fazla Mesai (Saat)',
                        hintText: 'Örn: 2 veya 4.5',
                        hintStyle: const TextStyle(color: Colors.white30),
                        labelStyle: const TextStyle(color: Colors.white60),
                        filled: true,
                        fillColor: const Color(0xFF24242B),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1D76D2),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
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

                            final otText = overtimeController.text
                                .trim()
                                .replaceAll(',', '.');
                            final otVal = double.tryParse(otText) ?? 0;
                            if (otVal <= 0) {
                              _overtimeHours.remove(key);
                            } else {
                              _overtimeHours[key] = otVal;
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
                .where((e) =>
                    e.value.toLowerCase().contains(query.toLowerCase()))
                .toList()
              ..sort((a, b) => a.key.compareTo(b.key));

            return AlertDialog(
              title: const Text('Notlarda Ara'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Not kelimesi yazın...',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (val) => setDialogState(() => query = val),
                    ),
                    const SizedBox(height: 12),
                    if (results.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Kayıtlı not bulunamadı.',
                            style: TextStyle(color: Colors.white54)),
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
                                style: const TextStyle(color: Colors.white60),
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
                  child: const Text('Kapat'),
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
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _selectedTab,
          children: [
            _buildCalendarPage(),
            _buildReportsPage(),
            _buildSharePage(),
            _buildMesaiPage(),
          ],
        ),
      ),
      floatingActionButton: _selectedTab == 0
          ? FloatingActionButton(
              onPressed: () {
                setState(() {
                  _isPaintMode = !_isPaintMode;
                  if (_isPaintMode && _paintShift == null) {
                    _paintShift = ShiftType.sabah;
                  }
                });
              },
              backgroundColor:
                  _isPaintMode ? const Color(0xFF1D76D2) : Colors.white,
              foregroundColor: _isPaintMode ? Colors.white : Colors.black,
              shape: const CircleBorder(),
              child: Icon(_isPaintMode ? Icons.check : Icons.edit),
            )
          : null,
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF19191E),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(0, Icons.calendar_today_rounded, 'Takvim'),
            _navItem(1, Icons.bar_chart_rounded, 'Raporlar'),
            _navItem(2, Icons.share_rounded, 'Paylaşım'),
            _navItem(3, Icons.access_time_filled_rounded, 'Mesailer'),
          ],
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    final active = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF2B2B33) : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: active ? Colors.white : Colors.white54,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: active ? FontWeight.w600 : FontWeight.normal,
                color: active ? Colors.white : Colors.white54,
              ),
            ),
          ],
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

    return Column(
      children: [
        // Üst Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 14, 10),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Text(
                      _monthsTr[month - 1],
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (year != now.year)
                      Text(
                        '$year',
                        style: const TextStyle(
                          fontSize: 18,
                          color: Colors.white54,
                        ),
                      ),
                    IconButton(
                      icon: const Icon(Icons.chevron_left, color: Colors.white70),
                      onPressed: () => _changeMonth(-1),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.chevron_right, color: Colors.white70),
                      onPressed: () => _changeMonth(1),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF232329),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.search, color: Colors.white),
                      onPressed: _openSearchDialog,
                      tooltip: 'Ara',
                    ),
                    IconButton(
                      icon: const Icon(Icons.today_outlined, color: Colors.white),
                      onPressed: _goToToday,
                      tooltip: 'Bugüne Git',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Hızlı Boyama Çubuğu (Kalem ikonuna basınca açılır)
        if (_isPaintMode)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A20),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hızlı Düzenleme: Aşağıdan seçip günlere dokunun',
                  style: TextStyle(fontSize: 12, color: Colors.white70),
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
                            selectedColor: s.bgColor,
                            backgroundColor: const Color(0xFF282830),
                            labelStyle: TextStyle(
                              color: selected ? s.textColor : Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                            onSelected: (_) =>
                                setState(() => _paintShift = s),
                          ),
                        );
                      }),
                      ChoiceChip(
                        label: const Text('Otomatik'),
                        selected: _paintShift == null,
                        selectedColor: Colors.white30,
                        backgroundColor: const Color(0xFF282830),
                        labelStyle: const TextStyle(
                            color: Colors.white, fontSize: 12),
                        onSelected: (_) => setState(() => _paintShift = null),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

        // Haftanın Günleri Başlığı
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: const BoxDecoration(
            color: Color(0xFF151519),
            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
          ),
          child: Row(
            children: _weekDaysShort
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),

        // Takvim Izgarası (Sola/Sağa kaydırma destekli)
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
              color: const Color(0xFF151519),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                children: List.generate(weekCount, (weekIdx) {
                  return Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.white10, width: 0.6),
                        ),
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
                          final ot = _overtimeHours[key];
                          final isToday = date.year == now.year &&
                              date.month == now.month &&
                              date.day == now.day;

                          return Expanded(
                            child: InkWell(
                              onTap: () => _onDayTap(date),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 2, vertical: 4),
                                child: Column(
                                  children: [
                                    // Gün Numarası
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: isToday
                                          ? BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            )
                                          : null,
                                      child: Text(
                                        '$dayNum',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: isToday
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                          color: isToday
                                              ? Colors.black
                                              : Colors.white,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    // Vardiya Etiketi
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 3),
                                      decoration: BoxDecoration(
                                        color: shift.bgColor,
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Center(
                                        child: Text(
                                          shift.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: shift.textColor,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (note != null && note.isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        '• $note',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                    if (ot != null && ot > 0) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        '+${ot.toStringAsFixed(ot % 1 == 0 ? 0 : 1)}s',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Color(0xFFE7C443),
                                          fontWeight: FontWeight.bold,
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

  Widget _buildReportsPage() {
    final year = _currentMonth.year;
    final month = _currentMonth.month;
    final daysInMonth = DateTime(year, month + 1, 0).day;

    final counts = {
      ShiftType.sabah: 0,
      ShiftType.aksam: 0,
      ShiftType.gece: 0,
      ShiftType.izin: 0,
    };
    double totalOvertime = 0;

    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(year, month, d);
      final s = _shiftForDate(date);
      counts[s] = (counts[s] ?? 0) + 1;
      totalOvertime += _overtimeHours[_dateKey(date)] ?? 0;
    }

    final workDays = (counts[ShiftType.sabah] ?? 0) +
        (counts[ShiftType.aksam] ?? 0) +
        (counts[ShiftType.gece] ?? 0);
    final regularHours = workDays * _dailyShiftHours;
    final totalHours = regularHours + totalOvertime;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${_monthsTr[month - 1]} $year Raporu',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _changeMonth(-1),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _changeMonth(1),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF19191F),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            children: [
              _summaryRow('Toplam Çalışılan Gün', '$workDays gün'),
              const Divider(color: Colors.white12, height: 22),
              _summaryRow('Normal Mesai Saati', '$regularHours saat'),
              const Divider(color: Colors.white12, height: 22),
              _summaryRow(
                'Fazla Mesai',
                '${totalOvertime.toStringAsFixed(totalOvertime % 1 == 0 ? 0 : 1)} saat',
                valueColor: const Color(0xFFE7C443),
              ),
              const Divider(color: Colors.white12, height: 22),
              _summaryRow(
                'Genel Toplam Saat',
                '${totalHours.toStringAsFixed(totalHours % 1 == 0 ? 0 : 1)} saat',
                valueColor: const Color(0xFF42B2BA),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'Vardiya Dağılımı',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        ...ShiftType.values.map((s) {
          final c = counts[s] ?? 0;
          final ratio = daysInMonth > 0 ? c / daysInMonth : 0.0;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF19191F),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: s.bgColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          s.label,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    Text(
                      '$c gün (${s == ShiftType.izin ? 0 : c * _dailyShiftHours} saat)',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 7,
                    backgroundColor: Colors.white10,
                    valueColor: AlwaysStoppedAnimation<Color>(s.bgColor),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _summaryRow(String title, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(color: Colors.white70, fontSize: 15)),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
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
    buffer.writeln('📅 *${_monthsTr[month - 1]} $year Vardiya Programı*');
    buffer.writeln('');
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(year, month, d);
      final s = _shiftForDate(date);
      final note = _notes[_dateKey(date)];
      final notePart = (note != null && note.isNotEmpty) ? ' ($note)' : '';
      buffer.writeln('${d.toString().padLeft(2, '0')} ${_monthsTr[month - 1]}: ${s.label}$notePart');
    }
    final shareText = buffer.toString();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_monthsTr[month - 1]} $year Paylaşımı',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Aylık vardiya listenizi tek dokunuşla kopyalayıp WhatsApp veya mesaj olarak paylaşabilirsiniz.',
            style: TextStyle(color: Colors.white60),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF19191F),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: SingleChildScrollView(
                child: Text(
                  shareText,
                  style: const TextStyle(
                      fontSize: 14, height: 1.5, color: Colors.white70),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.copy),
              label: const Text(
                'Listeyi Kopyala',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D76D2),
                foregroundColor: Colors.white,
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

  Widget _buildMesaiPage() {
    final otEntries = _overtimeHours.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Çalışma Düzeni & Mesailer',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF19191F),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Otomatik Döngü Ayarı',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Düzen: 2 Sabah → 2 Akşam → 2 Gece → 2 İzin',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Sabah 1. Gün: ${_anchorDate.day} ${_monthsTr[_anchorDate.month - 1]} ${_anchorDate.year}',
                    style: const TextStyle(color: Color(0xFFE7C443)),
                  ),
                  TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _anchorDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setState(() => _anchorDate = picked);
                        await _saveData();
                      }
                    },
                    child: const Text('Değiştir'),
                  ),
                ],
              ),
              const Divider(color: Colors.white12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Günlük Vardiya Süresi: $_dailyShiftHours saat'),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () async {
                          if (_dailyShiftHours > 4) {
                            setState(() => _dailyShiftHours--);
                            await _saveData();
                          }
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: () async {
                          if (_dailyShiftHours < 16) {
                            setState(() => _dailyShiftHours++);
                            await _saveData();
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Kayıtlı Fazla Mesailer',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        if (otEntries.isEmpty)
          const Text(
            'Henüz fazla mesai eklenmedi. Takvimden herhangi bir güne dokunup fazla mesai saati girebilirsiniz.',
            style: TextStyle(color: Colors.white54),
          )
        else
          ...otEntries.map((e) {
            final d = DateTime.parse(e.key);
            return Card(
              color: const Color(0xFF19191F),
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(
                    '${d.day} ${_monthsTr[d.month - 1]} ${d.year} (${_shiftForDate(d).label})'),
                trailing: Text(
                  '+${e.value} saat',
                  style: const TextStyle(
                    color: Color(0xFFE7C443),
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                onTap: () {
                  setState(() {
                    _currentMonth = DateTime(d.year, d.month, 1);
                    _selectedTab = 0;
                  });
                },
              ),
            );
          }),
      ],
    );
  }
}
