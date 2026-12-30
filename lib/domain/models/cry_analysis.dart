import 'package:flutter/foundation.dart';

import 'care_records.dart';
import 'urine_sensor_data.dart';

/// 泣いている理由の候補カテゴリ（4 種）。
enum CryReason {
  health(
    title: '体調・水分状態が気になる',
    shortLabel: '体調・水分',
    subtitle: '尿データ傾向や回数からの参考推定',
    careHints: [
      '顔色・体温・機嫌もあわせて確認し、心配な時は医療機関へ。',
      'いつもと様子が違わないか観察し、気になる時は医療機関へご相談を。',
      '熱や機嫌、水分がとれているかを確認し、不安があれば医療機関へ。',
      '元気や呼吸、肌の色なども見て、心配な時は早めに医療機関へ。',
      '体調の変化がないか落ち着いて確認し、気になる症状は医療機関へ。',
    ],
    tieBreakPriority: 0,
  ),
  hungry(
    title: 'お腹が空いた',
    shortLabel: 'お腹が空いた',
    subtitle: '前回のご飯からの経過時間',
    careHints: [
      '前回のご飯から時間がたっています。授乳やミルクを確認してみましょう。',
      'そろそろお腹が空く頃かもしれません。授乳やミルクの時間をみてみましょう。',
      '口を動かす仕草があれば空腹のサインかも。授乳やミルクを試してみましょう。',
      '前回から間があいています。ミルクや授乳で落ち着くか確認してみましょう。',
      'お腹が空いて泣いている可能性があります。授乳やミルクを準備してみましょう。',
    ],
    tieBreakPriority: 1,
  ),
  diaper(
    title: 'おむつ替えが必要',
    shortLabel: 'おむつ替え',
    subtitle: '前回のおむつ替えからの経過時間',
    careHints: [
      '濡れや汚れで不快かもしれません。おむつの中を確認してみましょう。',
      'そろそろおむつ替えの頃かもしれません。濡れていないか見てみましょう。',
      'ムレや濡れが気になっているかも。おむつをそっと確認してみましょう。',
      'おむつが汚れていると不快になりやすいです。一度チェックしてみましょう。',
      '前回のおむつ替えから時間がたっています。替えてさっぱりさせてみましょう。',
    ],
    tieBreakPriority: 2,
  ),
  sleepyOrComfort(
    title: '眠い・甘えたい',
    shortLabel: '眠い・甘え',
    subtitle: 'その他の要因',
    careHints: [
      '抱っこやお部屋の環境を整えて、落ち着ける時間をつくってみましょう。',
      '少し眠かったり甘えたい気分かも。やさしく抱っこして様子を見ましょう。',
      '照明や音を少し落ち着かせて、トントンと安心させてあげましょう。',
      '安心したいタイミングかもしれません。抱っこや声かけで寄り添ってみましょう。',
      '疲れや眠気が出ているのかも。静かな環境でゆっくり落ち着かせてみましょう。',
    ],
    tieBreakPriority: 3,
  );

  const CryReason({
    required this.title,
    required this.shortLabel,
    required this.subtitle,
    required this.careHints,
    required this.tieBreakPriority,
  });

  final String title;
  final String shortLabel;
  final String subtitle;
  final List<String> careHints;

  /// 後方互換用ゲッター（先頭バリエーションを返す）。
  String get careHint => careHints.first;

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
