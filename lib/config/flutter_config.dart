import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

class FlutterConfig {
  static void initialize() {
    // Configuration spécifique pour Flutter Web
    if (kIsWeb) {
      _configureWebChannels();
      _configureWebFonts();
    }
    
    // Configuration générale
    _configureChannelBuffers();
  }
  
  static void _configureWebChannels() {
    // Configuration pour éviter les erreurs de channel sur le web
    try {
      const channels = [
        'flutter/lifecycle',
        'flutter/platform',
        'flutter/textinput',
        'flutter/keyboard',
      ];
      
      for (String channel in channels) {
        ServicesBinding.instance.defaultBinaryMessenger.setMessageHandler(
          channel,
          (message) async => null,
        );
      }
    } catch (e) {
      debugPrint('Erreur configuration web channels: $e');
    }
  }
  
  static void _configureWebFonts() {
    // Précharger les polices ou utiliser des alternatives
    if (kIsWeb) {
      try {
        // Désactiver le chargement automatique de Roboto
        debugPrint('Configuration des polices pour Flutter Web');
      } catch (e) {
        debugPrint('Erreur configuration polices web: $e');
      }
    }
  }
  
  static void _configureChannelBuffers() {
    try {
      // Configuration des buffers pour tous les channels importants
      final binding = ServicesBinding.instance;
      
      // Temporairement absorber les messages des channels problématiques
      const problematicChannels = [
        'flutter/lifecycle',
        'flutter/platform_views',
        'flutter/textinput',
      ];
      
      for (String channel in problematicChannels) {
        binding.defaultBinaryMessenger.setMessageHandler(
          channel,
          _temporaryMessageHandler,
        );
      }
      
      // Restaurer les handlers après un délai
      Future.delayed(Duration(milliseconds: 100), () {
        for (String channel in problematicChannels) {
          binding.defaultBinaryMessenger.setMessageHandler(channel, null);
        }
      });
      
    } catch (e) {
      debugPrint('Erreur configuration channel buffers: $e');
    }
  }
  
  static Future<ByteData?> _temporaryMessageHandler(ByteData? message) async {
    // Handler temporaire qui absorbe les messages
    return null;
  }
  
  // Configuration du thème sans polices externes
  static ThemeData createWebSafeTheme(ThemeData baseTheme) {
    if (kIsWeb) {
      return baseTheme.copyWith(
        textTheme: baseTheme.textTheme.apply(
          fontFamily: 'system-ui',
        ),
        primaryTextTheme: baseTheme.primaryTextTheme.apply(
          fontFamily: 'system-ui',
        ),
      );
    }
    return baseTheme;
  }
}