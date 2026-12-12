import 'package:flutter/material.dart';
import '../data.dart';
import '../theme.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen(this.store, {super.key});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final next = accentLevels.where((l) => l > store.level).firstOrNull;
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Header('Your Progress'),
      Panel(
        gradient: const LinearGradient(colors: [Color(0xFF3A2378), panel]),
        child: Row(children: [
          const Text('🏅', style: TextStyle(fontSize: 60)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Level ${store.level}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              Text(store.title),
              const SizedBox(height: 10),
              LinearProgressIndicator(value: store.levelXp / store.levelSize, minHeight: 9, borderRadius: BorderRadius.circular(8)),
              const SizedBox(height: 4),
              Text('${store.levelXp} / ${store.levelSize} XP', style: const TextStyle(fontSize: 12)),
            ]),
          ),
        ]),
      ),
      Row(children: [
        for (final (icon, value, label) in [('🔥', store.streak, 'Day Streak'), ('🏆', store.quests, 'Quests'), ('⭐', store.xp, 'Total XP')]) ...[
          Expanded(
            child: Panel(
              child: Column(children: [
                Text(icon, style: const TextStyle(fontSize: 22)),
                Text('$value', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(label, style: const TextStyle(color: muted, fontSize: 12)),
              ]),
            ),
          ),
          if (label != 'Total XP') const SizedBox(width: 10),
        ],
      ]),
      const Text('Achievements', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      for (final a in store.achievements)
        Panel(
          child: Row(children: [
            Icon(Icons.hexagon, color: a.done ? gold : line, size: 40),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(a.detail, style: const TextStyle(color: muted, fontSize: 12)),
              ]),
            ),
            Icon(a.done ? Icons.check_circle : Icons.circle_outlined, color: a.done ? green : muted),
          ]),
        ),
      Panel(
        gradient: const LinearGradient(colors: [Color(0xFF4A2458), panel]),
        child: Row(children: [
          const Text('🎁', style: TextStyle(fontSize: 40)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(next == null ? 'All themes unlocked. Pick one in Settings.' : 'Hit Level $next to unlock a new theme!'),
          ),
        ]),
      ),
    ]);
  }
}
