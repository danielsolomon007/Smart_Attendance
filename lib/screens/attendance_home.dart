import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'login_page.dart';

class AttendanceHome extends StatefulWidget {
  final String phone;
  const AttendanceHome({super.key, required this.phone});

  @override
  State<AttendanceHome> createState() => _AttendanceHomeState();
}

class _AttendanceHomeState extends State<AttendanceHome> {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _loading = true;
  String _name = 'Student';
  String _regNo = 'UNKNOWN';
  String _semester = '1';
  String _section = 'CSE-C';
  Map<String, dynamic> _timetableToday = {};
  Map<String, Map<String, dynamic>> _periodsMeta = {};
  Map<String, dynamic> _attendanceToday = {};
  Map<String, Map<String, int>> _courseCounts = {};
  int openBefore = 10;
  int closeAfter = 5;

  final Color primaryGreen = const Color(0xFF789292);

  @override
  void initState() {
    super.initState();
    _initAll();
  }

  Future<void> _initAll() async {
    try {
      await _loadConfig();
      await _loadUser();
      await _loadTimetable();
      await _loadAttendanceSummary();
      setState(() => _loading = false);
    } catch (e) {
      debugPrint("Error initializing data: $e");
      setState(() => _loading = false);
    }
  }

  Future<void> _loadConfig() async {
    final snap = await _db.child('config/attendance_window').get();
    if (snap.exists && snap.value != null) {
      try {
        final m = Map<String, dynamic>.from(snap.value as Map);
        openBefore =
            int.tryParse(m['open_before_minutes']?.toString() ?? '') ?? openBefore;
        closeAfter =
            int.tryParse(m['close_after_minutes']?.toString() ?? '') ?? closeAfter;
      } catch (e) {
        debugPrint("Error parsing config: $e");
      }
    }
  }

  Future<void> _loadUser() async {
    final snap = await _db.child('users/${widget.phone}').get();
    if (snap.exists && snap.value != null) {
      final m = Map<String, dynamic>.from(snap.value as Map);
      setState(() {
        _name = m['name']?.toString() ?? _name;
        _regNo = m['reg_no']?.toString() ?? _regNo;
        _semester = m['semester']?.toString() ?? _semester;
        _section = m['section']?.toString() ?? _section;
      });
    }
  }

  Future<void> _loadTimetable() async {
    final snap = await _db.child('timetables/$_semester/$_section').get();
    if (snap.exists && snap.value != null) {
      final m = Map<String, dynamic>.from(snap.value as Map);
      if (m.containsKey('periods_meta')) {
        try {
          _periodsMeta = Map<String, dynamic>.from(m['periods_meta'])
              .map((k, v) => MapEntry(k, Map<String, dynamic>.from(v)));
        } catch (_) {
          _periodsMeta = {};
        }
      }

      final weekday =
          DateFormat('EEE').format(DateTime.now()).toLowerCase(); // mon, tue
      if (m.containsKey('days') && (m['days'] as Map).containsKey(weekday)) {
        final arr = List.from((m['days'][weekday]) as List);
        final map = <String, dynamic>{};
        for (final e in arr) {
          final item = Map<String, dynamic>.from(e as Map);
          final idx = item['period'].toString();
          map[idx] = item;
        }
        setState(() => _timetableToday = map);
      } else {
        setState(() => _timetableToday = {});
      }
    } else {
      setState(() => _timetableToday = {});
    }
  }

  Future<void> _loadAttendanceSummary() async {
    final snap = await _db.child('attendance').get();
    final courseCounts = <String, Map<String, int>>{};

    if (!snap.exists || snap.value == null) {
      setState(() => _courseCounts = {});
      return;
    }

    final rootValue = snap.value;
    if (rootValue is! Map) {
      setState(() => _courseCounts = {});
      return;
    }

    final dates = Map<String, dynamic>.from(rootValue as Map);

    for (final dateKey in dates.keys) {
      final dayObjRaw = dates[dateKey];
      if (dayObjRaw is! Map) continue;

      final dayObj = Map<String, dynamic>.from(dayObjRaw);
      if (!dayObj.containsKey(_regNo)) continue;

      final regObjRaw = dayObj[_regNo];
      if (regObjRaw is! Map) continue;

      final regObj = Map<String, dynamic>.from(regObjRaw);
      regObj.forEach((periodIndex, attendanceEntryRaw) {
        if (attendanceEntryRaw is! Map) return;
        final attendanceEntry = Map<String, dynamic>.from(attendanceEntryRaw);
        final periodCode = attendanceEntry['period_code']?.toString() ?? '';
        String courseCode = periodCode;
        if (_periodsMeta.containsKey(periodCode)) {
          courseCode =
              (_periodsMeta[periodCode]!['course_code'] ?? periodCode).toString();
        }

        final status = attendanceEntry['status']?.toString() ?? 'present';
        courseCounts.putIfAbsent(courseCode, () => {'present': 0, 'total': 0});
        courseCounts[courseCode]!['total'] =
            (courseCounts[courseCode]!['total'] ?? 0) + 1;
        if (status == 'present') {
          courseCounts[courseCode]!['present'] =
              (courseCounts[courseCode]!['present'] ?? 0) + 1;
        }
      });
    }

    setState(() => _courseCounts = courseCounts);
  }

  double _overallPercent() {
    int p = 0, t = 0;
    _courseCounts.forEach((_, v) {
      p += v['present'] ?? 0;
      t += v['total'] ?? 0;
    });
    if (t == 0) return 0.0;
    return (p / t) * 100.0;
  }

  bool _isWithinWindow(String startStr, String endStr) {
    final now = DateTime.now();
    try {
      final parts = startStr.split(':');
      final sHour = int.parse(parts[0]);
      final sMin = int.parse(parts[1]);
      final start = DateTime(now.year, now.month, now.day, sHour, sMin);
      final openAt = start.subtract(Duration(minutes: openBefore));
      final closeAt = start.add(Duration(minutes: closeAfter));
      return now.isAfter(openAt) && now.isBefore(closeAt);
    } catch (_) {
      return false;
    }
  }

  Future<void> markPresentManual(
      String periodIdx, Map<String, dynamic> periodItem) async {
    final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final path = 'attendance/$todayKey/$_regNo/$periodIdx';
    final timestamp = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
    final obj = {
      'period_code': periodItem['code'] ?? '',
      'status': 'present',
      'timestamp': timestamp,
      'uid': _auth.currentUser?.uid ?? '',
      'device': 'mobile-app'
    };
    await _db.child(path).set(obj);
    await _loadAttendanceSummary();
    await _loadTodayAttendance();
  }

  Future<void> _loadTodayAttendance() async {
    final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final snap = await _db.child('attendance/$todayKey/$_regNo').get();
    if (snap.exists && snap.value != null) {
      final m = Map<String, dynamic>.from(snap.value as Map);
      setState(() => _attendanceToday = m);
    } else {
      setState(() => _attendanceToday = {});
    }
  }

  Future<void> _logout() async {
    await _auth.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Signed out successfully')),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Row(
        children: [
          const Icon(Icons.account_circle_outlined, size: 52),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(_regNo, style: const TextStyle(color: Colors.grey)),
            Text('$_semester • $_section', style: const TextStyle(color: Colors.grey)),
          ]),
          const Spacer(),
          Column(
            children: [
              const Text("Overall", style: TextStyle(color: Colors.grey)),
              Text("${_overallPercent().toStringAsFixed(1)}%",
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: Colors.deepPurple),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Student Portal"),
        backgroundColor: primaryGreen,
        actions: [
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _initAll(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(),
              const SizedBox(height: 8),
              _buildTimetableCard(),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: const Text(
                  "Courses",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
              const SizedBox(height: 6),
              _buildCourseList(),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimetableCard() {
    if (_timetableToday.isEmpty) {
      return Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
            Text("Today's Timetable", style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text("No timetable found for today."),
          ]),
        ),
      );
    }

    final rows = <Widget>[];
    final sortedKeys = _timetableToday.keys.toList()
      ..sort((a, b) => int.parse(a).compareTo(int.parse(b)));

    for (final idx in sortedKeys) {
      final item = Map<String, dynamic>.from(_timetableToday[idx] as Map);
      final start = (item['start'] ?? '').toString();
      final end = (item['end'] ?? '').toString();
      final code = (item['code'] ?? '').toString();
      final meta = _periodsMeta.containsKey(code) ? _periodsMeta[code] : null;
      final courseName = meta != null ? meta['name']?.toString() ?? code : code;
      final courseCode =
          meta != null ? meta['course_code']?.toString() ?? code : code;
      final present = _attendanceToday.containsKey(idx)
          ? (_attendanceToday[idx]['status'] == 'present')
          : false;
      final within = _isWithinWindow(start, end);

      rows.add(Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: ListTile(
          visualDensity: VisualDensity.compact,
          leading: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12)),
            child: Center(
                child: Text(code,
                    style: const TextStyle(fontWeight: FontWeight.bold))),
          ),
          title: Text(courseName),
          subtitle: Text("$start - $end • $courseCode"),
          trailing: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  present ? 'Present' : (within ? 'Open' : 'Closed'),
                  style: TextStyle(
                    fontSize: 13,
                    color: present
                        ? Colors.green
                        : (within ? primaryGreen : Colors.grey),
                  ),
                ),
                const SizedBox(height: 6),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryGreen,
                    minimumSize: const Size(72, 26),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  ),
                  onPressed: (present || !within)
                      ? null
                      : () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Mark Present'),
                              content: Text(
                                  'Mark present for $courseName ($courseCode)?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Mark'),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) {
                            await markPresentManual(idx, item);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Marked present')),
                            );
                          }
                        },
                  child: const Text('Mark', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
        ),
      ));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: const Text("Today's Timetable",
              style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 6),
        ...rows,
      ],
    );
  }

  Widget _buildCourseList() {
    final Map<String, String> courses = {};
    _periodsMeta.forEach((k, v) {
      final courseCode = v['course_code']?.toString() ?? '';
      final name = v['name']?.toString() ?? '';
      if (courseCode.isNotEmpty) courses[courseCode] = name;
    });

    _courseCounts.keys.forEach((k) {
      courses.putIfAbsent(k, () => k);
    });

    final entries = courses.entries.toList();

    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(children: const [
              Text("No course data available"),
              SizedBox(height: 8),
              Text("Attendance will appear once entries exist.")
            ]),
          ),
        ),
      );
    }

    return Column(
      children: entries.map((e) {
        final code = e.key;
        final name = e.value;
        final present =
            _courseCounts.containsKey(code) ? _courseCounts[code]!['present'] ?? 0 : 0;
        final total =
            _courseCounts.containsKey(code) ? _courseCounts[code]!['total'] ?? 0 : 0;
        final percent = total == 0 ? 0.0 : (present / total) * 100.0;
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(12)),
                  child: Center(
                      child: Text(code.split(RegExp(r'\d')).first,
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text("Present: $present  |  Total: $total",
                            style: const TextStyle(color: Colors.grey)),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: (percent / 100).clamp(0.0, 1.0),
                          minHeight: 8,
                          backgroundColor: Colors.grey[200],
                          color: primaryGreen,
                        )
                      ]),
                ),
                const SizedBox(width: 12),
                Text("${percent.toStringAsFixed(0)}%",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
