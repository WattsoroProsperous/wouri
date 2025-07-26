#!/bin/bash

# 🔍 Script de vérification de sécurité pour le build Flutter Web
# Vérifie qu'aucune clé sensible n'est exposée dans le build final

set -e

echo "🔍 Vérification de sécurité du build Cash Management"
echo "=================================================="
echo ""

BUILD_DIR="build/web"
ERRORS=0
WARNINGS=0

# Vérifier que le build existe
if [[ ! -d "$BUILD_DIR" ]]; then
    echo "❌ Dossier de build non trouvé: $BUILD_DIR"
    echo "💡 Lancez d'abord: flutter build web"
    exit 1
fi

echo "✅ Dossier de build trouvé: $BUILD_DIR"
echo ""

# 1. Vérifier qu'aucune clé Supabase n'est hardcodée
echo "🔍 1. Recherche de clés Supabase hardcodées..."

# Patterns dangereux à détecter
DANGEROUS_PATTERNS=(
    "eyJ[A-Za-z0-9+/=]{100,}"     # JWT tokens longs (clés Supabase)
    "sb-[a-z0-9]+-[a-z0-9]+"      # Identifiants de projet Supabase
    "supabase\.co/auth"            # URLs d'auth hardcodées
    "service_role"                 # Références à la clé service (très dangereuse)
)

# Patterns suspects mais acceptables
SUSPICIOUS_PATTERNS=(
    "SUPABASE_URL"                 # Variables non remplacées
    "SUPABASE_ANON_KEY"           # Variables non remplacées
    "\.supabase\.co"              # URLs Supabase (peut être normal)
)

for pattern in "${DANGEROUS_PATTERNS[@]}"; do
    echo "  🔎 Recherche: $pattern"
    if grep -r "$pattern" "$BUILD_DIR" >/dev/null 2>&1; then
        echo "  ❌ DANGER: Pattern trouvé: $pattern"
        echo "     Fichiers concernés:"
        grep -r "$pattern" "$BUILD_DIR" | head -3 | sed 's/^/       /'
        ((ERRORS++))
    else
        echo "  ✅ OK"
    fi
done

echo ""

for pattern in "${SUSPICIOUS_PATTERNS[@]}"; do
    echo "  🔎 Vérification: $pattern"
    if grep -r "$pattern" "$BUILD_DIR" >/dev/null 2>&1; then
        echo "  ⚠️  SUSPECT: Pattern trouvé: $pattern"
        echo "     Fichiers concernés:"
        grep -r "$pattern" "$BUILD_DIR" | head -2 | sed 's/^/       /'
        ((WARNINGS++))
    else
        echo "  ✅ OK"
    fi
done

echo ""

# 2. Vérifier la taille des fichiers
echo "🔍 2. Analyse de la taille du build..."

if command -v du &> /dev/null; then
    TOTAL_SIZE=$(du -sh "$BUILD_DIR" | cut -f1)
    echo "  📊 Taille totale: $TOTAL_SIZE"
    
    # Vérifier si le build n'est pas trop gros
    TOTAL_BYTES=$(du -sb "$BUILD_DIR" | cut -f1)
    if [[ $TOTAL_BYTES -gt 50000000 ]]; then  # > 50MB
        echo "  ⚠️  Build très volumineux (>50MB). Vérifiez les assets."
        ((WARNINGS++))
    else
        echo "  ✅ Taille raisonnable"
    fi
    
    # Fichiers les plus gros
    echo "  📁 Fichiers principaux:"
    find "$BUILD_DIR" -type f \( -name "*.js" -o -name "*.css" -o -name "*.wasm" \) \
        -exec du -h {} + | sort -hr | head -5 | sed 's/^/     /'
else
    echo "  ⚠️  Commande 'du' non disponible, impossible de vérifier la taille"
fi

echo ""

# 3. Vérifier le fichier index.html
echo "🔍 3. Vérification du fichier index.html..."

INDEX_FILE="$BUILD_DIR/index.html"
if [[ -f "$INDEX_FILE" ]]; then
    echo "  ✅ Fichier index.html trouvé"
    
    # Vérifier les métadonnées importantes
    if grep -q 'name="viewport"' "$INDEX_FILE"; then
        echo "  ✅ Meta viewport présent"
    else
        echo "  ⚠️  Meta viewport manquant"
        ((WARNINGS++))
    fi
    
    if grep -q 'charset=' "$INDEX_FILE"; then
        echo "  ✅ Charset défini"
    else
        echo "  ⚠️  Charset non défini"
        ((WARNINGS++))
    fi
    
    # Vérifier s'il y a des références à localhost
    if grep -q 'localhost' "$INDEX_FILE"; then
        echo "  ⚠️  Références à localhost détectées"
        ((WARNINGS++))
    else
        echo "  ✅ Pas de référence localhost"
    fi
    
else
    echo "  ❌ Fichier index.html non trouvé"
    ((ERRORS++))
fi

echo ""

# 4. Vérifier les fichiers de configuration sensibles
echo "🔍 4. Recherche de fichiers de configuration sensibles..."

SENSITIVE_FILES=(
    ".env"
    ".env.local"
    "config.json"
    "secrets.json"
    "private-key.json"
)

for file in "${SENSITIVE_FILES[@]}"; do
    if find "$BUILD_DIR" -name "$file" | grep -q .; then
        echo "  ❌ Fichier sensible trouvé: $file"
        ((ERRORS++))
    else
        echo "  ✅ Pas de $file"
    fi
done

echo ""

# 5. Vérifier les permissions des fichiers
echo "🔍 5. Vérification des permissions..."

if [[ "$OSTYPE" != "msys" ]] && [[ "$OSTYPE" != "win32" ]]; then
    # Unix/Linux/macOS seulement
    EXECUTABLE_FILES=$(find "$BUILD_DIR" -type f -perm -111 2>/dev/null | wc -l)
    if [[ $EXECUTABLE_FILES -gt 0 ]]; then
        echo "  ⚠️  $EXECUTABLE_FILES fichier(s) exécutable(s) trouvé(s)"
        find "$BUILD_DIR" -type f -perm -111 | head -3 | sed 's/^/     /'
        ((WARNINGS++))
    else
        echo "  ✅ Pas de fichiers exécutables inattendus"
    fi
else
    echo "  💡 Vérification des permissions sautée sur Windows"
fi

echo ""

# 6. Recherche de commentaires de développement
echo "🔍 6. Recherche de commentaires de développement..."

DEV_COMMENTS=(
    "TODO"
    "FIXME"
    "HACK"
    "DEBUG"
    "console\.log"
    "console\.error"
)

for comment in "${DEV_COMMENTS[@]}"; do
    COUNT=$(grep -r "$comment" "$BUILD_DIR" 2>/dev/null | wc -l)
    if [[ $COUNT -gt 0 ]]; then
        echo "  ⚠️  $COUNT occurrence(s) de '$comment' trouvée(s)"
        ((WARNINGS++))
    fi
done

if [[ $WARNINGS -eq 0 ]]; then
    echo "  ✅ Pas de commentaires de développement trouvés"
fi

echo ""

# 7. Vérification finale et résumé
echo "=================================================="
echo "📊 RÉSUMÉ DE LA VÉRIFICATION"
echo "=================================================="

if [[ $ERRORS -eq 0 ]] && [[ $WARNINGS -eq 0 ]]; then
    echo "🎉 EXCELLENT ! Aucun problème de sécurité détecté"
    echo "✅ Le build est prêt pour la production"
    echo ""
    echo "🚀 Étapes suivantes recommandées:"
    echo "   • Testez le build localement: python3 -m http.server 8000 -d $BUILD_DIR"
    echo "   • Déployez sur votre plateforme de choix"
    echo "   • Configurez HTTPS et les headers de sécurité"
    exit 0
    
elif [[ $ERRORS -eq 0 ]] && [[ $WARNINGS -gt 0 ]]; then
    echo "⚠️  BUILD ACCEPTABLE avec $WARNINGS avertissement(s)"
    echo "💡 Corrigez les avertissements si possible, mais le déploiement est sûr"
    echo ""
    echo "🚀 Vous pouvez procéder au déploiement"
    exit 0
    
else
    echo "❌ PROBLÈMES CRITIQUES DÉTECTÉS"
    echo "🔴 $ERRORS erreur(s) de sécurité trouvée(s)"
    echo "⚠️  $WARNINGS avertissement(s)"
    echo ""
    echo "🛑 NE PAS DÉPLOYER en l'état !"
    echo ""
    echo "🔧 Actions requises:"
    echo "   • Corrigez toutes les erreurs de sécurité"
    echo "   • Rebuildez avec des variables d'environnement propres"
    echo "   • Relancez cette vérification"
    echo ""
    exit 1
fi