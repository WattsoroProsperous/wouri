import 'dart:async';
import 'package:cash_management_app/models/data_model.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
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

  Future<void> loadTransactions(String accountNumber) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _transactions = await _databaseService.getTransactionsForUser(accountNumber);
      print('Chargé ${_transactions.length} transactions pour $accountNumber');
    } catch (e) {
      _errorMessage = 'Erreur chargement transactions: ${e.toString()}';
      print('Erreur loadTransactions: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  void startWatching(String accountNumber) {
    _currentAccountNumber = accountNumber;
    
    _subscription?.cancel();
    _isWatching = true;
    _errorMessage = null;
    notifyListeners();

    print('Démarrage du stream transactions pour: $accountNumber');

    _subscription = _databaseService.watchTransactions(accountNumber).listen(
      (transactions) {
        print('Reçu ${transactions.length} transactions via stream');
        _transactions = transactions;
        notifyListeners();
      },
      onError: (error) {
        _errorMessage = 'Erreur temps réel: ${error.toString()}';
        print('Erreur stream transactions: $error');
        notifyListeners();
        
        // Tentative de reconnexion après 5 secondes
        Future.delayed(Duration(seconds: 5), () {
          if (_isWatching && _currentAccountNumber != null) {
            print('Tentative de reconnexion du stream transactions...');
            startWatching(_currentAccountNumber!);
          }
        });
      },
    );
  }

  void stopWatching() {
    _subscription?.cancel();
    _subscription = null;
    _isWatching = false;
    _currentAccountNumber = null;
    notifyListeners();
  }

  void restartWatching() {
    if (_currentAccountNumber != null) {
      print('Redémarrage du stream transactions...');
      startWatching(_currentAccountNumber!);
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    print('Disposition du TransactionsProvider');
    _subscription?.cancel();
    super.dispose();
  }
}
