// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/constants/analysis_thresholds.dart';
import '../../core/utils/elapsed_time_formatter.dart';
import '../controllers/dashboard_controller.dart';

/// `showDatePicker` の `initialDate` を `[firstDate, lastDate]` の日付範囲へクランプする。
///
/// 48 時間超の既存記録を編集した際の `AssertionError` を防ぐため、
/// ダイアログとユニットテストの双方から利用できるように公開する。
DateTime clampPickerInitialDate({
  required DateTime candidate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  final dayOnly = DateTime(candidate.year, candidate.month, candidate.day);
  final minDay = DateTime(firstDate.year, firstDate.month, firstDate.day);
  final maxDay = DateTime(lastDate.year, lastDate.month, lastDate.day);
  if (dayOnly.isBefore(minDay)) return minDay;
  if (dayOnly.isAfter(maxDay)) return maxDay;
  return dayOnly;
}

/// おむつ替え編集ダイアログを表示する。
Future<void> showDiaperEditDialog({
  required BuildContext context,
  required DashboardController controller,
  required void Function(String message) onFeedback,
}) async {
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => _DiaperEditDialog(
      controller: controller,
      onFeedback: onFeedback,
    ),
  );
}

/// ご飯編集ダイアログを表示する。
Future<void> showFeedingEditDialog({
  required BuildContext context,
  required DashboardController controller,
  required void Function(String message) onFeedback,
}) async {
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => _FeedingEditDialog(
      controller: controller,
      onFeedback: onFeedback,
    ),
  );
}

class _DiaperEditDialog extends StatefulWidget {
  const _DiaperEditDialog({
    required this.controller,
    required this.onFeedback,
  });

  final DashboardController controller;
  final void Function(String message) onFeedback;

  @override
  State<_DiaperEditDialog> createState() => _DiaperEditDialogState();
}

class _DiaperEditDialogState extends State<_DiaperEditDialog> {
  String? _validationError;

  Future<void> _pickAndSave() async {
    final nowLocal = widget.controller.nowUtc.toLocal();
    final minAllowedLocal =
        nowLocal.subtract(AnalysisThresholds.diaperRetentionWindow);
    final firstDate = DateTime(
      minAllowedLocal.year,
      minAllowedLocal.month,
      minAllowedLocal.day,
    );
    final lastDate = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    final currentLatestLocal =
        widget.controller.careRecords.latestDiaperAtUtc?.toLocal() ?? nowLocal;
    final initialDate = clampPickerInitialDate(
      candidate: currentLatestLocal,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'おむつ替えの日付を選択（過去48時間以内）',
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(currentLatestLocal),
      helpText: 'おむつ替えの時刻を選択',
    );
    if (pickedTime == null || !mounted) return;

    final selectedLocal = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    final outcome = await widget.controller.editLatestDiaper(selectedLocal);
    if (!mounted) return;

    if (!outcome.succeeded) {
      setState(() {
        _validationError = outcome.errorMessage ?? '時刻を確認してください。';
      });
      return;
    }

    Navigator.of(context).pop();
    final label = formatAbsoluteLocalTime(
      outcome.recordedAtUtc,
      widget.controller.nowUtc,
    );
    if (outcome.latestSwapped) {
      final newLatestLabel = formatAbsoluteLocalTime(
        widget.controller.careRecords.latestDiaperAtUtc,
        widget.controller.nowUtc,
      );
      widget.onFeedback(
        '時刻を更新しました（並び替え後の最新: $newLatestLabel）',
      );
    } else {
      widget.onFeedback('おむつ替え時刻を $label に更新しました');
    }
  }

  Future<void> _removeLatest() async {
    await widget.controller.removeLatestDiaper();
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onFeedback('直近1件のおむつ記録を取り消しました');
  }

  Future<void> _confirmAndResetAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (confirmContext) => AlertDialog(
        title: const Text('おむつ記録をすべてリセット'),
        content: const Text(
          '保存されているおむつ替え履歴をすべて削除します。よろしいですか？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(confirmContext).pop(false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            key: const Key('confirm_reset_diapers_button'),
            onPressed: () => Navigator.of(confirmContext).pop(true),
            child: const Text('リセットする'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await widget.controller.resetAllDiapers();
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onFeedback('おむつ記録をすべてリセットしました');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final records = widget.controller.careRecords;
    final latestText = formatAbsoluteLocalTime(
      records.latestDiaperAtUtc,
      widget.controller.nowUtc,
    );
    final hasHistory = records.diaperHistoryCount > 0;
    final count24h = widget.controller.diaperCountLast24Hours;

    return AlertDialog(
      title: const Text('おむつ替えの編集'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '最新の記録: $latestText',
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '直近24時間: $count24h回（保持履歴: ${records.diaperHistoryCount}件）',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '修正できる範囲は過去48時間以内〜現在時刻です。',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (_validationError != null) ...[
              const SizedBox(height: 10),
              Text(
                _validationError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('diaper_pick_time_button'),
              onPressed: _pickAndSave,
              icon: const Icon(Icons.schedule_rounded),
              label: Text(hasHistory ? '最新時刻を修正' : '時刻を指定して記録'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('diaper_remove_latest_button'),
              onPressed: hasHistory ? _removeLatest : null,
              icon: const Icon(Icons.undo_rounded),
              label: const Text('直近 1 件を取り消す'),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              key: const Key('diaper_reset_all_button'),
              onPressed: hasHistory ? _confirmAndResetAll : null,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('おむつ記録をすべてリセット'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('閉じる'),
        ),
      ],
    );
  }
}

class _FeedingEditDialog extends StatefulWidget {
  const _FeedingEditDialog({
    required this.controller,
    required this.onFeedback,
  });

  final DashboardController controller;
  final void Function(String message) onFeedback;

  @override
  State<_FeedingEditDialog> createState() => _FeedingEditDialogState();
}

class _FeedingEditDialogState extends State<_FeedingEditDialog> {
  String? _validationError;

  Future<void> _pickAndSave() async {
    final nowLocal = widget.controller.nowUtc.toLocal();
    final firstDate = DateTime(
      nowLocal.year,
      nowLocal.month,
      nowLocal.day,
    ).subtract(const Duration(days: 365));
    final lastDate = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    final currentLocal =
        widget.controller.careRecords.lastFeedingAtUtc?.toLocal() ?? nowLocal;
    final initialDate = clampPickerInitialDate(
      candidate: currentLocal,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: '前回のご飯の日付を選択',
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(currentLocal),
      helpText: '前回のご飯の時刻を選択',
    );
    if (pickedTime == null || !mounted) return;

    final selectedLocal = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    final outcome = await widget.controller.editLastFeeding(selectedLocal);
    if (!mounted) return;
    if (!outcome.succeeded) {
      setState(() {
        _validationError = outcome.errorMessage ?? '時刻を確認してください。';
      });
      return;
    }

    Navigator.of(context).pop();
    final label = formatAbsoluteLocalTime(
      outcome.recordedAtUtc,
      widget.controller.nowUtc,
    );
    widget.onFeedback('前回のご飯時刻を $label に更新しました');
  }

  Future<void> _confirmAndReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (confirmContext) => AlertDialog(
        title: const Text('ご飯の記録をリセット'),
        content: const Text('前回のご飯時刻を削除します。よろしいですか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(confirmContext).pop(false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            key: const Key('confirm_reset_feeding_button'),
            onPressed: () => Navigator.of(confirmContext).pop(true),
            child: const Text('リセットする'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await widget.controller.resetFeeding();
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onFeedback('ご飯の記録をリセットしました');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lastFeeding = widget.controller.careRecords.lastFeedingAtUtc;
    final latestText = formatAbsoluteLocalTime(
      lastFeeding,
      widget.controller.nowUtc,
    );
    final hasRecord = lastFeeding != null;

    return AlertDialog(
      title: const Text('前回のご飯の編集'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '前回の記録: $latestText',
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '未来の時刻は指定できません。',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (_validationError != null) ...[
              const SizedBox(height: 10),
              Text(
                _validationError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('feeding_pick_time_button'),
              onPressed: _pickAndSave,
              icon: const Icon(Icons.schedule_rounded),
              label: Text(hasRecord ? '時刻を修正' : '時刻を指定して記録'),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              key: const Key('feeding_reset_button'),
              onPressed: hasRecord ? _confirmAndReset : null,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('ご飯の記録をリセット'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('閉じる'),
        ),
      ],
    );
  }
}
