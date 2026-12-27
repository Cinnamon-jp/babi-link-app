import '../models/urine_sensor_data.dart';

/// 尿センサー読み取り専用リポジトリ契約（ISP 遵守）。
///
/// モック操作および `dispose()` は Data 層の `DemoSensorControl` へ分離する。
abstract interface class UrineSensorRepository {
  UrineSensorSnapshot get current;

  Stream<UrineSensorSnapshot> watchLatest();
}
