import 'package:flutter/foundation.dart';

import 'care_records.dart';
import 'urine_sensor_data.dart';

/// 泣いている理由の候補カテゴリ（4 種）。
enum CryReason {
  health(
    title: '体調・水分状態が気になる',
    shortLabel: '体調・水分',
    subtitle: '尿データ傾向や回数からの参考推定',
    careHint: '顔色・体温・機嫌の様子もあわせて確認してください。心配な場合は医療機関へご相談ください。',
    tieBreakPriority: 0,
  ),
  hungry(
    title: 'お腹が空いた',
    shortLabel: '空腹',
    subtitle: '前回のご飯からの経過時間',
    careHint: '前回のご飯から時間がたっています。授乳やミルクのタイミングを確認してみましょう。',
    tieBreakPriority: 1,
  ),
  diaper(
    title: 'おむつ替えが必要',
    shortLabel: 'おむつ不快',
    subtitle: '前回のおむつ替えからの経過時間',
    careHint: '濡れや汚れによる不快感かもしれません。おむつの中を確認してみましょう。',
    tieBreakPriority: 2,
  ),
  sleepyOrComfort(
    title: '眠い・甘えたい',
    shortLabel: '眠い・甘え',
    subtitle: 'その他の要因',
    careHint: 'お部屋を落ち着かせて、抱っこやトントンで安心できる環境をつくってみましょう。',
    tieBreakPriority: 3,
  );

  const CryReason({
    required this.title,
    required this.shortLabel,
    required this.subtitle,
    required this.careHint,
    required this.tieBreakPriority,
  });

  final String title;
  final String shortLabel;
  final String subtitle;
  final String careHint;

  /// 確率・端数同値時の優先順位（小さいほど優先）:
  /// `health > hungry > diaper > sleepyOrComfort`
  final int tieBreakPriority;
}

/// 将来の泣き声音声特徴量モデル用拡張スロット（今回スコープ外・UI 非表示）。
@immutable
class CryAudioFeatures {
  const CryAudioFeatures({
    this.featureVector = const [],
    this.capturedAtUtc,
  });

  final List<double> featureVector;
  final DateTime? capturedAtUtc;
}

/// 分析サービスへの入力パラメータ。
@immutable
class CryAnalysisInput {
  CryAnalysisInput({
    required this.urineSensor,
    required this.careRecords,
    required DateTime now,
    this.cryAudio,
  }) : now = now.toUtc();

  final UrineSensorSnapshot urineSensor;
  final CareRecords careRecords;
  final DateTime now;

  /// 将来の音声データ連携用スロット（今回は未使用）。
  final CryAudioFeatures? cryAudio;
}

/// 個別カテゴリの推定確率（整数 %）。
@immutable
class CryReasonProbability {
  const CryReasonProbability({
    required this.reason,
    required this.percentage,
  });

  final CryReason reason;
  final int percentage;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CryReasonProbability &&
        other.reason == reason &&
        other.percentage == percentage;
  }

  @override
  int get hashCode => Object.hash(reason, percentage);
}

/// 分析の信頼度区分。
enum AnalysisConfidence {
  normal,
  limitedData,
}

/// 分析結果（常に降順・合計 100% を保証）。
@immutable
class CryAnalysisResult {
  CryAnalysisResult({
    required List<CryReasonProbability> probabilities,
    required this.confidence,
    List<String> missingInputs = const [],
  })  : assert(probabilities.isNotEmpty, 'probabilities must not be empty'),
        probabilities = List.unmodifiable(probabilities),
        missingInputs = List.unmodifiable(missingInputs);

  final List<CryReasonProbability> probabilities;
  final AnalysisConfidence confidence;
  final List<String> missingInputs;

  CryReasonProbability get topReason => probabilities.first;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CryAnalysisResult &&
        other.confidence == confidence &&
        listEquals(other.probabilities, probabilities) &&
        listEquals(other.missingInputs, missingInputs);
  }

  @override
  int get hashCode => Object.hash(
        confidence,
        Object.hashAll(probabilities),
        Object.hashAll(missingInputs),
      );
}
