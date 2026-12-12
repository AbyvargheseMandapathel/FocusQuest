import 'package:flutter_test/flutter_test.dart';
import 'package:focus_quest/data.dart';

void main() {
  test('levels and durations', () {
    final store = Store();
    expect(store.level, 1);
    store.progress = {'xp': 250};
    expect(store.level, 2);
    expect(store.levelXp, 0);
    expect(duration(138 * 60000), '2h 18m');
  });
}
