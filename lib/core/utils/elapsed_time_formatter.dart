/// 経過時間および絶対ローカル時刻の日本語フォーマットユーティリティ。
///
/// 境界仕様（計画書 §3.3）:
/// - `recordedAt == null` -> `未記録`
/// - `elapsed < 0` または `0〜59秒` -> `たった今`
/// - `1〜59分` -> `◯分前`
/// - `1時間0分〜23時間59分`（0分のときは分省略） -> `◯時間前` / `◯時間◯分前`
/// - `24時間0分以上`（0時間のときは時間省略） -> `◯日前` / `◯日◯時間前`
String formatElapsedTime(DateTime? recordedAt, DateTime now) {
  if (recordedAt == null) {
    return '未記録';
  }
  final elapsed = now.toUtc().difference(recordedAt.toUtc());
  if (elapsed.isNegative || elapsed.inSeconds < 60) {
    return 'たった今';
  }
  if (elapsed.inMinutes < 60) {
    return '${elapsed.inMinutes}分前';
  }
  if (elapsed.inHours < 24) {
    final hours = elapsed.inHours;
    final minutes = elapsed.inMinutes % 60;
    if (minutes == 0) {
      return '$hours時間前';
    }
    return '$hours時間$minutes分前';
  }
  final days = elapsed.inDays;
  final hours = elapsed.inHours % 24;
  if (hours == 0) {
    return '$days日前';
  }
  return '$days日$hours時間前';
}

/// 編集ダイアログおよび記録直後 SnackBar 用の絶対ローカル時刻フォーマット。
///
/// 例: `今日 14:20`、`昨日 23:05`、`12月20日 09:15`、`2025年12月31日 23:59`
String formatAbsoluteLocalTime(DateTime? recordedAt, DateTime now) {
  if (recordedAt == null) {
    return '未記録';
  }
  final localRecorded = recordedAt.toLocal();
  final localNow = now.toLocal();
  final recordedDay = DateTime(
    localRecorded.year,
    localRecorded.month,
    localRecorded.day,
  );
  final today = DateTime(localNow.year, localNow.month, localNow.day);
  final dayDiff = today.difference(recordedDay).inDays;

  final hh = localRecorded.hour.toString().padLeft(2, '0');
  final mm = localRecorded.minute.toString().padLeft(2, '0');
  final timeText = '$hh:$mm';

  if (dayDiff == 0) {
    return '今日 $timeText';
  }
  if (dayDiff == 1) {
    return '昨日 $timeText';
  }
  if (localRecorded.year == localNow.year) {
    return '${localRecorded.month}月${localRecorded.day}日 $timeText';
  }
  return '${localRecorded.year}年${localRecorded.month}月${localRecorded.day}日 $timeText';
}
