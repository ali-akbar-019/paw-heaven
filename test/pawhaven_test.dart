import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pawhaven/data.dart';

Pet byName(String n) => demoPets.firstWhere((p) => p.name == n);

void main() {
  test('a large outdoor dog is blocked for apartment living', () {
    expect(match(byName('Bruno'), Answers()).blockers, contains('Not suited to apartments'));
  });

  test('unknown child compatibility is never treated as safe', () {
    expect(match(byName('Pari'), Answers()..kids = true).blockers, contains('Not yet assessed with children'));
  });

  test('scores stay between 0 and 100', () {
    for (final p in demoPets) {
      expect(match(p, Answers()).score, inInclusiveRange(0, 100));
    }
  });

  group('adoption rules', () {
    late Store s;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      s = Store();
      await s.load();
    });

    test('status moves in order and completion makes the pet unavailable', () {
      s.apply('1', 'reason');
      for (final next in ['Under review', 'Shortlisted', 'Approved', 'Completed']) {
        expect(s.nextStatus('1'), next);
        s.setStatus('1', next);
      }
      expect(s.nextStatus('1'), isNull);
      expect(s.available(s.pet('1')), isFalse);
    });

    test('two visits cannot share a time', () {
      expect(s.book('1', 'slot'), isTrue);
      expect(s.book('2', 'slot'), isFalse);
    });

    test('a second application does not replace the first', () {
      s.apply('2', 'first');
      s.apply('2', 'second');
      expect(s.applied['2'], 'first');
    });
  });
}
