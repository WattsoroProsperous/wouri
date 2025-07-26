#!/bin/bash

# 🛠️ Script de développement local sécurisé

set -e

echo "🛠️  Démarrage en mode développement"
echo ""

# Charger depuis .env.local si présent
if [[ -f ".env.local" ]]; then
    echo "📄 Chargement de .env.local"
    source .env.local
else
    echo "⚠️  Fichier .env.local introuvable"
    echo "💡 Créez un fichier .env.local avec:"
    echo "   export SUPABASE_URL=https://your-project.supabase.co"
    echo "   export SUPABASE_ANON_KEY=your-anon-key"
    echo ""
    echo "🚀 Ou lancez: ./scripts/setup_env.sh"
    exit 1
fi

# Vérifier les variables
if [[ -z "$SUPABASE_URL" ]] || [[ -z "$SUPABASE_ANON_KEY" ]]; then
    echo "❌ Variables manquantes dans .env.local"
    exit 1
fi

echo "✅ Configuration chargée"
echo "🌐 URL: $SUPABASE_URL"
echo "🔑 Key: ${SUPABASE_ANON_KEY:0:8}..."
echo ""

# Démarrer Flutter
echo "🏃 Démarrage de Flutter Web..."
flutter run -d chrome \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
  --dart-define=DEBUG_MODE="true"