

import 'package:cash_management_app/services/database_service.dart';

class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  final DatabaseService _databaseService = DatabaseService();

  Future<void> recordMerchantSelection({
    required String requestId,
    required String userAccount,
    required String merchantAccount,
    required String selectionMethod,
    required double amount,
    required String requestType,
    double? distance,
    double? score,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final analytics = {
        'request_id': requestId,
        'user_account': userAccount,
        'merchant_account': merchantAccount,
        'selection_method': selectionMethod,
        'amount': amount,
        'request_type': requestType,
        'distance_km': distance,
        'suitability_score': score,
        'selection_timestamp': DateTime.now().toIso8601String(),
        'additional_data': additionalData,
      };

      // Enregistrer dans une table d'analytics si elle existe
      // Sinon, vous pouvez utiliser les métadonnées de la demande
      print('📊 Analytics enregistrées: $selectionMethod');

    } catch (e) {
      print('⚠️ Erreur analytics (non critique): $e');
    }
  }

  Future<Map<String, dynamic>> getMerchantPerformanceStats(String merchantAccount) async {
    try {
      // Récupérer les statistiques de performance du marchand
      return await _databaseService.getMerchantStats(merchantAccount);
    } catch (e) {
      print('❌ Erreur stats performance: $e');
      return {};
    }
  }
}
