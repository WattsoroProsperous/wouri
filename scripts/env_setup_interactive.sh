#!/bin/bash

# 🎯 Configuration interactive avancée de Cash Management
# Ce script guide l'utilisateur à travers la configuration complète

set -e

# Couleurs pour l'affichage
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Fonctions utilitaires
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

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_info() {
    echo -e "${CYAN}💡 $1${NC}"
}

# Vérification des prérequis
check_prerequisites() {
    print_header "VÉRIFICATION DES PRÉREQUIS"
    
    # Vérifier Flutter
    if ! command -v flutter &> /dev/null; then
        print_error "Flutter n'est pas installé ou pas dans le PATH"
        print_info "Installez Flutter: https://flutter.dev/docs/get-started/install"
        exit 1
    fi
    
    FLUTTER_VERSION=$(flutter --version | head -1)
    print_success "Flutter détecté: $FLUTTER_VERSION"
    
    # Vérifier dart
    if ! command -v dart &> /dev/null; then
        print_warning "Dart CLI non trouvé (peut être normal avec Flutter)"
    else
        DART_VERSION=$(dart --version 2>&1 | head -1)
        print_success "Dart détecté: $DART_VERSION"
    fi
    
    # Vérifier git
    if ! command -v git &> /dev/null; then
        print_warning "Git non trouvé (recommandé pour le versioning)"
    else
        print_success "Git détecté"
    fi
    
    echo ""
}

# Configuration Supabase interactive
configure_supabase() {
    print_header "CONFIGURATION SUPABASE"
    
    echo -e "${CYAN}🔗 Où trouver vos clés Supabase :${NC}"
    echo "   1. Allez sur https://supabase.com"
    echo "   2. Sélectionnez votre projet"
    echo "   3. Allez dans Settings → API"
    echo "   4. Copiez 'Project URL' et 'anon public' key"
    echo ""
    
    # URL Supabase
    while true; do
        read -p "🌐 URL de votre projet Supabase (https://xxx.supabase.co): " SUPABASE_URL
        
        if [[ -z "$SUPABASE_URL" ]]; then
            print_error "L'URL ne peut pas être vide"
            continue
        fi
        
        if [[ ! "$SUPABASE_URL" =~ ^https://.+\.supabase\.co$ ]]; then
            print_warning "Format d'URL suspect: $SUPABASE_URL"
            read -p "   Continuer quand même ? (y/N): " -n 1 -r
            echo ""
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                continue
            fi
        fi
        
        print_success "URL validée: $SUPABASE_URL"
        break
    done
    
    echo ""
    
    # Clé anonyme
    while true; do
        read -s -p "🔑 Clé anonyme Supabase (anon/public): " SUPABASE_ANON_KEY
        echo ""
        
        if [[ -z "$SUPABASE_ANON_KEY" ]]; then
            print_error "La clé ne peut pas être vide"
            continue
        fi
        
        if [[ ${#SUPABASE_ANON_KEY} -lt 100 ]]; then
            print_warning "La clé semble courte (${#SUPABASE_ANON_KEY} caractères)"
            print_info "Vérifiez qu'il s'agit bien de la clé 'anon/public'"
            read -p "   Continuer quand même ? (y/N): " -n 1 -r
            echo ""
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                continue
            fi
        fi
        
        print_success "Clé validée (${#SUPABASE_ANON_KEY} caractères)"
        break
    done
    
    echo ""
}

# Configuration de l'environnement
configure_environment() {
    print_header "CONFIGURATION DE L'ENVIRONNEMENT"
    
    echo "🎯 Type d'environnement à configurer :"
    echo "   1. Développement local (recommandé)"
    echo "   2. Staging/Test"
    echo "   3. Production"
    echo ""
    
    while true; do
        read -p "Choisissez (1-3): " ENV_TYPE
        case $ENV_TYPE in
            1)
                ENV_NAME="development"
                DEBUG_MODE="true"
                print_info "Configuration pour développement local"
                break
                ;;
            2)
                ENV_NAME="staging"
                DEBUG_MODE="true"
                print_info "Configuration pour staging/test"
                break
                ;;
            3)
                ENV_NAME="production"
                DEBUG_MODE="false"
                print_warning "Configuration pour production"
                break
                ;;
            *)
                print_error "Choix invalide. Entrez 1, 2 ou 3."
                ;;
        esac
    done
    
    echo ""
}

# Création des fichiers de configuration
create_config_files() {
    print_header "CRÉATION DES FICHIERS DE CONFIGURATION"
    
    # 1. Fichier .env pour mobile
    print_info "Création de .env (mobile)..."
    
    cat > .env << EOF
# Configuration Cash Management - Mobile ($ENV_NAME)
# ⚠️ NE PAS committer ce fichier !
# Généré le $(date)

SUPABASE_URL=$SUPABASE_URL
SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY
DEBUG_MODE=$DEBUG_MODE

# Optionnel: configuration supplémentaire
ENVIRONMENT=$ENV_NAME
EOF
    
    print_success "Fichier .env créé"
    
    # 2. Fichier .env.local pour web
    print_info "Création de .env.local (web development)..."
    
    cat > .env.local << EOF
#!/bin/bash
# Configuration Cash Management - Web Development ($ENV_NAME)
# ⚠️ NE PAS committer ce fichier !
# Généré le $(date)

export SUPABASE_URL=$SUPABASE_URL
export SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY
export DEBUG_MODE=$DEBUG_MODE
export ENVIRONMENT=$ENV_NAME

# Configuration Flutter Web
export FLUTTER_WEB_AUTO_DETECT=true
export FLUTTER_WEB_USE_SKIA=false
EOF
    
    chmod +x .env.local
    print_success "Fichier .env.local créé et rendu exécutable"
    
    # 3. Fichiers d'exemple (templates)
    if [[ ! -f ".env.example" ]]; then
        print_info "Création des fichiers templates..."
        
        cat > .env.example << EOF
# Configuration Cash Management - Template
# Copiez ce fichier vers .env et remplissez vos vraies valeurs

SUPABASE_URL=https://your-project-id.supabase.co
SUPABASE_ANON_KEY=your-anon-key-here
DEBUG_MODE=true
ENVIRONMENT=development
EOF
        
        cat > .env.local.example << 'EOF'
#!/bin/bash
# Configuration locale pour le développement web
# Copiez ce fichier vers .env.local et remplissez vos vraies valeurs

export SUPABASE_URL=https://your-project-id.supabase.co
export SUPABASE_ANON_KEY=your-anon-key-here
export DEBUG_MODE=true
export ENVIRONMENT=development
EOF
        
        print_success "Fichiers templates créés"
    else
        print_info "Fichiers templates déjà existants"
    fi
    
    echo ""
}

# Configuration Git
configure_git() {
    print_header "CONFIGURATION GIT"
    
    # Vérifier si on est dans un repo git
    if [[ ! -d ".git" ]]; then
        print_warning "Pas de repository Git détecté"
        read -p "Initialiser un repository Git ? (y/N): " -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            git init
            print_success "Repository Git initialisé"
        fi
    else
        print_success "Repository Git détecté"
    fi
    
    # Configuration .gitignore
    print_info "Configuration de .gitignore..."
    
    if [[ -f ".gitignore" ]]; then
        # Sauvegarder l'ancien .gitignore
        cp .gitignore .gitignore.backup
        print_info "Ancien .gitignore sauvegardé"
    fi
    
    # Ajouter/mettre à jour les entrées nécessaires
    cat >> .gitignore << 'EOF'

# Variables d'environnement Cash Management
.env
.env.local
.env.*.local
*.env
!.env.example
!.env.local.example

# Flutter
build/
.dart_tool/
.packages
.pub-cache/
.pub/
.flutter-plugins
.flutter-plugins-dependencies

# IDE
.vscode/
.idea/
*.iml
*.ipr
*.iws

# OS
.DS_Store
.DS_Store?
._*
.Spotlight-V100
.Trashes
ehthumbs.db
Thumbs.db

# Logs
*.log
logs/

# Temporary files
*.tmp
*.temp
*~
EOF
    
    # Supprimer les doublons
    sort .gitignore | uniq > .gitignore.tmp && mv .gitignore.tmp .gitignore
    
    print_success ".gitignore configuré"
    echo ""
}

# Tests de configuration
test_configuration() {
    print_header "TESTS DE CONFIGURATION"
    
    print_info "Test de chargement des variables d'environnement..."
    
    # Test mobile (.env)
    if source .env 2>/dev/null; then
        if [[ -n "$SUPABASE_URL" ]] && [[ -n "$SUPABASE_ANON_KEY" ]]; then
            print_success "Configuration mobile (.env) valide"
        else
            print_error "Variables manquantes dans .env"
        fi
    else
        print_error "Impossible de charger .env"
    fi
    
    # Test web (.env.local)
    if source .env.local 2>/dev/null; then
        if [[ -n "$SUPABASE_URL" ]] && [[ -n "$SUPABASE_ANON_KEY" ]]; then
            print_success "Configuration web (.env.local) valide"
        else
            print_error "Variables manquantes dans .env.local"
        fi
    else
        print_error "Impossible de charger .env.local"
    fi
    
    # Test de connectivité Supabase (optionnel)
    print_info "Test de connectivité Supabase (optionnel)..."
    if command -v curl &> /dev/null; then
        if curl -s --head "$SUPABASE_URL" | grep -q "200 OK"; then
            print_success "URL Supabase accessible"
        else
            print_warning "URL Supabase non accessible (peut être normal)"
        fi
    else
        print_info "curl non disponible, test de connectivité sauté"
    fi
    
    echo ""
}

# Instructions finales
show_final_instructions() {
    print_header "CONFIGURATION TERMINÉE !"
    
    echo -e "${GREEN}🎉 Configuration Cash Management terminée avec succès !${NC}"
    echo ""
    
    echo -e "${CYAN}📱 Pour tester sur mobile :${NC}"
    echo "   flutter run"
    echo ""
    
    echo -e "${CYAN}🌐 Pour tester sur web :${NC}"
    echo "   ./scripts/run_web_dev.sh"
    echo "   ou manuellement :"
    echo "   source .env.local && flutter run -d chrome --dart-define=SUPABASE_URL=\"\$SUPABASE_URL\" --dart-define=SUPABASE_ANON_KEY=\"\$SUPABASE_ANON_KEY\""
    echo ""
    
    echo -e "${CYAN}🚀 Pour builder pour production :${NC}"
    echo "   source .env.local && ./scripts/build_web_secure.sh"
    echo ""
    
    echo -e "${CYAN}🔍 Pour vérifier la sécurité du build :${NC}"
    echo "   ./scripts/security_check.sh"
    echo ""
    
    echo -e "${YELLOW}🔒 RAPPELS DE SÉCURITÉ :${NC}"
    echo "   • Ne committez JAMAIS les fichiers .env et .env.local"
    echo "   • Utilisez des variables d'environnement en production"
    echo "   • Configurez RLS (Row Level Security) dans Supabase"
    echo "   • La clé 'anon' est prévue pour être côté client"
    echo "   • Changez régulièrement vos clés"
    echo ""
    
    echo -e "${PURPLE}📚 RESSOURCES UTILES :${NC}"
    echo "   • Documentation Supabase : https://supabase.com/docs"
    echo "   • Documentation Flutter : https://flutter.dev/docs"
    echo "   • Guide de sécurité : https://supabase.com/docs/guides/auth/row-level-security"
    echo ""
    
    # Proposer de lancer un test
    read -p "Voulez-vous lancer un test de la configuration maintenant ? (y/N): " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo "🏃 Lancement du test..."
        if [[ -f "scripts/run_web_dev.sh" ]]; then
            ./scripts/run_web_dev.sh
        else
            print_warning "Script run_web_dev.sh non trouvé"
            echo "Lancement manuel :"
            source .env.local
            flutter run -d chrome \
                --dart-define=SUPABASE_URL="$SUPABASE_URL" \
                --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY"
        fi
    fi
}

# Script principal
main() {
    clear
    print_header "🔧 CONFIGURATION INTERACTIVE CASH MANAGEMENT"
    
    echo -e "${CYAN}Ce script va vous guider à travers la configuration complète${NC}"
    echo -e "${CYAN}de votre environnement de développement Cash Management.${NC}"
    echo ""
    
    read -p "Continuer ? (y/N): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Configuration annulée."
        exit 0
    fi
    
    echo ""
    
    # Exécution des étapes
    check_prerequisites
    configure_supabase
    configure_environment
    create_config_files
    configure_git
    test_configuration
    
    # Rendre tous les scripts exécutables
    if [[ -d "scripts" ]]; then
        chmod +x scripts/*.sh 2>/dev/null || true
        print_success "Scripts rendus exécutables"
    fi
    
    show_final_instructions
}

# Lancer le script principal
main "$@"