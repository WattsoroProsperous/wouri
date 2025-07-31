#!/bin/bash

# 🚀 Configuration rapide pour tests mobile
# Script minimal pour créer rapidement un .env fonctionnel

set -e

# Couleurs
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo "🚀 Configuration rapide Cash Management"
echo ""

# Vérifier qu'on est dans un projet Flutter
if [[ ! -f "pubspec.yaml" ]]; then
    echo -e "${RED}❌ Pas dans un projet Flutter (pubspec.yaml manquant)${NC}"
    exit 1
fi

# Vérifier si .env existe déjà
if [[ -f ".env" ]]; then
    echo -e "${YELLOW}⚠️  Le fichier .env existe déjà${NC}"
    echo "Contenu actuel:"
    echo "---------------"
    cat .env
    echo "---------------"
    echo ""
    read -p "Écraser le fichier existant ? (y/N): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Configuration annulée."
        exit 0
    fi
fi

echo "📋 Saisissez vos informations Supabase"
echo ""
echo -e "${BLUE}💡 Où trouver ces informations :${NC}"
echo "   1. Allez sur https://supabase.com"
echo "   2. Sélectionnez votre projet"
echo "   3. Allez dans Settings → API"
echo "   4. Copiez 'Project URL' et 'anon/public key'"
echo ""

# Demander l'URL
while true; do
    read -p "🌐 URL Supabase (https://xxx.supabase.co): " SUPABASE_URL
    
    # Validation basique
    if [[ -z "$SUPABASE_URL" ]]; then
        echo -e "${RED}❌ L'URL ne peut pas être vide${NC}"
        continue
    fi
    
    if [[ ! "$SUPABASE_URL" =~ ^https://.+\.supabase\.co$ ]]; then
        echo -e "${YELLOW}⚠️  Format d'URL inhabituel: $SUPABASE_URL${NC}"
        read -p "   Continuer quand même ? (y/N): " -n 1 -r
        echo ""
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            continue
        fi
    fi
    
    break
done

# Demander la clé
while true; do
    read -s -p "🔑 Clé anonyme Supabase: " SUPABASE_ANON_KEY
    echo ""
    
    if [[ -z "$SUPABASE_ANON_KEY" ]]; then
        echo -e "${RED}❌ La clé ne peut pas être vide${NC}"
        continue
    fi
    
    if [[ ${#SUPABASE_ANON_KEY} -lt 50 ]]; then
        echo -e "${YELLOW}⚠️  Clé très courte (${#SUPABASE_ANON_KEY} caractères)${NC}"
        echo "   Vérifiez qu'il s'agit bien de la clé 'anon/public'"
        read -p "   Continuer quand même ? (y/N): " -n 1 -r
        echo ""
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            continue
        fi
    fi
    
    break
done

echo ""
echo "✍️  Création du fichier .env..."

# Créer le fichier .env
cat > .env << EOF
# Configuration Cash Management - Mobile
# ⚠️ NE PAS committer ce fichier !
# Généré automatiquement le $(date)

SUPABASE_URL=$SUPABASE_URL
SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY
DEBUG_MODE=true
EOF

echo -e "${GREEN}✅ Fichier .env créé avec succès !${NC}"

# Vérifier .gitignore
if [[ -f ".gitignore" ]]; then
    if ! grep -q "^\.env$" .gitignore; then
        echo "" >> .gitignore
        echo "# Variables d'environnement" >> .gitignore
        echo ".env" >> .gitignore
        echo -e "${GREEN}✅ .gitignore mis à jour${NC}"
    else
        echo -e "${GREEN}✅ .env déjà dans .gitignore${NC}"
    fi
else
    # Créer un .gitignore minimal
    cat > .gitignore << 'EOF'
# Variables d'environnement
.env
.env.local
*.env
!.env.example

# Flutter
build/
.dart_tool/
.packages
.pub-cache/
.pub/

# IDE
.vscode/
.idea/
*.iml

# OS
.DS_Store
Thumbs.db
EOF
    echo -e "${GREEN}✅ .gitignore créé${NC}"
fi

# Test rapide
echo ""
echo "🧪 Test de configuration..."

# Vérifier que Flutter peut lire le fichier
if command -v flutter &> /dev/null; then
    echo "   Flutter détecté"
    
    # Vérifier les dépendances
    if grep -q "flutter_dotenv:" pubspec.yaml; then
        echo "   flutter_dotenv trouvé dans pubspec.yaml"
    else
        echo -e "${YELLOW}⚠️  flutter_dotenv manquant dans pubspec.yaml${NC}"
        echo "   Ajoutez dans les dependencies:"
        echo "   flutter_dotenv: ^5.1.0"
        echo ""
        read -p "Voulez-vous que je l'ajoute automatiquement ? (y/N): " -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            # Ajouter flutter_dotenv au pubspec.yaml (basique)
            if grep -q "dependencies:" pubspec.yaml; then
                sed -i.bak '/dependencies:/a\
  flutter_dotenv: ^5.1.0' pubspec.yaml
                echo -e "${GREEN}✅ flutter_dotenv ajouté au pubspec.yaml${NC}"
                echo "   Exécutez: flutter pub get"
            else
                echo -e "${RED}❌ Impossible de modifier pubspec.yaml automatiquement${NC}"
            fi
        fi
    fi
else
    echo -e "${YELLOW}⚠️  Flutter non trouvé${NC}"
fi

echo ""
echo -e "${GREEN}🎉 Configuration terminée !${NC}"
echo ""
echo -e "${BLUE}📱 Pour tester sur mobile Android :${NC}"
echo "   flutter pub get"
echo "   flutter run"
echo ""
echo -e "${BLUE}🌐 Pour le web :${NC}"
echo "   source .env && flutter run -d chrome \\"
echo "     --dart-define=SUPABASE_URL=\"\$SUPABASE_URL\" \\"
echo "     --dart-define=SUPABASE_ANON_KEY=\"\$SUPABASE_ANON_KEY\""
echo ""
echo -e "${YELLOW}🔒 IMPORTANT :${NC}"
echo "   • Ne committez JAMAIS le fichier .env"
echo "   • Cette clé 'anon' est sûre côté client"
echo "   • Configurez RLS dans Supabase pour la sécurité"
echo ""

# Proposer de tester immédiatement
read -p "Voulez-vous tester la configuration maintenant ? (y/N): " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "🏃 Test de la configuration..."
    
    if command -v flutter &> /dev/null; then
        echo "Exécution de flutter pub get..."
        flutter pub get
        
        echo ""
        echo "Tentative de démarrage de l'app..."
        echo "Appuyez sur Ctrl+C si l'app se lance correctement"
        echo ""
        
        flutter run --verbose
    else
        echo -e "${RED}❌ Flutter non disponible pour le test${NC}"
    fi
fi