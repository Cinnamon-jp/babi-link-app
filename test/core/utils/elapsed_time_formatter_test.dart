import 'package:babi_link/core/utils/elapsed_time_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatElapsedTime', () {
    final now = DateTime.utc(2026, 12, 27, 12, 0, 0);

    test('returns 未記録 when recordedAt is null', () {
      expect(formatElapsedTime(null, now), '未記録');
    });

    test('returns たった今 for negative elapsed (clock rollback)', () {
      expect(
        formatElapsedTime(now.add(const Duration(seconds: 1)), now),
        'たった今',
      );
      expect(
        formatElapsedTime(now.add(const Duration(minutes: 10)), now),
        'たった今',
      );
    });

    test('returns たった今 for 0 to 59 seconds', () {
      expect(formatElapsedTime(now, now), 'たった今');
      expect(
        formatElapsedTime(now.subtract(const Duration(seconds: 59)), now),
        'たった今',
      );
    });

    test('returns ◯分前 for 1 to 59 minutes', () {
      expect(
        formatElapsedTime(now.subtract(const Duration(seconds: 60)), now),
        '1分前',
      );
      expect(
        formatElapsedTime(now.subtract(const Duration(minutes: 59, seconds: 59)), now),
        '59分前',
      );
    });

    test('omits minutes when 0 in 1h..23h59m range', () {
      expect(
        formatElapsedTime(now.subtract(const Duration(hours: 1)), now),
        '1時間前',
      );
      expect(
        formatElapsedTime(now.subtract(const Duration(hours: 1, minutes: 30)), now),
        '1時間30分前',
      );
      expect(
        formatElapsedTime(now.subtract(const Duration(hours: 23, minutes: 59)), now),
        '23時間59分前',
      );
    });

    test('omits hours when 0 for >= 24 hours', () {
      expect(
        formatElapsedTime(now.subtract(const Duration(hours: 24)), now),
        '1日前',
      );
      expect(
        formatElapsedTime(now.subtract(const Duration(hours: 25)), now),
        '1日1時間前',
      );
      expect(
        formatElapsedTime(now.subtract(const Duration(days: 3)), now),
        '3日前',
      );
      expect(
        formatElapsedTime(now.subtract(const Duration(days: 2, hours: 5)), now),
        '2日5時間前',
      );
    });
  });

  group('formatAbsoluteLocalTime', () {
    test('returns 未記録 when null', () {
      expect(formatAbsoluteLocalTime(null, DateTime(2026, 12, 27, 14, 20)), '未記録');
    });

    test('formats same day, yesterday, same year, and previous year', () {
      final nowLocal = DateTime(2026, 12, 27, 14, 20);
      expect(
        formatAbsoluteLocalTime(DateTime(2026, 12, 27, 9, 5), nowLocal),
        '今日 09:05',
      );
      expect(
        formatAbsoluteLocalTime(DateTime(2026, 12, 26, 23, 59), nowLocal),
        '昨日 23:59',
      );
      expect(
        formatAbsoluteLocalTime(DateTime(2026, 12, 20, 8, 12), nowLocal),
        '12月20日 08:12',
      );
      expect(
        formatAbsoluteLocalTime(DateTime(2025, 12, 31, 23, 45), nowLocal),
        '2025年12月31日 23:45',
      );
    });
  });
}
