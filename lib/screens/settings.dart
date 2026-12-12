import 'package:flutter/material.dart';
import '../data.dart';
import '../theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen(this.store, {super.key});
  final Store store;

  Widget _slider(String label, String key, int min, int max, int step, String Function(int) show) {
    final value = (store.config[key] as int).clamp(min, max);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$label: ${show(value)}', style: const TextStyle(fontWeight: FontWeight.bold)),
        Slider(
          value: value.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: (max - min) ~/ step,
          onChanged: (v) => store.update(() => store.config[key] = v.round()),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings'), backgroundColor: bg),
        body: ListenableBuilder(
          listenable: store,
          builder: (context, _) => ListView(padding: const EdgeInsets.all(20), children: [
            TextFormField(
              initialValue: store.config['name'],
              decoration: const InputDecoration(labelText: 'Your name', border: OutlineInputBorder()),
              onChanged: (v) => store.update(() => store.config['name'] = v.trim()),
            ),
            const SizedBox(height: 16),
            _slider('Daily screen time goal', 'goalMin', 30, 480, 15, (v) => duration(v * 60000)),
            _slider('Emergency pass length', 'emergencyMin', 1, 30, 1, (v) => '$v min'),
            _slider('Emergency passes per day', 'emergencyPerDay', 0, 10, 1, (v) => '$v'),
            const Text('Theme', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(children: [
              for (var i = 0; i < accents.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: GestureDetector(
                    onTap: store.level >= accentLevels[i] ? () => store.update(() => store.config['accent'] = i) : null,
                    child: Column(children: [
                      CircleAvatar(
                        backgroundColor: accents[i],
                        child: store.level < accentLevels[i]
                            ? const Icon(Icons.lock, size: 18)
                            : (store.config['accent'] ?? 0) == i
                                ? const Icon(Icons.check)
                                : null,
                      ),
                      Text('Lv ${accentLevels[i]}', style: const TextStyle(color: muted, fontSize: 12)),
                    ]),
                  ),
                ),
            ]),
            const SizedBox(height: 24),
            const Text(
              'FocusQuest by AbyvargheseMandapathel\n'
              'github.com/AbyvargheseMandapathel/FocusQuest\n'
              'Free software under GPL-3.0-or-later. No warranty.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ]),
        ),
      );
}
