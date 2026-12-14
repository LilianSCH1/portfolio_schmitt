#!/usr/bin/env bash
# Exécuté par GitHub Actions avant l'envoi des fichiers (jamais en local).
#
# Cloudflare (géré par l'hébergeur, zone neoheberg.fr) garde CSS, JS, PDF,
# images et polices en cache plusieurs jours, et on ne peut pas le vider.
# On ajoute donc ?v=<version> à chaque lien vers ces fichiers : à chaque
# déploiement les adresses changent et les fichiers à jour sont servis.
# Les pages HTML ne sont pas mises en cache par Cloudflare, elles portent
# donc toujours les bons liens.
#
# Usage : deploy/cache-bust.sh <dossier public> <version>
set -euo pipefail

PUBLIC_DIR=${1:?dossier public manquant}
VERSION=${2:?version manquante}
[[ "$VERSION" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "Version invalide : $VERSION" >&2; exit 1; }
export VERSION

EXT='css|js|pdf|png|jpe?g|gif|webp|svg|ico|mp4|woff2'

# Pages : src, href, poster et data-preview qui pointent vers assets/
find "$PUBLIC_DIR" -maxdepth 1 -name '*.html' -print0 | xargs -0 perl -pi -e '
  s{\b((?:src|href|poster|data-preview)="/?assets/[^"?#]+\.(?:'"$EXT"'))(?=["#])}{$1?v=$ENV{VERSION}}gi
'

# Feuilles de style : @import url(...) et url(...) relatifs
find "$PUBLIC_DIR/assets/css" -name '*.css' -print0 | xargs -0 perl -pi -e '
  s{url\((["\x27]?)(?!data:|https?:|//)([^"\x27)?#]+\.(?:'"$EXT"'))\1\)}{url($1$2?v=$ENV{VERSION}$1)}gi
'

# Scripts : imports de modules relatifs
find "$PUBLIC_DIR/assets/js" -name '*.js' -print0 | xargs -0 perl -pi -e '
  s{(\bfrom\s*|\bimport\s*\(\s*)(["\x27])(\.{1,2}/[^"\x27?]+\.js)\2}{$1$2$3?v=$ENV{VERSION}$2}g
'

echo "Liens versionnés avec ?v=$VERSION"
