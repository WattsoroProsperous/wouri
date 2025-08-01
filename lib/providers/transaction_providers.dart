import 'dart:async';

import 'package:cash_management_app/models/data_model.dart';
import 'package:flutter/foundation.dart';

import '../services/database_service.dart';



class TransactionsProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  List<Transaction> _transactions = [];
  bool _isLoading = false;
  bool _isWatching = false;
  String? _errorMessage;
  StreamSubscription? _subscription;
  String? _currentAccountNumber;

  List<Transaction> get transactions => _transactions;
  bool get isLoading => _isLoading;
  bool get isWatching => _isWatching;
  String? get errorMessage => _errorMessage;
  bool _isDisposed = false;

  // ⭐ MODIFICATION : loadTransactions avec protection
  Future<void> loadTransactions(String accountNumber) async {
    if (_isDisposed) return; // 🛡️ Protection critique
    
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final transactions = await _databaseService.getTransactionsForUser(accountNumber);
      
      if (!_isDisposed) {
        _transactions = transactions;
        print('Chargé ${_transactions.length} transactions pour $accountNumber');
      }
    } catch (e) {
      if (!_isDisposed) {
        _errorMessage = 'Erreur chargement transactions: ${e.toString()}';
        print('Erreur loadTransactions: $e');
      }
    }

    if (!_isDisposed) {
      _isLoading = false;
      notifyListeners();
    }
  }

 // ⭐ MODIFICATION : startWatching avec protection
  void startWatching(String accountNumber) {
    if (_isDisposed) return; // 🛡️ Protection critique
    
    _currentAccountNumber = accountNumber;
    
    // ⭐ AMÉLIORATION : Arrêter proprement l'ancien watcher
    stopWatching();
    
    _isWatching = true;
    _errorMessage = null;
    if (!_isDisposed) notifyListeners();

    print('Démarrage du stream transactions pour: $accountNumber');

    _subscription = _databaseService.watchTransactions(accountNumber).listen(
      (transactions) {
        if (_isDisposed) return; // 🛡️ Protection dans le callback
        
        print('Reçu ${transactions.length} transactions via stream');
        _transactions = transactions;
        notifyListeners();
      },
      onError: (error) {
        if (_isDisposed) return; // 🛡️ Protection dans l'erreur
        
        _errorMessage = 'Erreur temps réel: ${error.toString()}';
        print('Erreur stream transactions: $error');
        notifyListeners();
        
        // Tentative de reconnexion avec protection
        Future.delayed(Duration(seconds: 5), () {
          if (_isWatching && !_isDisposed && _currentAccountNumber != null) {
            print('Tentative de reconnexion du stream transactions...');
            startWatching(_currentAccountNumber!);
          }
        });
      },
    );
  }

  // ⭐ NOUVELLE MÉTHODE CRITIQUE : stopWatching propre
  void stopWatching() {
    print('🛑 Arrêt du watcher Transactions');
    
    _subscription?.cancel();
    _subscription = null;
    _isWatching = false;
    
    // Ne pas réinitialiser le compte si on veut permettre la reconnexion
    // _currentAccountNumber = null;
    
    if (!_isDisposed) notifyListeners();
  }

  // ⭐ MODIFICATION : restartWatching avec protection
  void restartWatching() {
    if (_isDisposed) return; // 🛡️ Protection
    
    if (_currentAccountNumber != null) {
      print('Redémarrage du stream transactions...');
      startWatching(_currentAccountNumber!);
    }
  }

  void clearError() {
    if (_isDisposed) return; // 🛡️ Protection
    _errorMessage = null;
    notifyListeners();
  }

  @override
 void dispose() {
    print('🧹 Nettoyage du TransactionsProvider...');
    
    // ⭐ CRITIQUE : Marquer comme disposé EN PREMIER
    _isDisposed = true;
    
    // Arrêter le watcher
    stopWatching();
    
    // Nettoyer les références
    _transactions.clear();
    _currentAccountNumber = null;
    _errorMessage = null;
    
    super.dispose();
    print('✅ TransactionsProvider nettoyé');
  }
}
