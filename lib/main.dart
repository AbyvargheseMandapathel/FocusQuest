import 'package:flutter/material.dart';
import 'data.dart';
import 'screens/block.dart';
import 'screens/focus.dart';
import 'screens/home.dart';
import 'screens/rewards.dart';
import 'screens/splash.dart';
import 'screens/stats.dart';
import 'theme.dart';

void main() => runApp(const FocusQuest());

class FocusQuest extends StatefulWidget {
  const FocusQuest({super.key});
  @override
  State<FocusQuest> createState() => _FocusQuestState();
}

class _FocusQuestState extends State<FocusQuest> with WidgetsBindingObserver {
  final store = Store();
  int tab = 0;
  bool splashDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    store.init();
    // Long enough to be seen, so it does not just flash past.
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => splashDone = true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && store.ready) store.refresh();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final accent = accents[store.ready ? (store.config['accent'] ?? 0) as int : 0];
          return MaterialApp(
            title: 'FocusQuest',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: Brightness.dark,
              fontFamilyFallback: const ['Emoji'],
              scaffoldBackgroundColor: bg,
              colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark)
                  .copyWith(primary: accent, onPrimary: Colors.white, surface: bg),
              switchTheme: SwitchThemeData(
                thumbColor: const WidgetStatePropertyAll(Colors.white),
                trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? accent : line),
              ),
            ),
            home: !store.ready || !splashDone
                ? const SplashScreen()
                : Scaffold(
                    body: SafeArea(
                      child: IndexedStack(index: tab, children: [
                        HomeScreen(store, onTab: (i) => setState(() => tab = i)),
                        BlockScreen(store),
                        FocusScreen(store),
                        StatsScreen(store),
                        RewardsScreen(store),
                      ]),
                    ),
                    bottomNavigationBar: NavigationBar(
                      backgroundColor: bg,
                      indicatorColor: accent.withValues(alpha: .25),
                      selectedIndex: tab,
                      onDestinationSelected: (i) {
                        setState(() => tab = i);
                        store.refresh();
                      },
                      destinations: const [
                        NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
                        NavigationDestination(icon: Icon(Icons.block), label: 'Block'),
                        NavigationDestination(icon: Icon(Icons.timer_outlined), label: 'Focus'),
                        NavigationDestination(icon: Icon(Icons.bar_chart_rounded), label: 'Stats'),
                        NavigationDestination(icon: Icon(Icons.star_outline_rounded), label: 'Rewards'),
                      ],
                    ),
                  ),
          );
        },
      );
}
