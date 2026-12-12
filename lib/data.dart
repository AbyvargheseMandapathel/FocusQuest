import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('focusquest');

class AppInfo {
  AppInfo(this.pkg, this.name, this.category, this.icon);
  final String pkg, name, category;
  final Uint8List icon;
}

class Achievement {
  const Achievement(this.title, this.detail, this.done);
  final String title, detail;
  final bool done;
}

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String duration(int ms) {
  final m = ms ~/ 60000;
  return m >= 60 ? '${m ~/ 60}h ${m % 60}m' : '${m}m';
}

class Store extends ChangeNotifier {
  Map<String, dynamic> config = {};
  Map<String, dynamic> progress = {};
  Map<String, int> usage = {};
  List<int> week = List.filled(7, 0);
  List<AppInfo> apps = [];
  int yesterdaySoFar = 0, resisted = 0, opened = 0, emergencies = 0;
  bool usageAccess = false, blockerOn = false, ready = false;
  bool _refreshing = false;

  Future<void> init() async {
    final data = await _channel.invokeMapMethod<String, String>('load');
    config = jsonDecode(data!['config']!);
    progress = jsonDecode(data['progress']!);
    config.putIfAbsent('name', () => 'friend');
    config.putIfAbsent('goalMin', () => 180);
    config.putIfAbsent('emergencyMin', () => 5);
    config.putIfAbsent('emergencyPerDay', () => 3);
    config.putIfAbsent('apps', () => <String, dynamic>{});
    progress.putIfAbsent('since', () => dayKey(DateTime.now()));
    progress.putIfAbsent('days', () => <String, dynamic>{});
    await saveConfig();
    await refresh();
    ready = true;
    notifyListeners();
    apps = (await _channel.invokeListMethod<Map>('apps'))!
        .map((m) => AppInfo(m['pkg'], m['name'], m['category'], m['icon']))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    notifyListeners();
  }

  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final s = (await _channel.invokeMapMethod<String, dynamic>('stats'))!;
      usage = Map<String, int>.from(s['usage']);
      week = List<int>.from(s['week']);
      yesterdaySoFar = s['yesterdaySoFar'];
      usageAccess = s['usageAccess'];
      blockerOn = s['blockerOn'];
      resisted = s['resisted'];
      opened = s['opened'];
      emergencies = s['emergencies'];
      _score();
      claimFocus();
      notifyListeners();
    } finally {
      _refreshing = false;
    }
  }

  Future<void> saveConfig() => _channel.invokeMethod('saveConfig', jsonEncode(config));
  Future<void> _saveProgress() => _channel.invokeMethod('saveProgress', jsonEncode(progress));

  Future<void> update(void Function() change) async {
    change();
    notifyListeners();
    await saveConfig();
  }

  // ---------- Screen time ----------
  int get todayMs => usage.values.fold(0, (a, b) => a + b);
  int get goalMs => (config['goalMin'] as int) * 60000;

  // ---------- App limits ----------
  Map<String, dynamic>? rule(String pkg) => config['apps'][pkg];
  bool isBlocking(String pkg) => rule(pkg)?['enabled'] == true;
  int limitOf(String pkg) => rule(pkg)?['limit'] ?? 30;
  Future<void> setRule(String pkg, {bool? enabled, int? limit}) => update(() {
        config['apps'][pkg] = <String, dynamic>{
          'enabled': enabled ?? isBlocking(pkg),
          'limit': limit ?? limitOf(pkg),
        };
      });

  // ---------- Focus ----------
  int get focusUntil => config['focus']?['until'] ?? 0;
  bool get focusing => focusUntil > DateTime.now().millisecondsSinceEpoch;

  Future<void> startFocus(int minutes, bool block, bool essentials, bool fire) async {
    await update(() => config['focus'] = <String, dynamic>{
          'until': DateTime.now().millisecondsSinceEpoch + minutes * 60000,
          'minutes': minutes,
          'block': block,
          'strict': block && !essentials,
        });
    if (fire) await sound(true);
  }

  Future<void> stopFocus() async {
    await update(() => config.remove('focus'));
    await sound(false);
  }

  Future<void> sound(bool on) => _channel.invokeMethod(
      'sound', on ? focusUntil - DateTime.now().millisecondsSinceEpoch : 0);

  /// Awards XP once a focus session has run its full length.
  void claimFocus() {
    if (config['focus'] == null || focusing) return;
    final minutes = config['focus']['minutes'] as int;
    config.remove('focus');
    progress['sessions'] = sessions + 1;
    _addXp(minutes * 4);
    saveConfig();
    _saveProgress();
    sound(false);
    notifyListeners();
  }

  // ---------- Progress ----------
  int get xp => progress['xp'] ?? 0;
  int get sessions => progress['sessions'] ?? 0;
  int get quests => progress['quests'] ?? 0;
  void _addXp(int n) => progress['xp'] = xp + n;

  int get level {
    var l = 1;
    while (xp >= _xpFor(l + 1)) {
      l++;
    }
    return l;
  }

  int _xpFor(int level) => 125 * level * (level - 1);
  int get levelXp => xp - _xpFor(level);
  int get levelSize => _xpFor(level + 1) - _xpFor(level);
  String get title => ['Focus Rookie', 'Focus Explorer', 'Focus Ranger', 'Focus Master'][(level ~/ 5).clamp(0, 3)];

  /// true = goal met, false = missed, null = not tracked.
  bool? dayResult(DateTime d) => (progress['days'] as Map?)?[dayKey(d)];

  int get streak {
    var n = 0;
    final now = DateTime.now();
    while (dayResult(DateTime(now.year, now.month, now.day - n - 1)) == true) {
      n++;
    }
    return n;
  }

  void _score() {
    if (!usageAccess) return;
    final now = DateTime.now();
    final days = progress['days'] as Map;
    // Score finished days once, starting from the install date.
    for (var i = 0; i < 6; i++) {
      final key = dayKey(DateTime(now.year, now.month, now.day - (6 - i)));
      if (key.compareTo(progress['since']) < 0 || days.containsKey(key) || week[i] == 0) continue;
      days[key] = week[i] <= goalMs;
      if (days[key] == true) {
        progress['quests'] = quests + 1;
        _addXp(50);
      }
      if (i > 0 && week[i - 1] > 0 && week[i] <= week[i - 1] ~/ 2) progress['halved'] = true;
    }
    // +5 XP each time you backed out of opening an app.
    final today = dayKey(now);
    final counted = progress['resistedDay'] == today ? progress['resistedCount'] as int : 0;
    if (resisted > counted) _addXp((resisted - counted) * 5);
    progress['resistedDay'] = today;
    progress['resistedCount'] = resisted;
    final best = (progress['bestStreak'] ?? 0) as int;
    progress['bestStreak'] = streak > best ? streak : best;
    _saveProgress();
  }

  List<Achievement> get achievements => [
        Achievement('Focus Rookie', 'Complete your first focus session', sessions > 0),
        Achievement('7-Day Streak', 'Stay within your screen time goal for 7 days', (progress['bestStreak'] ?? 0) >= 7),
        Achievement('Screen Time Hero', "Cut a day's screen time by 50%", progress['halved'] == true),
        Achievement('Deep Worker', 'Complete 10 focus sessions', sessions >= 10),
        Achievement('Quest Hunter', 'Finish 18 daily quests', quests >= 18),
      ];

  Future<void> openSetting(String method) => _channel.invokeMethod(method);
}
