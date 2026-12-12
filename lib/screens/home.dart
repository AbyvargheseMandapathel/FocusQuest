import 'dart:math';
import 'package:flutter/material.dart';
import '../art.dart';
import '../data.dart';
import '../theme.dart';
import 'settings.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen(this.store, {super.key, required this.onTab});
  final Store store;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final used = store.todayMs, goal = store.goalMs;
    final before = store.yesterdaySoFar;
    final change = before > 0 ? ((used - before) * 100 / before).round() : null;
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    return RefreshIndicator(
      onRefresh: store.refresh,
      child: ListView(padding: const EdgeInsets.all(20), children: [
        Row(children: [
          const Avatar(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Hey ${store.config['name']} 👋', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const Text('Focus today, level up tomorrow!', style: TextStyle(color: muted, fontSize: 13)),
            ]),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(store))),
          ),
        ]),
        const SizedBox(height: 16),
        if (!store.usageAccess)
          _Setup('1. Allow usage access', 'Needed to measure screen time and app limits. Find FocusQuest in the list and turn it on.',
              () => store.openSetting('openUsageAccess')),
        if (!store.blockerOn) ...[
          _Setup(
              '2. Turn on the FocusQuest blocker',
              'Android Accessibility lets FocusQuest see which app you open, so it can ask you first and block it. It never reads screen content and nothing leaves your phone.',
              () => store.openSetting('openAccessibility')),
          TextButton(
            onPressed: () => store.openSetting('openAppInfo'),
            child: const Text('Says "Restricted setting"? Tap here → ⋮ menu → Allow restricted settings'),
          ),
        ],
        Panel(
          border: gold.withValues(alpha: .5),
          gradient: const LinearGradient(colors: [Color(0xFF2E2130), panel]),
          child: Column(children: [
            Row(children: [
              const Text('🔥', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 8),
              const Expanded(child: Text('Focus Streak', style: TextStyle(fontWeight: FontWeight.bold))),
              Text('${store.streak} days', style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              for (var i = 0; i < 7; i++)
                Column(children: [
                  Text(['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][i], style: const TextStyle(fontSize: 12, color: muted)),
                  const SizedBox(height: 6),
                  switch (store.dayResult(DateTime(monday.year, monday.month, monday.day + i))) {
                    true => const Icon(Icons.check_circle, color: green),
                    false => const Icon(Icons.cancel, color: Colors.redAccent),
                    null => const Icon(Icons.circle_outlined, color: muted),
                  },
                ]),
            ]),
          ]),
        ),
        const SizedBox(height: 8),
        Center(
          child: SizedBox.square(
            dimension: 230,
            child: CustomPaint(
              painter: _Ring(goal == 0 ? 0 : used / goal),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.phone_android, color: Theme.of(context).colorScheme.primary, size: 32),
                const Text('Screen Time', style: TextStyle(color: muted)),
                Text(duration(used), style: const TextStyle(fontSize: 38, fontWeight: FontWeight.bold)),
                if (change != null)
                  Text('${change <= 0 ? '↓' : '↑'} ${change.abs()}% ${change <= 0 ? 'less' : 'more'} than yesterday',
                      style: TextStyle(fontSize: 12, color: change <= 0 ? green : Colors.redAccent)),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          for (final (label, value) in [('Goal', goal), ('Used', used), ('Left', max(0, goal - used))]) ...[
            Expanded(
              child: Panel(
                child: Column(children: [
                  Text(label, style: const TextStyle(color: muted, fontSize: 12)),
                  Text(duration(value), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                ]),
              ),
            ),
            if (label != 'Left') const SizedBox(width: 10),
          ],
        ]),
        Panel(
          onTap: () => onTab(3),
          gradient: const LinearGradient(colors: [Color(0xFF2B2160), panel]),
          child: Row(children: [
            const Text('⛰️', style: TextStyle(fontSize: 44)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("Today's Quest", style: TextStyle(fontWeight: FontWeight.bold)),
                Text('Keep screen time under ${duration(goal)}', style: const TextStyle(fontSize: 13)),
                Text(used <= goal ? '+50 XP · on track' : 'Over goal — try again tomorrow',
                    style: TextStyle(color: used <= goal ? gold : Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
              ]),
            ),
            const Icon(Icons.chevron_right),
          ]),
        ),
      ]),
    );
  }
}

class _Setup extends StatelessWidget {
  const _Setup(this.title, this.detail, this.onTap);
  final String title, detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Panel(
        onTap: onTap,
        border: gold,
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: gold)),
              const SizedBox(height: 4),
              Text(detail, style: const TextStyle(fontSize: 13, color: muted)),
            ]),
          ),
          const Icon(Icons.chevron_right),
        ]),
      );
}

class _Ring extends CustomPainter {
  _Ring(this.fraction);
  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(10);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * pi, false, paint..color = line);
    if (fraction <= 0) return;
    paint.color = Colors.white;
    paint.shader = SweepGradient(
      colors: fraction > 1 ? const [Colors.redAccent, Colors.orange] : const [Color(0xFF5B7CFF), cyan],
      transform: const GradientRotation(-pi / 2 - .1),
    ).createShader(rect);
    canvas.drawArc(rect, -pi / 2, 2 * pi * min(fraction, 1), false, paint);
  }

  @override
  bool shouldRepaint(_Ring old) => old.fraction != fraction;
}
