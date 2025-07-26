#!/bin/bash

# 🔒 Script de build sécurisé pour Flutter Web
# Ce script ne contient aucune clé sensible

set -e  # Arrêter en cas d'erreur

echo "🚀 Build sécurisé de Cash Management Web"
echo ""

# Vérifier que les variables d'environnement sont définies
if [[ -z "$SUPABASE_URL" ]]; then
    echo "❌ SUPABASE_URL n'est pas défini"
    echo "💡 Définissez avec: export SUPABASE_URL=https://your-project.supabase.co"
    exit 1
fi

if [[ -z "$SUPABASE_ANON_KEY" ]]; then
    echo "❌ SUPABASE_ANON_KEY n'est pas défini"
    echo "💡 Définissez avec: export SUPABASE_ANON_KEY=your-anon-key"
    exit 1
fi

# Valider l'URL
if [[ ! "$SUPABASE_URL" =~ ^https://.+\.supabase\.co$ ]]; then
    echo "⚠️  Format d'URL Supabase suspect: $SUPABASE_URL"
    read -p "Continuer quand même? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

echo "✅ Variables d'environnement validées"
echo "🌐 URL: $SUPABASE_URL"
echo "🔑 Key: ${SUPABASE_ANON_KEY:0:8}..."
echo ""

# Options de build
BUILD_TYPE=${1:-release}
OUTPUT_DIR="build/web"

if [[ "$BUILD_TYPE" == "debug" ]]; then
    DEBUG_FLAG="--debug"
    DEBUG_MODE="true"
else
    DEBUG_FLAG="--release"
    DEBUG_MODE="false"
fi

echo "🔨 Building Flutter Web ($BUILD_TYPE mode)..."

# Build avec les variables d'environnement
flutter build web \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
  --dart-define=DEBUG_MODE="$DEBUG_MODE" \
  $DEBUG_FLAG

if [[ $? -eq 0 ]]; then
    echo ""
    echo "✅ Build terminé avec succès!"
    echo "📁 Fichiers générés dans: $OUTPUT_DIR"
    echo ""
    
    # Afficher la taille du build
    if command -v du &> /dev/null; then
        SIZE=$(du -sh $OUTPUT_DIR 2>/dev/null | cut -f1)
        echo "📊 Taille du build: $SIZE"
    fi
    
    echo ""
    echo "🚀 Pour déployer:"
    echo "   • Uploadez le contenu de '$OUTPUT_DIR' sur votre serveur web"
    echo "   • Ou utilisez: firebase deploy / netlify deploy / vercel deploy"
    echo ""
else
    echo ""
    echo "❌ Erreur lors du build"
    exit 1
fi