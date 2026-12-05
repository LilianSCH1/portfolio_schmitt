#!/usr/bin/env bash
# Exécuté sur le VPS (en root) par GitHub Actions, après le rsync des fichiers
# dans /home/portfolio/app.
set -euo pipefail

APP_DIR=/home/portfolio/app
APP_USER=portfolio
NGINX_CONF=/etc/nginx/sites-available/portfolio.conf

chown -R "$APP_USER:$APP_USER" "$APP_DIR"

# Nginx : n'installer et recharger que si la config du dépôt a changé
if ! cmp -s "$APP_DIR/deploy/nginx/portfolio.conf" "$NGINX_CONF"; then
  cp "$NGINX_CONF" "$NGINX_CONF.bak"
  cp "$APP_DIR/deploy/nginx/portfolio.conf" "$NGINX_CONF"
  if nginx -t; then
    systemctl reload nginx
    echo "Nginx : configuration mise à jour"
  else
    mv "$NGINX_CONF.bak" "$NGINX_CONF"
    echo "Nginx : configuration invalide, ancienne version restaurée" >&2
    exit 1
  fi
fi

# Nginx sert directement public/ : rien à redémarrer, les nouveaux fichiers
# sont servis dès le rsync. La vérification HTTP est faite par le workflow.
if [ ! -f "$APP_DIR/public/portfolio.html" ]; then
  echo "public/portfolio.html introuvable dans $APP_DIR" >&2
  exit 1
fi
echo "Portfolio déployé"
