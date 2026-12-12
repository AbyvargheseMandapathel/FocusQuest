import 'package:flutter/material.dart';
import '../art.dart';
import '../theme.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Padding(
          padding: EdgeInsets.all(32),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Campfire(),
            SizedBox(height: 28),
            Text('FocusQuest', style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text('Focus today, level up tomorrow!', style: TextStyle(color: muted)),
            SizedBox(height: 32),
            SizedBox(width: 120, child: LinearProgressIndicator()),
          ]),
        ),
      );
}
