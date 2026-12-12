// Renders the README images from the real widgets, using made-up apps and data.
// Run: flutter test tool/screenshots_test.dart --update-goldens
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_quest/art.dart';
import 'package:focus_quest/data.dart';
import 'package:focus_quest/main.dart';
import 'package:focus_quest/theme.dart';

Future<void> font(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final file = File(path);
    if (file.existsSync()) loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();
}

Future<Uint8List> letterIcon(String letter, Color color) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 96, 96), const Radius.circular(24)), Paint()..color = color);
  final text = TextPainter(
    text: TextSpan(text: letter, style: const TextStyle(fontFamily: 'Roboto', fontSize: 52, color: Colors.white)),
    textDirection: TextDirection.ltr,
  )..layout();
  text.paint(canvas, Offset(48 - text.width / 2, 48 - text.height / 2));
  final image = await recorder.endRecording().toImage(96, 96);
  return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

class Logo extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(size.width * .22)), Paint()..color = const Color(0xFF2A1F6B));
    canvas.scale(size.width / 108);
    Path path(List<double> p) => Path()..addPolygon([for (var i = 0; i < p.length; i += 2) Offset(p[i], p[i + 1])], true);
    canvas.drawPath(path([54, 28, 66, 46, 72, 42, 76, 60, 68, 74, 40, 74, 32, 60, 38, 44, 44, 50]), Paint()..color = const Color(0xFFFF6A1F));
    canvas.drawPath(path([54, 46, 64, 62, 60, 74, 48, 74, 44, 62]), Paint()..color = gold);
    canvas.drawRect(const Rect.fromLTRB(34, 76, 74, 82), Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(Logo old) => false;
}

void main() {
  testWidgets('README images', (tester) async {
    final flutter = Platform.environment['FLUTTER_ROOT']!;
    final fonts = '$flutter/bin/cache/artifacts/material_fonts';
    final apps = <Map<String, Object>>[];
    await tester.runAsync(() async {
      await font('Roboto', ['$fonts/Roboto-Regular.ttf', '$fonts/Roboto-Medium.ttf', '$fonts/Roboto-Bold.ttf']);
      await font('MaterialIcons', ['$fonts/MaterialIcons-Regular.otf']);
      await font('Emoji', ['C:/Windows/Fonts/seguiemj.ttf']);
      for (final (name, color, category) in const [
        ('Photo Feed', Color(0xFFD6408A), 'Social'),
        ('Video Tube', Color(0xFFE0453A), 'Video'),
        ('Chat Rooms', Color(0xFF5865F2), 'Social'),
        ('Block Puzzle', Color(0xFF1F9D63), 'Games'),
      ]) {
        apps.add({'pkg': name, 'name': name, 'category': category, 'icon': await letterIcon(name[0], color)});
      }
    });

    const minute = 60000;
    final now = DateTime.now();
    final days = {for (var i = 1; i <= 6; i++) dayKey(DateTime(now.year, now.month, now.day - i)): true};
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('focusquest'), (call) async {
      switch (call.method) {
        case 'load':
          return {
            'config': jsonEncode({
              'name': 'Sam',
              'apps': {
                'Photo Feed': {'enabled': true, 'limit': 30},
                'Video Tube': {'enabled': true, 'limit': 45},
                'Chat Rooms': {'enabled': true, 'limit': 15},
                'Block Puzzle': {'enabled': false, 'limit': 0},
              },
            }),
            'progress': jsonEncode({'xp': 2450, 'sessions': 12, 'quests': 18, 'days': days, 'since': '2000-01-01', 'bestStreak': 7}),
          };
        case 'stats':
          return {
            'usage': {'Photo Feed': 22 * minute, 'Video Tube': 41 * minute, 'Chat Rooms': 9 * minute, 'other': 66 * minute},
            'week': [for (final m in [172, 160, 150, 175, 140, 165, 138]) m * minute],
            'yesterdaySoFar': 238 * minute, 'usageAccess': true, 'blockerOn': true,
            'resisted': 9, 'opened': 6, 'emergencies': 1,
          };
        case 'apps':
          return apps;
        default:
          return null;
      }
    });

    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    Future<void> shot(String name) async {
      await settle();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('../docs/images/$name.png'));
    }

    await tester.pumpWidget(const FocusQuest());
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../docs/images/splash.png'));
    await tester.pump(const Duration(seconds: 2));
    await shot('home');
    for (final (label, file) in [('Block', 'block'), ('Focus', 'focus'), ('Stats', 'stats'), ('Rewards', 'rewards')]) {
      await tester.tap(find.widgetWithText(NavigationDestination, label));
      await shot(file);
    }

    tester.view.devicePixelRatio = 1;
    Widget frame(Widget child) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(brightness: Brightness.dark, fontFamily: 'Roboto'),
          home: Material(color: bg, child: child),
        );

    tester.view.physicalSize = const Size(512, 512);
    await tester.pumpWidget(frame(CustomPaint(painter: Logo(), size: const Size(512, 512))));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../docs/images/icon.png'));

    tester.view.physicalSize = const Size(1280, 640);
    await tester.pumpWidget(frame(Padding(
      padding: const EdgeInsets.all(64),
      child: Row(children: [
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            CustomPaint(painter: Logo(), size: const Size(110, 110)),
            const SizedBox(height: 24),
            const Text('FocusQuest', style: TextStyle(fontSize: 72, fontWeight: FontWeight.bold)),
            const Text('Do you really need that app right now?', style: TextStyle(fontSize: 26, color: muted)),
            const SizedBox(height: 16),
            const Text('Open-source app blocker for Android', style: TextStyle(fontSize: 22, color: gold)),
          ]),
        ),
        const SizedBox(width: 40),
        const SizedBox(width: 560, child: Campfire()),
      ]),
    )));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../docs/images/banner.png'));
  });
}
