import 'dart:async';
import 'package:flutter/material.dart';
import '../art.dart';
import '../data.dart';
import '../theme.dart';

class FocusScreen extends StatefulWidget {
  const FocusScreen(this.store, {super.key});
  final Store store;
  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  int minutes = 25;
  bool block = true, essentials = true, fire = false;
  late final Timer timer;
  Store get store => widget.store;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      store.claimFocus();
      if (mounted && store.focusing) setState(() {});
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final running = store.focusing;
    final seconds = running ? ((store.focusUntil - DateTime.now().millisecondsSinceEpoch) / 1000).ceil() : minutes * 60;
    final primary = Theme.of(context).colorScheme.primary;
    String two(int n) => n.toString().padLeft(2, '0');
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Header('Focus Mode'),
      const Campfire(),
      const SizedBox(height: 18),
      const Text('Focus Session', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      Text('${two(seconds ~/ 60)}:${two(seconds % 60)}',
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 62, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      if (!running)
        Row(children: [
          for (final m in [15, 25, 50])
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: m == minutes ? primary : panel, padding: const EdgeInsets.all(14)),
                  onPressed: () => setState(() => minutes = m),
                  child: Text('${m}m'),
                ),
              ),
            ),
        ]),
      const SizedBox(height: 14),
      BigButton(
        label: running ? 'Give Up (no XP)' : 'Start Focus',
        icon: running ? Icons.stop : Icons.play_arrow,
        onPressed: () async {
          running ? await store.stopFocus() : await store.startFocus(minutes, block, essentials, fire);
          if (mounted) setState(() {});
        },
      ),
      const SizedBox(height: 14),
      Row(children: [
        _option(Icons.block, Colors.deepOrange, 'Block Apps\nDuring Focus', block, running ? null : () => setState(() => block = !block)),
        const SizedBox(width: 10),
        _option(Icons.phone_android, green, 'Allow Other\nApps', essentials, running ? null : () => setState(() => essentials = !essentials)),
        const SizedBox(width: 10),
        _option(Icons.music_note, primary, 'Play Fire\nSounds', fire, () {
          setState(() => fire = !fire);
          if (running) store.sound(fire);
        }),
      ]),
      if (block && !store.blockerOn)
        const Text('Turn on the blocker from Home, or apps will not be blocked.', textAlign: TextAlign.center, style: TextStyle(color: gold)),
    ]);
  }

  Widget _option(IconData icon, Color color, String label, bool on, VoidCallback? onTap) => Expanded(
        child: Panel(
          onTap: onTap,
          border: on ? color : null,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
          child: Column(children: [
            Icon(icon, color: on ? color : muted, size: 30),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: on ? Colors.white : muted)),
          ]),
        ),
      );
}
