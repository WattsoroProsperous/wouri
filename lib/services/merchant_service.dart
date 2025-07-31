import 'package:cash_management_app/models/data_model.dart';
import 'dart:math' as math;
import 'database_service.dart';

class MerchantSelectionService {
  static final MerchantSelectionService _instance = MerchantSelectionService._internal();
  factory MerchantSelectionService() => _instance;
  MerchantSelectionService._internal();

  final DatabaseService _databaseService = DatabaseService();

  // =====================================================
  // SÉLECTION INTELLIGENTE DE MARCHANDS
  // =====================================================

  Future<User?> findOptimalMerchant({
    required String userLocation,
    required double amount,
    required String requestType, // 'deposit' ou 'withdrawal'
    double? userLatitude,
    double? userLongitude,
  }) async {
    try {
      print('🔍 === RECHERCHE MARCHAND OPTIMAL ===');
      print('Location: $userLocation');
      print('Amount: ${amount.toStringAsFixed(0)} FCFA');
      print('Type: $requestType');
      print('GPS: ${userLatitude != null ? 'Oui' : 'Non'}');

      // NIVEAU 1: Recherche GPS si coordonnées disponibles
      if (userLatitude != null && userLongitude != null) {
        final gpsResult = await _searchByGPS(
          userLatitude, 
          userLongitude, 
          amount, 
          requestType
        );
        if (gpsResult != null) {
          gpsResult.selectionMethod = 'GPS';
          return gpsResult;
        }
      }

      // NIVEAU 2: Recherche par localisation
      final locationResult = await _searchByLocation(userLocation, amount, requestType);
      if (locationResult != null) {
        locationResult.selectionMethod = 'location';
        return locationResult;
      }

      // NIVEAU 3: Recherche globale
      final globalResult = await _searchGlobal(amount, requestType);
      if (globalResult != null) {
        globalResult.selectionMethod = 'global';
        return globalResult;
      }

      print('❌ Aucun marchand trouvé');
      return null;

    } catch (e) {
      print('❌ Erreur findOptimalMerchant: $e');
      return null;
    }
  }

  // =====================================================
  // RECHERCHE PAR GPS
  // =====================================================

  Future<User?> _searchByGPS(
    double userLat, 
    double userLon, 
    double amount, 
    String requestType
  ) async {
    try {
      print('📍 Recherche GPS...');

      // Essayer différents rayons
      for (double radius in [2.0, 5.0, 10.0, 25.0, 50.0]) {
        print('   🔍 Rayon: ${radius}km');

        final merchants = await _databaseService.getMerchantsNearLocation(
          '',
          radiusKm: radius,
          userLatitude: userLat,
          userLongitude: userLon,
        );

        if (merchants.isNotEmpty) {
          // Calculer les distances et scores
          for (var merchant in merchants) {
            merchant.distanceFromUser = _calculateDistance(
              userLat, userLon,
              merchant.latitude ?? 0, merchant.longitude ?? 0,
            );
            merchant.tempScore = _calculateMerchantScore(merchant, amount, requestType);
          }

          // Filtrer et trier
          final suitable = merchants
              .where((m) => _isMerchantSuitable(m, amount, requestType))
              .toList();

          if (suitable.isNotEmpty) {
            suitable.sort((a, b) => (b.tempScore ?? 0).compareTo(a.tempScore ?? 0));
            print('✅ Trouvé via GPS: ${suitable.first.name} (${suitable.first.distanceDescription})');
            return suitable.first;
          }
        }
      }

      print('❌ Aucun résultat GPS');
      return null;
    } catch (e) {
      print('❌ Erreur recherche GPS: $e');
      return null;
    }
  }

  // =====================================================
  // RECHERCHE PAR LOCALISATION
  // =====================================================

  Future<User?> _searchByLocation(String userLocation, double amount, String requestType) async {
    try {
      print('🏘️ Recherche par localisation: $userLocation');

      final merchants = await _databaseService.getMerchantsNearLocation(userLocation);

      if (merchants.isNotEmpty) {
        // Calculer les scores
        for (var merchant in merchants) {
          merchant.tempScore = _calculateLocationScore(merchant, userLocation, amount, requestType);
        }

        // Filtrer et trier
        final suitable = merchants
            .where((m) => _isMerchantSuitable(m, amount, requestType))
            .toList();

        if (suitable.isNotEmpty) {
          suitable.sort((a, b) => (b.tempScore ?? 0).compareTo(a.tempScore ?? 0));
          print('✅ Trouvé par localisation: ${suitable.first.name}');
          return suitable.first;
        }
      }

      print('❌ Aucun résultat par localisation');
      return null;
    } catch (e) {
      print('❌ Erreur recherche localisation: $e');
      return null;
    }
  }

  // =====================================================
  // RECHERCHE GLOBALE
  // =====================================================

  Future<User?> _searchGlobal(double amount, String requestType) async {
    try {
      print('🌍 Recherche globale...');

      final merchants = await _databaseService.getAllActiveMerchants();

      if (merchants.isNotEmpty) {
        // Calculer les scores
        for (var merchant in merchants) {
          merchant.tempScore = _calculateGlobalScore(merchant, amount, requestType);
        }

        // Filtrer et trier
        final suitable = merchants
            .where((m) => _isMerchantSuitable(m, amount, requestType))
            .toList();

        if (suitable.isNotEmpty) {
          suitable.sort((a, b) => (b.tempScore ?? 0).compareTo(a.tempScore ?? 0));
          print('✅ Trouvé globalement: ${suitable.first.name}');
          return suitable.first;
        }
      }

      print('❌ Aucun marchand global trouvé');
      return null;
    } catch (e) {
      print('❌ Erreur recherche globale: $e');
      return null;
    }
  }

  // =====================================================
  // CALCULS DE SCORES ET DISTANCES
  // =====================================================

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // Rayon de la Terre en km
    
    final double dLat = _degreesToRadians(lat2 - lat1);
    final double dLon = _degreesToRadians(lon2 - lon1);
    
    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degreesToRadians(lat1)) * math.cos(_degreesToRadians(lat2)) *
        math.sin(dLon / 2) * math.sin(dLon / 2);
    
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    
    return earthRadius * c;
  }

  double _degreesToRadians(double degrees) {
    return degrees * (math.pi / 180);
  }

  double _calculateMerchantScore(User merchant, double amount, String requestType) {
    double score = 0;

    // Score de distance (plus proche = mieux)
    if (merchant.distanceFromUser != null) {
      if (merchant.distanceFromUser! <= 1) score += 50;
      else if (merchant.distanceFromUser! <= 5) score += 40;
      else if (merchant.distanceFromUser! <= 10) score += 30;
      else if (merchant.distanceFromUser! <= 25) score += 20;
      else score += 10;
    }

    // Score de capacité financière
    score += _calculateCapacityScore(merchant, amount, requestType);

    // Score d'activité
    score += _calculateActivityScore(merchant);

    return score;
  }

  double _calculateLocationScore(User merchant, String userLocation, double amount, String requestType) {
    double score = 0;

    // Score de correspondance géographique
    final merchantLoc = merchant.location.toLowerCase();
    final userLoc = userLocation.toLowerCase();

    if (merchantLoc == userLoc) {
      score += 50; // Correspondance exacte
    } else if (merchantLoc.contains(userLoc) || userLoc.contains(merchantLoc)) {
      score += 35; // Correspondance partielle
    } else {
      // Mots communs
      final userWords = userLoc.split(RegExp(r'[\s,.-]+'));
      final merchantWords = merchantLoc.split(RegExp(r'[\s,.-]+'));
      int commonWords = 0;
      for (final uw in userWords) {
        for (final mw in merchantWords) {
          if (uw.length >= 3 && mw.length >= 3 && uw == mw) {
            commonWords++;
          }
        }
      }
      score += commonWords * 10;
    }

    // Score de capacité financière
    score += _calculateCapacityScore(merchant, amount, requestType);

    // Score d'activité
    score += _calculateActivityScore(merchant);

    return score;
  }

  double _calculateGlobalScore(User merchant, double amount, String requestType) {
    double score = 0;

    // Score de richesse (principal critère pour global)
    final balanceRatio = merchant.balance / amount;
    if (balanceRatio >= 50) score += 60;
    else if (balanceRatio >= 20) score += 50;
    else if (balanceRatio >= 10) score += 40;
    else if (balanceRatio >= 5) score += 30;
    else score += 20;

    // Score d'activité
    score += _calculateActivityScore(merchant);

    // Bonus pour les très gros marchands (stabilité)
    if (merchant.balance > 500000) score += 15;
    if (merchant.balance > 1000000) score += 10;

    return score;
  }

  double _calculateCapacityScore(User merchant, double amount, String requestType) {
    double score = 0;

    if (requestType == 'withdrawal') {
      final balanceRatio = merchant.balance / amount;
      if (balanceRatio >= 10) score += 30;
      else if (balanceRatio >= 5) score += 25;
      else if (balanceRatio >= 2) score += 20;
      else if (balanceRatio >= 1.1) score += 15;
      else score += 5;
    } else {
      // Pour les dépôts, moins critique
      if (merchant.balance >= amount * 0.2) score += 25;
      else score += 10;
    }

    return score;
  }

  double _calculateActivityScore(User merchant) {
    double score = 0;

    if (merchant.lastLoginAt != null) {
      final hoursSince = DateTime.now().difference(merchant.lastLoginAt!).inHours;
      if (hoursSince <= 1) score += 25;
      else if (hoursSince <= 6) score += 20;
      else if (hoursSince <= 24) score += 15;
      else if (hoursSince <= 72) score += 10;
      else score += 5;
    } else {
      score += 5; // Score par défaut
    }

    return score;
  }

  // =====================================================
  // VALIDATION DE LA CAPACITÉ DU MARCHAND
  // =====================================================

  bool _isMerchantSuitable(User merchant, double amount, String requestType) {
    // Vérifications de base
    if (!merchant.isTrustedCompany || !merchant.isActive) return false;

    // Vérifications spécifiques selon le type
    if (requestType == 'withdrawal') {
      return merchant.balance >= amount * 1.05; // 105% minimum pour sécurité
    } else if (requestType == 'deposit') {
      return merchant.balance >= amount * 0.15; // 15% minimum pour sécurité
    }

    return false;
  }
}