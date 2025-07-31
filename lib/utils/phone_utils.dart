// =====================================================
// PHONE UTILS - SUPPORT SOUS-RÉGION OUEST AFRICAINE
// =====================================================

import 'package:cash_management_app/models/data_model.dart';
import 'package:flutter/material.dart';

class PhoneUtils {
  
  // Codes pays de la CEDEAO avec leurs informations
  static const Map<String, CountryPhoneInfo> _westAfricanCountries = {
    '+225': CountryPhoneInfo(
      code: '+225',
      countryName: 'Côte d\'Ivoire',
      flag: '🇨🇮',
      minLength: 8,
      maxLength: 10,
      example: '01 23 45 67 89',
    ),
    '+221': CountryPhoneInfo(
      code: '+221',
      countryName: 'Sénégal',
      flag: '🇸🇳',
      minLength: 9,
      maxLength: 9,
      example: '70 123 45 67',
    ),
    '+223': CountryPhoneInfo(
      code: '+223',
      countryName: 'Mali',
      flag: '🇲🇱',
      minLength: 8,
      maxLength: 8,
      example: '12 34 56 78',
    ),
    '+226': CountryPhoneInfo(
      code: '+226',
      countryName: 'Burkina Faso',
      flag: '🇧🇫',
      minLength: 8,
      maxLength: 8,
      example: '12 34 56 78',
    ),
    '+227': CountryPhoneInfo(
      code: '+227',
      countryName: 'Niger',
      flag: '🇳🇪',
      minLength: 8,
      maxLength: 8,
      example: '12 34 56 78',
    ),
    '+224': CountryPhoneInfo(
      code: '+224',
      countryName: 'Guinée',
      flag: '🇬🇳',
      minLength: 8,
      maxLength: 9,
      example: '123 45 67 89',
    ),
    '+229': CountryPhoneInfo(
      code: '+229',
      countryName: 'Bénin',
      flag: '🇧🇯',
      minLength: 8,
      maxLength: 8,
      example: '12 34 56 78',
    ),
    '+228': CountryPhoneInfo(
      code: '+228',
      countryName: 'Togo',
      flag: '🇹🇬',
      minLength: 8,
      maxLength: 8,
      example: '12 34 56 78',
    ),
    '+233': CountryPhoneInfo(
      code: '+233',
      countryName: 'Ghana',
      flag: '🇬🇭',
      minLength: 9,
      maxLength: 9,
      example: '12 345 6789',
    ),
    '+234': CountryPhoneInfo(
      code: '+234',
      countryName: 'Nigeria',
      flag: '🇳🇬',
      minLength: 8,
      maxLength: 10,
      example: '123 456 7890',
    ),
    '+231': CountryPhoneInfo(
      code: '+231',
      countryName: 'Liberia',
      flag: '🇱🇷',
      minLength: 7,
      maxLength: 8,
      example: '123 4567',
    ),
    '+232': CountryPhoneInfo(
      code: '+232',
      countryName: 'Sierra Leone',
      flag: '🇸🇱',
      minLength: 8,
      maxLength: 8,
      example: '12 34 56 78',
    ),
    '+220': CountryPhoneInfo(
      code: '+220',
      countryName: 'Gambie',
      flag: '🇬🇲',
      minLength: 7,
      maxLength: 7,
      example: '123 4567',
    ),
    '+245': CountryPhoneInfo(
      code: '+245',
      countryName: 'Guinée-Bissau',
      flag: '🇬🇼',
      minLength: 7,
      maxLength: 7,
      example: '123 4567',
    ),
    '+238': CountryPhoneInfo(
      code: '+238',
      countryName: 'Cap-Vert',
      flag: '🇨🇻',
      minLength: 7,
      maxLength: 7,
      example: '123 4567',
    ),
  };

  /// Normalise un numéro de téléphone au format international
  static String normalizePhoneNumber(String phone, {String defaultCountryCode = '+225'}) {
    if (phone.isEmpty) return '';
    
    // Nettoyer le numéro (enlever espaces, tirets, etc.)
    String cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    
    // Vérifier s'il commence déjà par un code pays valide
    for (String code in _westAfricanCountries.keys) {
      if (cleaned.startsWith(code)) {
        return cleaned;
      }
    }
    
    // Si le numéro commence par 0, remplacer par le code par défaut
    if (cleaned.startsWith('0')) {
      cleaned = '$defaultCountryCode${cleaned.substring(1)}';
    }
    
    // Si le numéro ne commence pas par +, ajouter le code par défaut
    if (!cleaned.startsWith('+')) {
      cleaned = '$defaultCountryCode$cleaned';
    }
    
    return cleaned;
  }
  
  /// Valide un numéro de téléphone de la sous-région
  static bool isValidWestAfricanPhone(String phone) {
    final normalized = normalizePhoneNumber(phone);
    
    for (final entry in _westAfricanCountries.entries) {
      final code = entry.key;
      final info = entry.value;
      
      if (normalized.startsWith(code)) {
        final localNumber = normalized.substring(code.length);
        final length = localNumber.length;
        
        // Vérifier que ce sont tous des chiffres
        if (!RegExp(r'^[0-9]+$').hasMatch(localNumber)) {
          return false;
        }
        
        // Vérifier la longueur
        return length >= info.minLength && length <= info.maxLength;
      }
    }
    
    return false;
  }
  
  /// Détecte le pays d'un numéro de téléphone
  static CountryPhoneInfo? detectCountry(String phone) {
    final normalized = normalizePhoneNumber(phone);
    
    for (final entry in _westAfricanCountries.entries) {
      if (normalized.startsWith(entry.key)) {
        return entry.value;
      }
    }
    
    return null;
  }
  
  /// Formate un numéro de téléphone pour l'affichage
  static String formatPhoneForDisplay(String phone) {
    final normalized = normalizePhoneNumber(phone);
    final country = detectCountry(normalized);
    
    if (country == null) return phone;
    
    final localNumber = normalized.substring(country.code.length);
    
    switch (country.code) {
      case '+225': // Côte d'Ivoire
        if (localNumber.length >= 8) {
          return '${localNumber.substring(0, 2)} ${localNumber.substring(2, 4)} ${localNumber.substring(4, 6)} ${localNumber.substring(6)}';
        }
        break;
        
      case '+221': // Sénégal
        if (localNumber.length == 9) {
          return '${localNumber.substring(0, 2)} ${localNumber.substring(2, 5)} ${localNumber.substring(5, 7)} ${localNumber.substring(7)}';
        }
        break;
        
      case '+223': // Mali
      case '+226': // Burkina Faso
      case '+227': // Niger
      case '+229': // Bénin
      case '+228': // Togo
      case '+232': // Sierra Leone
        if (localNumber.length == 8) {
          return '${localNumber.substring(0, 2)} ${localNumber.substring(2, 4)} ${localNumber.substring(4, 6)} ${localNumber.substring(6)}';
        }
        break;
        
      case '+224': // Guinée
        if (localNumber.length >= 8) {
          return '${localNumber.substring(0, 3)} ${localNumber.substring(3, 5)} ${localNumber.substring(5, 7)} ${localNumber.substring(7)}';
        }
        break;
        
      case '+233': // Ghana
        if (localNumber.length == 9) {
          return '${localNumber.substring(0, 2)} ${localNumber.substring(2, 5)} ${localNumber.substring(5)}';
        }
        break;
        
      case '+234': // Nigeria
        if (localNumber.length >= 8) {
          return '${localNumber.substring(0, 3)} ${localNumber.substring(3, 6)} ${localNumber.substring(6)}';
        }
        break;
        
      case '+231': // Liberia
      case '+220': // Gambie
      case '+245': // Guinée-Bissau
      case '+238': // Cap-Vert
        if (localNumber.length >= 7) {
          return '${localNumber.substring(0, 3)} ${localNumber.substring(3)}';
        }
        break;
    }
    
    return localNumber;
  }
  
  /// Retourne le numéro local (sans code pays)
  static String getLocalNumber(String phone) {
    final normalized = normalizePhoneNumber(phone);
    final country = detectCountry(normalized);
    
    if (country != null) {
      return normalized.substring(country.code.length);
    }
    
    return phone;
  }
  
  /// Vérifie si deux numéros de téléphone sont identiques
  static bool arePhoneNumbersEqual(String phone1, String phone2) {
    return normalizePhoneNumber(phone1) == normalizePhoneNumber(phone2);
  }
  
  /// Obtient la liste des pays supportés
  static List<CountryPhoneInfo> getSupportedCountries() {
    return _westAfricanCountries.values.toList();
  }
  
  /// Valide un numéro selon un pays spécifique
  static bool isValidForCountry(String phone, String countryCode) {
    final info = _westAfricanCountries[countryCode];
    if (info == null) return false;
    
    final normalized = normalizePhoneNumber(phone, defaultCountryCode: countryCode);
    
    if (!normalized.startsWith(countryCode)) return false;
    
    final localNumber = normalized.substring(countryCode.length);
    final length = localNumber.length;
    
    return RegExp(r'^[0-9]+$').hasMatch(localNumber) &&
           length >= info.minLength && 
           length <= info.maxLength;
  }
  
  /// Génère un exemple de numéro pour un pays
  static String getExampleNumber(String countryCode) {
    final info = _westAfricanCountries[countryCode];
    return info?.example ?? '';
  }
  
  /// Retourne les suggestions de format pour la saisie
  static String getFormatHint(String countryCode) {
    final info = _westAfricanCountries[countryCode];
    if (info == null) return '';
    
    if (info.minLength == info.maxLength) {
      return 'Format: ${info.example} (${info.minLength} chiffres)';
    } else {
      return 'Format: ${info.example} (${info.minLength}-${info.maxLength} chiffres)';
    }
  }

  static String? extractCountryCode(String phone) {
  if (phone.isEmpty) return null;
  
  // Nettoyer le numéro (enlever espaces, tirets, etc.)
  String cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
  
  // Vérifier s'il commence par un code pays valide
  for (String code in _westAfricanCountries.keys) {
    if (cleaned.startsWith(code)) {
      return code;
    }
  }
  
  return null;
}
}

// =====================================================
// MODÈLE POUR LES INFORMATIONS PAYS
// =====================================================

class CountryPhoneInfo {
  final String code;
  final String countryName;
  final String flag;
  final int minLength;
  final int maxLength;
  final String example;

  const CountryPhoneInfo({
    required this.code,
    required this.countryName,
    required this.flag,
    required this.minLength,
    required this.maxLength,
    required this.example,
  });

  String get displayName => '$flag $countryName ($code)';
  
  bool get hasVariableLength => minLength != maxLength;
  
  String get lengthDescription {
    if (hasVariableLength) {
      return '$minLength-$maxLength chiffres';
    } else {
      return '$minLength chiffres';
    }
  }
}

// =====================================================
// EXTENSIONS POUR LE MODÈLE USER
// =====================================================

extension UserPhoneExtensionsWestAfrica on User {
  
  /// Vérifie si le numéro de téléphone est valide pour la sous-région
  bool get hasValidWestAfricanPhone => PhoneUtils.isValidWestAfricanPhone(phone);
  
  /// Retourne les informations du pays du numéro
  CountryPhoneInfo? get phoneCountryInfo => PhoneUtils.detectCountry(phone);
  
  /// Retourne le nom du pays du numéro
  String get phoneCountryName => phoneCountryInfo?.countryName ?? 'Inconnu';
  
  /// Retourne le drapeau du pays
  String get phoneCountryFlag => phoneCountryInfo?.flag ?? '🌍';
  
  /// Affiche le numéro avec le drapeau du pays
  String get displayPhoneWithFlag {
    final country = phoneCountryInfo;
    if (country != null) {
      return '${country.flag} ${PhoneUtils.formatPhoneForDisplay(phone)}';
    }
    return PhoneUtils.formatPhoneForDisplay(phone);
  }
}

// =====================================================
// VALIDATEUR MIS À JOUR POUR LA SOUS-RÉGION
// =====================================================

class UserValidatorWestAfrica {
  
  /// Valide les données d'inscription pour la sous-région
  static UserValidation validateSignUpData({
    required String phone,
    required String password,
    required String name,
    required String location,
    String? email,
    String? countryCode,
  }) {
    final errors = <String>[];
    final fieldErrors = <String, String>{};
    
    // Validation du téléphone
    if (phone.isEmpty) {
      errors.add('Le numéro de téléphone est obligatoire');
      fieldErrors['phone'] = 'Champ obligatoire';
    } else {
      // Si un code pays spécifique est demandé, valider pour ce pays
      if (countryCode != null && countryCode.isNotEmpty) {
        if (!PhoneUtils.isValidForCountry(phone, countryCode)) {
          final hint = PhoneUtils.getFormatHint(countryCode);
          errors.add('Format de numéro invalide pour ce pays');
          fieldErrors['phone'] = hint.isNotEmpty ? hint : 'Format invalide';
        }
      } else {
        // Sinon, valider pour toute la sous-région
        if (!PhoneUtils.isValidWestAfricanPhone(phone)) {
          errors.add('Format de numéro de téléphone invalide pour la sous-région');
          fieldErrors['phone'] = 'Format invalide (ex: +225 01 23 45 67 89)';
        }
      }
    }
    
    // Validation du mot de passe
    if (password.isEmpty) {
      errors.add('Le mot de passe est obligatoire');
      fieldErrors['password'] = 'Champ obligatoire';
    } else if (password.length < 6) {
      errors.add('Le mot de passe doit contenir au moins 6 caractères');
      fieldErrors['password'] = 'Minimum 6 caractères';
    }
    
    // Validation du nom
    if (name.isEmpty) {
      errors.add('Le nom est obligatoire');
      fieldErrors['name'] = 'Champ obligatoire';
    } else if (name.length < 2) {
      errors.add('Le nom doit contenir au moins 2 caractères');
      fieldErrors['name'] = 'Minimum 2 caractères';
    }
    
    // Validation de la localisation
    if (location.isEmpty) {
      errors.add('La localisation est obligatoire');
      fieldErrors['location'] = 'Champ obligatoire';
    }
    
    // Validation de l'email (optionnel)
    if (email != null && email.isNotEmpty) {
      final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
      if (!emailRegex.hasMatch(email)) {
        errors.add('Format d\'email invalide');
        fieldErrors['email'] = 'Format invalide';
      }
    }
    
    return errors.isEmpty 
      ? UserValidation.valid()
      : UserValidation.invalid(errors, fieldErrors: fieldErrors);
  }
  
  /// Valide les données de connexion pour la sous-région
  static UserValidation validateSignInData({
    required String phone,
    required String password,
    String? countryCode,
  }) {
    final errors = <String>[];
    final fieldErrors = <String, String>{};
    
    // Validation du téléphone
    if (phone.isEmpty) {
      errors.add('Le numéro de téléphone est obligatoire');
      fieldErrors['phone'] = 'Champ obligatoire';
    } else {
      // Validation selon le pays ou la sous-région
      bool isValid = false;
      
      if (countryCode != null && countryCode.isNotEmpty) {
        isValid = PhoneUtils.isValidForCountry(phone, countryCode);
        if (!isValid) {
          final hint = PhoneUtils.getFormatHint(countryCode);
          fieldErrors['phone'] = hint.isNotEmpty ? hint : 'Format invalide';
        }
      } else {
        isValid = PhoneUtils.isValidWestAfricanPhone(phone);
        if (!isValid) {
          fieldErrors['phone'] = 'Format invalide pour la sous-région';
        }
      }
      
      if (!isValid) {
        errors.add('Format de numéro de téléphone invalide');
      }
    }
    
    // Validation du mot de passe
    if (password.isEmpty) {
      errors.add('Le mot de passe est obligatoire');
      fieldErrors['password'] = 'Champ obligatoire';
    }
    
    return errors.isEmpty 
      ? UserValidation.valid()
      : UserValidation.invalid(errors, fieldErrors: fieldErrors);
  }
}

// =====================================================
// WIDGET SÉLECTEUR DE PAYS
// =====================================================

class CountrySelector extends StatelessWidget {
  final String? selectedCountryCode;
  final Function(String) onCountrySelected;
  final bool showFlag;

  const CountrySelector({
    super.key,
    this.selectedCountryCode,
    required this.onCountrySelected,
    this.showFlag = true,
  });

  @override
  Widget build(BuildContext context) {
    final countries = PhoneUtils.getSupportedCountries();
    final selectedCountry = countries.firstWhere(
      (c) => c.code == selectedCountryCode,
      orElse: () => countries.first,
    );

    return DropdownButton<String>(
      value: selectedCountryCode ?? countries.first.code,
      items: countries.map((country) {
        return DropdownMenuItem<String>(
          value: country.code,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showFlag) ...[
                Text(country.flag, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  '${country.countryName} (${country.code})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      }).toList(),
      onChanged: (value) {
        if (value != null) {
          onCountrySelected(value);
        }
      },
      isExpanded: true,
    );
  }
}

/// Represents the result of a user input validation.
class UserValidation {
  final bool isValid;
  final List<String> errors; // General list of error messages
  final Map<String, String> fieldErrors; // Specific errors for each field

  UserValidation._({
    required this.isValid,
    this.errors = const [],
    this.fieldErrors = const {},
  });

  /// Factory constructor for a successful validation.
  factory UserValidation.valid() {
    return UserValidation._(isValid: true);
  }

  /// Factory constructor for a failed validation.
  factory UserValidation.invalid(
    List<String> errors, {
    Map<String, String>? fieldErrors,
  }) {
    return UserValidation._(
      isValid: false,
      errors: errors,
      fieldErrors: fieldErrors ?? {},
    );
  }


  
}