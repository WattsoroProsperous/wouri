#!/bin/bash

# 📝 Script d'aide à la configuration

echo "🔧 Configuration de l'environnement Cash Management"
echo ""

# Demander les informations Supabase
echo "📋 Configuration Supabase"
echo "Vous pouvez trouver ces informations dans votre dashboard Supabase:"
echo "Settings → API"
echo ""

read -p "🌐 URL Supabase (https://xxx.supabase.co): " SUPABASE_URL
read -s -p "🔑 Clé anonyme Supabase: " SUPABASE_ANON_KEY
echo ""

# Validation basique
if [[ ! "$SUPABASE_URL" =~ ^https://.+\.supabase\.co$ ]]; then
    echo "⚠️  Format d'URL suspect. Vérifiez le format."
fi

if [[ ${#SUPABASE_ANON_KEY} -lt 100 ]]; then
    echo "⚠️  La clé semble courte. Vérifiez qu'il s'agit de la clé 'anon/public'."
fi

# Créer .env pour mobile
cat > .env << EOF
# Configuration Cash Management - Mobile
# ⚠️ Ne pas committer ce fichier !

SUPABASE_URL=$SUPABASE_URL
SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY
DEBUG_MODE=true
EOF

echo "✅ Fichier .env créé pour mobile"

# Créer .env.local pour web
cat > .env.local << EOF
#!/bin/bash
# Configuration Cash Management - Web Development
# ⚠️ Ne pas committer ce fichier !

export SUPABASE_URL=$SUPABASE_URL
export SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY
export DEBUG_MODE=true
EOF

chmod +x .env.local
echo "✅ Fichier .env.local créé pour web"

# Créer les fichiers d'exemple
cat > .env.example << EOF
# Configuration Cash Management - Template
# Copiez ce fichier vers .env et remplissez vos vraies valeurs

SUPABASE_URL=https://your-project-id.supabase.co
SUPABASE_ANON_KEY=your-anon-key-here
DEBUG_MODE=true
EOF

cat > .env.local.example << 'EOF'
#!/bin/bash
# Configuration locale pour le développement web
# Copiez ce fichier vers .env.local et remplissez vos vraies valeurs

export SUPABASE_URL=https://your-project-id.supabase.co
export SUPABASE_ANON_KEY=your-anon-key-here
export DEBUG_MODE=true
EOF

echo "✅ Fichiers d'exemple créés"

# Mettre à jour .gitignore
if [[ -f ".gitignore" ]]; then
    if ! grep -q "\.env" .gitignore; then
        echo "" >> .gitignore
        echo "# Variables d'environnement" >> .gitignore
        echo ".env" >> .gitignore
        echo ".env.local" >> .gitignore
        echo "*.env" >> .gitignore
        echo "!.env.example" >> .gitignore
        echo "!.env.local.example" >> .gitignore
        echo "✅ .gitignore mis à jour"
    fi
else
    cat > .gitignore << 'EOF'
# Variables d'environnement
.env
.env.local
*.env
!.env.example
!.env.local.example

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
    echo "✅ .gitignore créé"
fi

# Rendre les scripts exécutables
chmod +x scripts/*.sh 2>/dev/null || true

echo ""
echo "🎉 Configuration terminée !"
echo ""
echo "📱 Pour tester sur mobile:"
echo "   flutter run"
echo ""
echo "🌐 Pour tester sur web:"
echo "   ./scripts/run_web_dev.sh"
echo ""
echo "🚀 Pour builder pour production web:"
echo "   source .env.local && ./scripts/build_web_secure.sh"
echo ""
echo "🔒 Rappels de sécurité:"
echo "   • Ne committez jamais les fichiers .env et .env.local"
echo "   • Utilisez des variables d'environnement en production"
echo "   • Configurez RLS (Row Level Security) dans Supabase"
echo ""