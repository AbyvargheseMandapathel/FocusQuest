import 'package:flutter/material.dart';
import '../data.dart';
import '../theme.dart';

class BlockScreen extends StatefulWidget {
  const BlockScreen(this.store, {super.key});
  final Store store;
  @override
  State<BlockScreen> createState() => _BlockScreenState();
}

class _BlockScreenState extends State<BlockScreen> {
  bool categories = false;
  Store get store => widget.store;

  @override
  Widget build(BuildContext context) {
    final chosen = store.apps.where((a) => store.rule(a.pkg) != null).toList();
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Header('App Blocker'),
      SegmentedButton<bool>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(selectedBackgroundColor: Theme.of(context).colorScheme.primary),
        segments: const [
          ButtonSegment(value: false, label: Text('Block Apps')),
          ButtonSegment(value: true, label: Text('Block Categories')),
        ],
        selected: {categories},
        onSelectionChanged: (s) => setState(() => categories = s.first),
      ),
      const SizedBox(height: 18),
      if (store.apps.isEmpty) const Center(child: CircularProgressIndicator()),
      if (categories)
        ..._categories()
      else ...[
        if (store.apps.isNotEmpty && chosen.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('No apps yet. Add the ones that eat your time.', textAlign: TextAlign.center, style: TextStyle(color: muted)),
          ),
        for (final app in chosen) _tile(app),
        const SizedBox(height: 8),
        BigButton(label: 'Block More Apps', icon: Icons.add, onPressed: _pick),
      ],
    ]);
  }

  Widget _tile(AppInfo app) {
    final limit = store.limitOf(app.pkg);
    return Panel(
      padding: const EdgeInsets.all(12),
      onTap: () => _limit(app),
      child: Row(children: [
        Image.memory(app.icon, width: 44, height: 44, gaplessPlayback: true),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(app.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(limit == 0 ? 'Blocked' : 'Limit: $limit min/day · used ${duration(store.usage[app.pkg] ?? 0)}',
                style: const TextStyle(color: muted, fontSize: 12)),
          ]),
        ),
        Switch(value: store.isBlocking(app.pkg), onChanged: (v) => store.setRule(app.pkg, enabled: v)),
      ]),
    );
  }

  List<Widget> _categories() {
    final groups = <String, List<AppInfo>>{};
    for (final app in store.apps) {
      groups.putIfAbsent(app.category, () => []).add(app);
    }
    return [
      for (final e in groups.entries.where((e) => e.key != 'Other'))
        Panel(
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.key, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(e.value.map((a) => a.name).join(', '),
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 12)),
              ]),
            ),
            Switch(
              value: e.value.every((a) => store.isBlocking(a.pkg)),
              onChanged: (v) => store.update(() {
                for (final a in e.value) {
                  store.config['apps'][a.pkg] = <String, dynamic>{'enabled': v, 'limit': store.limitOf(a.pkg)};
                }
              }),
            ),
          ]),
        ),
    ];
  }

  Future<void> _limit(AppInfo app) async {
    var limit = store.limitOf(app.pkg).toDouble();
    await showModalBottomSheet(
      context: context,
      backgroundColor: panel,
      builder: (context) => StatefulBuilder(
        builder: (context, set) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(app.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(limit == 0 ? 'Always blocked' : '${limit.round()} min per day'),
              Slider(value: limit, max: 240, divisions: 48, onChanged: (v) => set(() => limit = v)),
              BigButton(
                label: 'Save',
                icon: Icons.check,
                onPressed: () {
                  store.setRule(app.pkg, enabled: true, limit: limit.round());
                  Navigator.pop(context);
                },
              ),
              TextButton(
                onPressed: () {
                  store.update(() => (store.config['apps'] as Map).remove(app.pkg));
                  Navigator.pop(context);
                },
                child: const Text('Remove from list'),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Future<void> _pick() async {
    var query = '';
    final app = await showModalBottomSheet<AppInfo>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: panel,
      builder: (context) => StatefulBuilder(builder: (context, set) {
        final list = store.apps
            .where((a) => store.rule(a.pkg) == null && a.name.toLowerCase().contains(query.toLowerCase()))
            .toList();
        return Column(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search apps'),
              onChanged: (v) => set(() => query = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (context, i) => ListTile(
                leading: Image.memory(list[i].icon, width: 38),
                title: Text(list[i].name),
                onTap: () => Navigator.pop(context, list[i]),
              ),
            ),
          ),
        ]);
      }),
    );
    if (app == null || !mounted) return;
    await store.setRule(app.pkg, enabled: true);
    await _limit(app);
  }
}
