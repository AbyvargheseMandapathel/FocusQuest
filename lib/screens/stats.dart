import 'dart:math';
import 'package:flutter/material.dart';
import '../data.dart';
import '../theme.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen(this.store, {super.key});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final peak = max(1, store.week.reduce(max));
    final now = DateTime.now();
    final top = store.usage.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final names = {for (final a in store.apps) a.pkg: a};
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Header('Stats'),
      Panel(
        child: SizedBox(
          height: 180,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  FittedBox(child: Text(duration(store.week[i]), style: const TextStyle(fontSize: 10, color: muted))),
                  const SizedBox(height: 4),
                  Container(
                    height: 130 * store.week[i] / peak,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: store.week[i] <= store.goalMs ? Theme.of(context).colorScheme.primary : Colors.redAccent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('MTWTFSS'[DateTime(now.year, now.month, now.day - (6 - i)).weekday - 1], style: const TextStyle(fontSize: 12)),
                ]),
              ),
          ]),
        ),
      ),
      Row(children: [
        for (final (label, value) in [('Said no', store.resisted), ('Said yes', store.opened), ('Emergencies', store.emergencies)])
          Expanded(
            child: Panel(
              child: Column(children: [
                Text('$value', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                Text(label, style: const TextStyle(color: muted, fontSize: 12)),
              ]),
            ),
          ),
      ]),
      const Text('Today by app', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      for (final e in top.where((e) => e.value >= 60000).take(10))
        Panel(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            names[e.key] != null ? Image.memory(names[e.key]!.icon, width: 34) : const Icon(Icons.apps, size: 34),
            const SizedBox(width: 12),
            Expanded(child: Text(names[e.key]?.name ?? e.key, overflow: TextOverflow.ellipsis)),
            Text(duration(e.value), style: const TextStyle(fontWeight: FontWeight.bold)),
          ]),
        ),
    ]);
  }
}
