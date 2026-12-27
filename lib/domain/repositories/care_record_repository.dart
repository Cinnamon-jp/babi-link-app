import '../models/care_records.dart';

/// お世話記録の永続化リポジトリ契約。
abstract interface class CareRecordRepository {
  /// 保存済み記録を読み込む。未保存（初回起動）の場合は `null` を返す。
  Future<CareRecords?> load();

  Future<void> save(CareRecords records);
}
