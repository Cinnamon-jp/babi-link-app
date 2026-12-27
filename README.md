# BabiLink

**BabiLink** は、おむつの尿センサーデータ（尿素量・pH）、泣き声の音声データ、およびお世話記録（おむつ替え・ご飯）の **5 つの要素** を入力として、**赤ちゃんが泣いている理由を分析・提示する** プロジェクトです。

本リポジトリ（`babi-link-app`）では、Flutter 製 Android アプリケーション（パッケージ名: `jp.cinnamon.babi_link`）を開発しています。

> **免責事項**: 本アプリの表示は参考目安（仮ルールベース分析・デモ値）であり、医療判断・診断を行うものではありません。心配な症状がある場合は医療機関へご相談ください。

---

## 入力 5 要素と現在のスコープ

| # | 入力要素 | 現在のスコープ | 備考 |
| --- | --- | --- | --- |
| 1 | **尿の尿素量（割合）** | 対象（仮仕様） | 小数 1 桁（`%`）＋目安ゲージ＋状態ラベル。単位・レンジは将来仕様確定時に `analysis_thresholds.dart` で差し替え可能 |
| 2 | **尿の pH** | 対象（仮仕様） | 小数 1 桁＋目安ゲージ＋状態ラベル |
| 3 | **泣き声の音声データ** | 今後対応（UI 非表示） | データ形式未確定のため、ドメイン層の拡張枠（`CryAnalysisInput.cryAudio`）のみ確保 |
| 4 | **おむつ替え（前回時刻・直近 24 時間回数）** | 対象 | メインカードは経過時間＋直近 24 時間回数を表示。ワンタップ記録・編集・直近 1 件取消・全リセット対応 |
| 5 | **前回のご飯の時間** | 対象 | メインカードは経過時間のみ表示。ワンタップ記録・編集・リセット対応（ご飯の「量」は対象外） |

### 旧 README（3 要素）からの主な変更点

- 従来の「3 要素（尿の pH・尿素濃度 / 泣き声 / ミルクの時間・量）」を、設計上の「5 要素」に整理しました。
- 尿素量（`%`）は現時点で**仮の単位・レンジ**として定数化しています（`lib/core/constants/analysis_thresholds.dart`）。
- 前回のご飯の「量」は今回のスコープ外としました。
- 泣き声の音声データは今回対象外（UI 非表示）とし、拡張スロットのみ用意しています。

---

## システム全体図

```mermaid
flowchart TD
    UI["Presentation 層<br/>DashboardPage / HeroCard / 4要素カード / クイック記録バー / 編集ダイアログ / デモシート"]
    TCTRL["ThemeController (ThemeMode 3択)"]
    CTRL["DashboardController (Stream購読・分境界タイマー・世代番号・Undo)"]

    UI --> TCTRL
    UI --> CTRL

    TCTRL --> SR["SettingsRepository (抽象)"]
    CTRL --> UR["UrineSensorRepository (読み取り専用・Stream)"]
    CTRL --> CR["CareRecordRepository (抽象)"]
    CTRL --> AN["CryReasonAnalyzer (非同期抽象)"]
    CTRL --> CLK["Clock (時刻DI)"]

    SR -.-> SSR["SharedPreferencesSettingsRepository"]
    UR -.-> MUR["MockUrineSensorRepository (DemoSensorControl / 永続化 / dispose)"]
    CR -.-> SCR["SharedPreferencesCareRecordRepository (JSON + schemaVersion + UTC)"]
    AN -.-> RAN["RuleBasedCryReasonAnalyzer (最大剰余法 / Hamilton法)"]
```

---

## 実装済み UI 機能

- **泣いている理由の可能性（ヒーローカード）**: 4 カテゴリ（空腹・おむつ不快・体調／水分傾向・眠い／甘えたい）を最大剰余法（合計 100%）で降順表示。データ不足時は参考表示バナーを提示。
- **尿センサーセクション**: 尿素量（`%`）と尿 pH の目安ゲージ（色覚多様性配慮の境界マーカー付き）および状態ラベル（`低め` / `目安範囲内` / `高め（要確認）`、pH は `低め（要確認）` / `目安範囲内` / `高め（要確認）`）。未接続・エラー・6 時間超の鮮度切れを明示。
- **お世話記録セクション**: 前回のおむつ替え（経過時間＋直近 24 時間回数）と前回のご飯（経過時間）。メインカードは経過時間のみ、編集ダイアログと記録後 SnackBar は絶対ローカル時刻を表示。
- **クイック記録バー**: 通常画面高（`>= 480dp`）は下部固定、低画面高（`< 480dp`）はスクロール内へフォールバック。カテゴリ別 2 秒デバウンス・処理中ロック・操作トークン付き Undo（次の変更操作で失効）を実装。
- **編集ダイアログ**: おむつ時刻は過去 48 時間以内〜現在時刻のみ許可（`showDatePicker` の `initialDate` を範囲内へクランプ）。直近 1 件取消と全リセット（確認ダイアログ付き）を分離。
- **デモ用調整ボトムシート**: プリセットシナリオ 4 種（上書き確認ダイアログ付き）、センサー接続切替、尿素量・pH スライダー（`enableDemoControls` フラグで将来無効化可能）。
- **テーマ・ローカライズ・アクセシビリティ**: 日本語ロケール（`ja_JP`）、`ThemeMode` 3 択（システム連動 / ライト / ダーク）、WCAG AA 準拠の低輝度ダークパステル、最小タップ領域 `48×48dp`、`TextScaler.linear(2.0)` 対応。
- **常設免責注記フッター & サンプル識別チップ**: 初回起動シード中およびプリセット適用後は「サンプルデータ表示中」チップを表示し、末尾に免責注記を常設。

---

## ディレクトリ構成

```text
babi-link-app/
├── dart_test.yaml
├── pubspec.yaml
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── core/
│   │   ├── constants/analysis_thresholds.dart
│   │   ├── theme/app_theme.dart
│   │   └── utils/{clock,elapsed_time_formatter}.dart
│   ├── domain/
│   │   ├── models/{urine_sensor_data,care_records,cry_analysis,app_settings}.dart
│   │   ├── repositories/{urine_sensor_repository,care_record_repository,settings_repository}.dart
│   │   └── services/cry_reason_analyzer.dart
│   ├── data/
│   │   ├── demo/demo_preset.dart
│   │   ├── repositories/{mock_urine_sensor_repository,shared_preferences_care_record_repository,shared_preferences_settings_repository}.dart
│   │   └── services/rule_based_cry_reason_analyzer.dart
│   └── presentation/
│       ├── controllers/{theme_controller,dashboard_controller}.dart
│       ├── pages/dashboard_page.dart
│       └── widgets/{cry_reason_hero_card,urine_sensor_section,care_records_section,quick_record_bar,record_edit_dialog,demo_control_sheet}.dart
└── test/
    ├── core/utils/elapsed_time_formatter_test.dart
    ├── domain/models/care_records_test.dart
    ├── data/services/rule_based_cry_reason_analyzer_test.dart
    ├── data/repositories/shared_preferences_repositories_test.dart
    └── presentation/pages/{dashboard_page_test,dashboard_golden_test}.dart
```

---

## 開発環境・ビルド・検証手順

### 要求 SDK 構成

- **Flutter**: `3.50.0` (`stable`) / **Dart**: `3.14.0`
- **OpenJDK**: `21` (`JAVA_HOME`)
- **Android SDK** (`ANDROID_HOME`): `platforms;android-36`, `build-tools;36.0.0`, `ndk;28.2.13676358`, `cmake;3.22.1`
- **主な依存関係**: `shared_preferences`（レガシー API `SharedPreferences.getInstance()`）、SDK 同梱 `flutter_localizations`

クリーン環境で不足 SDK コンポーネントを導入する場合:

```bash
sdkmanager "platforms;android-36" "build-tools;36.0.0" "ndk;28.2.13676358" "cmake;3.22.1"
```

### 静的解析・テスト・APK ビルド

```bash
# 静的解析
flutter analyze

# 通常テスト（dart_test.yaml の設定により golden タグは自動スキップ）
flutter test

# ゴールデンテスト（Linux 環境＋日本語 .ttf フォント & MaterialIcons-Regular.otf）
flutter test --tags golden --run-skipped --update-goldens

# Android デバッグ APK ビルド
flutter build apk --debug
```

> **注意（`dart_test.yaml` の `golden` タグ運用）**:
> Dart の `test_core` ではトップレベル `exclude_tags` が CLI の `--tags` と和集合になるため、`dart_test.yaml` では `tags: { golden: { skip: "Run with --tags golden --run-skipped" } }` を使用しています。ゴールデン生成・比較時は `--tags golden --run-skipped` を付けて実行してください。

### APK パッケージ・マニフェスト確認（動的パス解決）

```bash
APKANALYZER="${ANDROID_HOME}/cmdline-tools/latest/bin/apkanalyzer"
AAPT2="$(ls -d "${ANDROID_HOME}"/build-tools/*/aapt2 | sort -V | tail -n 1)"
"$APKANALYZER" apk summary build/app/outputs/flutter-apk/app-debug.apk
"$AAPT2" dump badging build/app/outputs/flutter-apk/app-debug.apk | head -n 5
```
