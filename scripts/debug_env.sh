#!/bin/bash

# 🔍 Script de diagnostic des variables d'environnement
# Vérifie la configuration pour mobile et web

set -e

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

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
    echo -e "${BLUE}💡 $1${NC}"
}

print_header "DIAGNOSTIC CONFIGURATION CASH MANAGEMENT"

echo "🔍 Vérification de la configuration des variables d'environnement..."
echo ""

# 1. Vérifier la structure du projet
print_info "1. Structure du projet"
if [[ -f "pubspec.yaml" ]]; then
    PROJECT_NAME=$(grep "^name:" pubspec.yaml | cut -d' ' -f2)
    print_success "Projet Flutter détecté: $PROJECT_NAME"
else
    print_error "pubspec.yaml non trouvé - pas un projet Flutter ?"
    exit 1
fi

# 2. Vérifier les dépendances nécessaires
print_info "2. Dépendances Flutter"
if grep -q "flutter_dotenv:" pubspec.yaml; then
    VERSION=$(grep "flutter_dotenv:" pubspec.yaml | cut -d':' -f2 | xargs)
    print_success "flutter_dotenv trouvé: $VERSION"
else
    print_error "flutter_dotenv manquant dans pubspec.yaml"
    echo "   Ajoutez dans dependencies:"
    echo "   flutter_dotenv: ^5.1.0"
fi

if grep -q "supabase_flutter:" pubspec.yaml; then
    VERSION=$(grep "supabase_flutter:" pubspec.yaml | cut -d':' -f2 | xargs)
    print_success "supabase_flutter trouvé: $VERSION"
else
    print_error "supabase_flutter manquant dans pubspec.yaml"
fi

echo ""

# 3. Vérifier les fichiers de configuration
print_info "3. Fichiers de configuration"

# Fichier .env (mobile)
if [[ -f ".env" ]]; then
    print_success "Fichier .env trouvé"
    
    # Vérifier le contenu
    if grep -q "SUPABASE_URL=" .env; then
        URL=$(grep "SUPABASE_URL=" .env | cut -d'=' -f2)
        if [[ -n "$URL" ]]; then
            print_success "SUPABASE_URL défini: ${URL:0:30}..."
        else
            print_error "SUPABASE_URL vide dans .env"
        fi
    else
        print_error "SUPABASE_URL manquant dans .env"
    fi
    
    if grep -q "SUPABASE_ANON_KEY=" .env; then
        KEY=$(grep "SUPABASE_ANON_KEY=" .env | cut -d'=' -f2)
        if [[ -n "$KEY" ]]; then
            print_success "SUPABASE_ANON_KEY défini: ${KEY:0:8}..."
        else
            print_error "SUPABASE_ANON_KEY vide dans .env"
        fi
    else
        print_error "SUPABASE_ANON_KEY manquant dans .env"
    fi
    
    # Vérifier les permissions
    PERMS=$(ls -la .env | cut -d' ' -f1)
    print_info "Permissions .env: $PERMS"
    
else
    print_error "Fichier .env non trouvé à la racine du projet"
    print_info "Créez le fichier avec: ./scripts/setup_env.sh"
fi

# Fichier .env.local (web dev)
if [[ -f ".env.local" ]]; then
    print_success "Fichier .env.local trouvé (pour web)"
    if [[ -x ".env.local" ]]; then
        print_success ".env.local est exécutable"
    else
        print_warning ".env.local n'est pas exécutable"
        print_info "Corrigez avec: chmod +x .env.local"
    fi
else
    print_warning "Fichier .env.local non trouvé (normal pour mobile uniquement)"
fi

echo ""

# 4. Vérifier .gitignore
print_info "4. Configuration Git"
if [[ -f ".gitignore" ]]; then
    if grep -q "\.env" .gitignore; then
        print_success ".env est dans .gitignore"
    else
        print_warning ".env n'est pas dans .gitignore"
        print_info "Ajoutez: echo '.env' >> .gitignore"
    fi
else
    print_warning ".gitignore non trouvé"
fi

echo ""

# 5. Test de chargement des variables
print_info "5. Test de chargement des variables"

if [[ -f ".env" ]]; then
    print_info "Tentative de chargement du fichier .env..."
    
    # Créer un script de test temporaire
    cat > /tmp/test_env.sh << 'EOF'
#!/bin/bash
set -a  # Automatically export all variables
source .env 2>/dev/null
set +a

if [[ -n "$SUPABASE_URL" ]] && [[ -n "$SUPABASE_ANON_KEY" ]]; then
    echo "SUCCESS"
    echo "URL: $SUPABASE_URL"
    echo "KEY: ${SUPABASE_ANON_KEY:0:8}..."
else
    echo "FAILED"
    echo "URL: ${SUPABASE_URL:-'<non défini>'}"
    echo "KEY: ${SUPABASE_ANON_KEY:-'<non défini>'}"
fi
EOF
    
    chmod +x /tmp/test_env.sh
    RESULT=$(cd "$(pwd)" && /tmp/test_env.sh)
    
    if echo "$RESULT" | grep -q "SUCCESS"; then
        print_success "Variables chargées avec succès"
        echo "$RESULT" | tail -n +2 | sed 's/^/   /'
    else
        print_error "Échec du chargement des variables"
        echo "$RESULT" | tail -n +2 | sed 's/^/   /'
    fi
    
    rm -f /tmp/test_env.sh
else
    print_error "Impossible de tester - fichier .env manquant"
fi

echo ""

# 6. Vérifier Flutter et les outils
print_info "6. Outils de développement"

if command -v flutter &> /dev/null; then
    FLUTTER_VERSION=$(flutter --version | head -1)
    print_success "Flutter: $FLUTTER_VERSION"
    
    # Vérifier si flutter pub get a été exécuté
    if [[ -f ".dart_tool/package_config.json" ]]; then
        print_success "Dépendances Flutter installées"
    else
        print_warning "Dépendances non installées"
        print_info "Exécutez: flutter pub get"
    fi
else
    print_error "Flutter non trouvé dans PATH"
fi

echo ""

# 7. Recommandations
print_header "RECOMMANDATIONS"

if [[ ! -f ".env" ]]; then
    echo "🚀 ÉTAPES POUR RÉSOUDRE LE PROBLÈME MOBILE:"
    echo ""
    echo "1. Créez le fichier .env à la racine du projet:"
    echo "   cat > .env << 'EOF'"
    echo "   SUPABASE_URL=https://votre-projet.supabase.co"
    echo "   SUPABASE_ANON_KEY=votre-clé-anonyme"
    echo "   DEBUG_MODE=true"
    echo "   EOF"
    echo ""
    echo "2. Ou utilisez le script automatique:"
    echo "   ./scripts/setup_env.sh"
    echo ""
    echo "3. Puis testez:"
    echo "   flutter pub get"
    echo "   flutter run"
    echo ""
    
elif ! grep -q "SUPABASE_URL=" .env || ! grep -q "SUPABASE_ANON_KEY=" .env; then
    echo "🔧 PROBLÈME DE CONFIGURATION:"
    echo ""
    echo "Votre fichier .env existe mais est mal configuré."
    echo "Il doit contenir (sans espaces autour du =):"
    echo ""
    echo "SUPABASE_URL=https://votre-projet.supabase.co"
    echo "SUPABASE_ANON_KEY=votre-clé-anonyme"
    echo "DEBUG_MODE=true"
    echo ""
    
else
    echo "✅ CONFIGURATION SEMBLE CORRECTE"
    echo ""
    echo "Si vous avez encore des problèmes:"
    echo ""
    echo "1. Nettoyez et reconstruisez:"
    echo "   flutter clean"
    echo "   flutter pub get"
    echo "   flutter run"
    echo ""
    echo "2. Vérifiez les logs détaillés:"
    echo "   flutter run --verbose"
    echo ""
    echo "3. Testez uniquement l'initialisation Supabase:"
    echo "   # Ajoutez des print() dans votre supabase_config.dart"
    echo ""
fi

echo ""
print_info "📊 Fin du diagnostic"