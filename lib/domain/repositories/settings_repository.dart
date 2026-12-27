import '../models/app_settings.dart';

/// アプリ設定の永続化リポジトリ契約。
abstract interface class SettingsRepository {
  Future<AppSettings> load();

  Future<void> save(AppSettings settings);
}
