#!/bin/bash

# 🧹 Script de nettoyage complet pour Cash Management
# Supprime tous les fichiers de build et cache pour un redémarrage propre

set -e

# Couleurs pour l'affichage
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

print_header() {
    echo -e "${BLUE}=================================================${NC}"
    echo -e "${BLUE} $1 ${NC}"
    echo -e "${BLUE}=================================================${NC}"
    echo ""
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_info() {
    echo -e "${CYAN}💡 $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Fonction pour calculer la taille d'un dossier
get_folder_size() {
    if [[ -d "$1" ]] && command -v du &> /dev/null; then
        du -sh "$1" 2>/dev/null | cut -f1
    else
        echo "N/A"
    fi
}

# Fonction pour supprimer un dossier avec confirmation
remove_folder() {
    local folder="$1"
    local description="$2"
    local size=$(get_folder_size "$folder")
    
    if [[ -d "$folder" ]]; then
        if [[ "$FORCE_CLEAN" == "true" ]]; then
            rm -rf "$folder"
            print_success "$description supprimé ($size)"
        else
            echo -e "${YELLOW}📁 $description trouvé ($size)${NC}"
            read -p "   Supprimer ? (y/N): " -n 1 -r
            echo ""
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                rm -rf "$folder"
                print_success "$description supprimé"
            else
                print_info "$description conservé"
            fi
        fi
    else
        print_info "$description déjà absent"
    fi
}

# Fonction pour nettoyer les fichiers temporaires
clean_temp_files() {
    print_info "Nettoyage des fichiers temporaires..."
    
    # Fichiers temporaires communs
    find . -name "*.tmp" -type f -delete 2>/dev/null || true
    find . -name "*.temp" -type f -delete 2>/dev/null || true
    find . -name "*~" -type f -delete 2>/dev/null || true
    find . -name ".DS_Store" -type f -delete 2>/dev/null || true
    find . -name "Thumbs.db" -type f -delete 2>/dev/null || true
    
    # Logs
    find . -name "*.log" -type f -delete 2>/dev/null || true
    
    print_success "Fichiers temporaires nettoyés"
}

# Affichage de l'aide
show_help() {
    echo "🧹 Script de nettoyage Cash Management"
    echo ""
    echo "Usage:"
    echo "  $0 [options]"
    echo ""
    echo "Options:"
    echo "  -f, --force     Nettoyage forcé sans confirmation"
    echo "  -a, --all       Nettoyage complet (inclut node_modules, etc.)"
    echo "  -q, --quick     Nettoyage rapide (build seulement)"
    echo "  -h, --help      Afficher cette aide"
    echo ""
    echo "Exemples:"
    echo "  $0              Nettoyage interactif standard"
    echo "  $0 -f           Nettoyage forcé sans questions"
    echo "  $0 -a           Nettoyage complet avec node_modules"
    echo "  $0 -q           Nettoyage rapide du build seulement"
}

# Nettoyage rapide
quick_clean() {
    print_header "NETTOYAGE RAPIDE"
    
    print_info "Nettoyage Flutter..."
    flutter clean
    
    if [[ -d "build" ]]; then
        rm -rf build/
        print_success "Dossier build/ supprimé"
    fi
    
    print_success "Nettoyage rapide terminé"
}

# Nettoyage standard
standard_clean() {
    print_header "NETTOYAGE STANDARD"
    
    # Calculer l'espace total à libérer
    TOTAL_SIZE=0
    if command -v du &> /dev/null; then
        for folder in build .dart_tool .pub-cache node_modules; do
            if [[ -d "$folder" ]]; then
                SIZE_BYTES=$(du -sb "$folder" 2>/dev/null | cut -f1 || echo "0")
                TOTAL_SIZE=$((TOTAL_SIZE + SIZE_BYTES))
            fi
        done
        
        if [[ $TOTAL_SIZE -gt 0 ]]; then
            TOTAL_SIZE_HUMAN=$(numfmt --to=iec --suffix=B $TOTAL_SIZE 2>/dev/null || echo "$(($TOTAL_SIZE / 1024 / 1024))MB")
            print_info "Espace potentiellement libérable: $TOTAL_SIZE_HUMAN"
            echo ""
        fi
    fi
    
    # Flutter clean
    print_info "Exécution de flutter clean..."
    flutter clean
    print_success "Flutter clean terminé"
    echo ""
    
    # Dossiers de build
    remove_folder "build" "Dossier build Flutter"
    remove_folder ".dart_tool" "Cache Dart Tool"
    
    # Pub cache local (attention: peut ralentir les prochains builds)
    if [[ -d ".pub-cache" ]]; then
        print_warning "Cache Pub local détecté"
        print_info "Supprimer ce cache peut ralentir les prochains builds"
        remove_folder ".pub-cache" "Cache Pub local"
    fi
    
    # Packages
    if [[ -f "pubspec.lock" ]]; then
        echo -e "${YELLOW}📄 pubspec.lock trouvé${NC}"
        if [[ "$FORCE_CLEAN" != "true" ]]; then
            read -p "   Supprimer pubspec.lock ? (y/N): " -n 1 -r
            echo ""
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                rm -f pubspec.lock
                print_success "pubspec.lock supprimé"
            else
                print_info "pubspec.lock conservé"
            fi
        else
            rm -f pubspec.lock
            print_success "pubspec.lock supprimé"
        fi
    fi
    
    # Fichiers temporaires
    clean_temp_files
    
    echo ""
}

# Nettoyage complet
complete_clean() {
    print_header "NETTOYAGE COMPLET"
    
    print_warning "Nettoyage complet - cela peut prendre du temps à reconstruire"
    if [[ "$FORCE_CLEAN" != "true" ]]; then
        read -p "Continuer ? (y/N): " -n 1 -r
        echo ""
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_info "Nettoyage annulé"
            exit 0
        fi
    fi
    
    # Nettoyage standard d'abord
    FORCE_CLEAN=true standard_clean
    
    # Caches additionnels
    remove_folder "$HOME/.pub-cache" "Cache Pub global (ATTENTION: partagé)"
    remove_folder "node_modules" "Node modules (si présent)"
    remove_folder ".vscode" "Configuration VS Code"
    remove_folder ".idea" "Configuration IntelliJ/Android Studio"
    
    # Fichiers de configuration IDE
    find . -name "*.iml" -type f -delete 2>/dev/null || true
    find . -name "*.ipr" -type f -delete 2>/dev/null || true
    find . -name "*.iws" -type f -delete 2>/dev/null || true
    
    # Caches iOS/Android (si présents)
    if [[ -d "ios" ]]; then
        remove_folder "ios/build" "Cache build iOS"
        remove_folder "ios/Pods" "Pods iOS"
        if [[ -f "ios/Podfile.lock" ]]; then
            rm -f "ios/Podfile.lock"
            print_success "Podfile.lock supprimé"
        fi
    fi
    
    if [[ -d "android" ]]; then
        remove_folder "android/build" "Cache build Android"
        remove_folder "android/.gradle" "Cache Gradle"
        remove_folder "android/app/build" "Cache build app Android"
    fi
    
    print_success "Nettoyage complet terminé"
}

# Restauration des dépendances
restore_dependencies() {
    print_header "RESTAURATION DES DÉPENDANCES"
    
    print_info "Récupération des dépendances Flutter..."
    flutter pub get
    
    if [[ $? -eq 0 ]]; then
        print_success "Dépendances Flutter restaurées"
    else
        print_error "Erreur lors de la restauration des dépendances"
        exit 1
    fi
    
    # iOS pods si nécessaire
    if [[ -d "ios" ]] && [[ -f "ios/Podfile" ]]; then
        print_info "Restoration des pods iOS..."
        cd ios
        if command -v pod &> /dev/null; then
            pod install
            print_success "Pods iOS restaurés"
        else
            print_warning "CocoaPods non installé, pods non restaurés"
        fi
        cd ..
    fi
    
    echo ""
}

# Vérification post-nettoyage
post_clean_check() {
    print_header "VÉRIFICATION POST-NETTOYAGE"
    
    # Vérifier que Flutter fonctionne
    print_info "Vérification de Flutter..."
    if flutter doctor --version > /dev/null 2>&1; then
        print_success "Flutter opérationnel"
    else
        print_error "Problème avec Flutter"
    fi
    
    # Vérifier les dépendances
    print_info "Vérification des dépendances..."
    if [[ -f "pubspec.yaml" ]]; then
        if flutter pub deps > /dev/null 2>&1; then
            print_success "Dépendances cohérentes"
        else
            print_warning "Problème potentiel avec les dépendances"
        fi
    fi
    
    # Espace libéré
    if command -v df &> /dev/null; then
        AVAILABLE_SPACE=$(df -h . | awk 'NR==2{print $4}')
        print_info "Espace disponible: $AVAILABLE_SPACE"
    fi
    
    echo ""
    print_success "Vérification terminée"
}

# Script principal
main() {
    # Variables globales
    FORCE_CLEAN=false
    CLEAN_TYPE="standard"
    RESTORE_DEPS=true
    
    # Parse des arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -f|--force)
                FORCE_CLEAN=true
                shift
                ;;
            -a|--all)
                CLEAN_TYPE="complete"
                shift
                ;;
            -q|--quick)
                CLEAN_TYPE="quick"
                RESTORE_DEPS=false
                shift
                ;;
            -h|--help)
                show_help
                exit 0
                ;;
            *)
                print_error "Option inconnue: $1"
                show_help
                exit 1
                ;;
        esac
    done
    
    # Vérification du répertoire
    if [[ ! -f "pubspec.yaml" ]]; then
        print_error "Ce script doit être exécuté depuis la racine d'un projet Flutter"
        print_info "Fichier pubspec.yaml non trouvé"
        exit 1
    fi
    
    # Affichage de l'en-tête
    clear
    print_header "🧹 NETTOYAGE CASH MANAGEMENT"
    
    PROJECT_NAME=$(grep "^name:" pubspec.yaml | cut -d' ' -f2)
    if [[ -n "$PROJECT_NAME" ]]; then
        print_info "Projet: $PROJECT_NAME"
    fi
    
    print_info "Type de nettoyage: $CLEAN_TYPE"
    echo ""
    
    # Exécution du nettoyage selon le type
    case $CLEAN_TYPE in
        "quick")
            quick_clean
            ;;
        "standard")
            standard_clean
            if [[ "$RESTORE_DEPS" == "true" ]]; then
                restore_dependencies
            fi
            ;;
        "complete")
            complete_clean
            if [[ "$RESTORE_DEPS" == "true" ]]; then
                restore_dependencies
            fi
            ;;
    esac
    
    # Vérification finale
    post_clean_check
    
    # Instructions finales
    print_header "NETTOYAGE TERMINÉ !"
    
    echo -e "${GREEN}🎉 Nettoyage terminé avec succès !${NC}"
    echo ""
    echo -e "${CYAN}💡 Prochaines étapes recommandées :${NC}"
    echo "   • Testez la compilation: flutter run"
    echo "   • Vérifiez la configuration: ./scripts/env_setup_interactive.sh"
    echo "   • Buildez pour le web: ./scripts/build_web_secure.sh"
    echo ""
}

# Point d'entrée
main "$@"