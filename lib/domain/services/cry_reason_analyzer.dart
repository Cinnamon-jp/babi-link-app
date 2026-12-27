import '../models/cry_analysis.dart';

/// 泣いている理由を推定する非同期分析サービス契約。
abstract interface class CryReasonAnalyzer {
  Future<CryAnalysisResult> analyze(CryAnalysisInput input);
}
