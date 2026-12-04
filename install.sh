#!/usr/bin/env bash
set -Eeuo pipefail
REPO='https://github.com/SherlookHolmz/Site-love.git'
APP='/opt/sogol-date'
SERVICE='sogol-date'
info(){ printf '\n[•] %s\n' "$*"; }
fail(){ echo "[خطا] $*" >&2; exit 1; }
[[ $EUID -eq 0 ]] || fail 'با root اجرا کن: sudo bash install.sh'
command -v apt-get >/dev/null || fail 'این نصب‌کننده برای Ubuntu/Debian است.'

echo '🌷 نصب‌کننده Sogol Date v1.3'
echo 'توکن فقط روی سرور و داخل فایل .env ذخیره می‌شود؛ آن را در GitHub قرار نمی‌دهیم.'
read -r -s -p 'توکن ربات از BotFather: ' TOKEN; echo
[[ "$TOKEN" =~ ^[0-9]+:[A-Za-z0-9_-]+$ ]] || fail 'فرمت توکن معتبر نیست.'
read -r -p 'Chat ID عددی: ' CHAT_ID
[[ "$CHAT_ID" =~ ^-?[0-9]+$ ]] || fail 'Chat ID باید عددی باشد.'
read -r -p 'دامنه (اختیاری؛ برای استفاده با IP خالی بگذار): ' DOMAIN
DOMAIN="${DOMAIN,,}"
if [[ -n "$DOMAIN" ]]; then [[ "$DOMAIN" =~ ^[a-z0-9.-]+$ && "$DOMAIN" != .* && "$DOMAIN" != *..* ]] || fail 'دامنه معتبر نیست.'; fi
EMAIL=''
if [[ -n "$DOMAIN" ]]; then read -r -p 'ایمیل برای HTTPS خودکار (اختیاری): ' EMAIL; fi

export DEBIAN_FRONTEND=noninteractive
info 'نصب پیش‌نیازها...'
apt-get update -y
apt-get install -y ca-certificates curl git nginx unzip
if ! command -v node >/dev/null || ! node -e 'process.exit(+process.versions.node.split(".")[0]>=18?0:1)'; then
  curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
  apt-get install -y nodejs
fi
node -e 'process.exit(+process.versions.node.split(".")[0]>=18?0:1)' || fail 'Node.js 18+ لازم است.'

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
info 'دریافت پروژه از GitHub...'
# اگر آرشیو سالم را دستی در /root قرار داده باشی، همان را ترجیح بده.
if [[ -s /root/sogol-date-site-v1.3.zip ]]; then
  info 'استفاده از آرشیو ZIP بارگذاری‌شده به‌صورت دستی...'
  cp /root/sogol-date-site-v1.3.zip "$TMP/site.zip"
else
  git clone --depth 1 "$REPO" "$TMP/repo"
  compgen -G "$TMP/repo/sogol-date-site.part-*" >/dev/null || fail 'فایل‌های بسته در مخزن پیدا نشدند.'
  cat "$TMP"/repo/sogol-date-site.part-* | base64 -d > "$TMP/site.zip"
fi
unzip -tq "$TMP/site.zip" >/dev/null || fail 'آرشیو ZIP خراب است. فایل سالم را با نام /root/sogol-date-site-v1.3.zip بارگذاری کن و دوباره نصب را اجرا کن.'
unzip -oq "$TMP/site.zip" -d "$TMP/unpack"
[[ -f "$TMP/unpack/sogol-date-site/server.js" ]] || fail 'بسته پروژه معتبر نیست.'
mkdir -p "$APP"
cp -a "$TMP/unpack/sogol-date-site/." "$APP/"
id sogoldate >/dev/null 2>&1 || useradd --system --home-dir "$APP" --shell /usr/sbin/nologin sogoldate
HOST='0.0.0.0'; [[ -n "$DOMAIN" ]] && HOST='127.0.0.1'
cat > "$APP/.env" <<ENV
TELEGRAM_BOT_TOKEN=$TOKEN
TELEGRAM_CHAT_ID=$CHAT_ID
HOST=$HOST
PORT=3000
APP_TIMEZONE=Europe/Istanbul
ENV
chmod 600 "$APP/.env"
chown -R sogoldate:sogoldate "$APP"; chmod 700 "$APP"
info 'اجرای تست‌ها...'
(cd "$APP" && npm test)
NODE="$(command -v node)"
cat > "/etc/systemd/system/$SERVICE.service" <<UNIT
[Unit]
Description=Sogol Date Website
Wants=network-online.target
After=network-online.target
[Service]
Type=simple
User=sogoldate
Group=sogoldate
WorkingDirectory=$APP
EnvironmentFile=$APP/.env
Environment=NODE_ENV=production
ExecStart=$NODE $APP/server.js
Restart=on-failure
RestartSec=3
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=full
ProtectHome=true
ReadWritePaths=$APP
[Install]
WantedBy=multi-user.target
UNIT

if [[ -n "$DOMAIN" ]]; then
  cat > /etc/nginx/sites-available/sogol-date <<NGINX
server {
 listen 80;
 listen [::]:80;
 server_name $DOMAIN;
 client_max_body_size 16k;
 location / {
  proxy_pass http://127.0.0.1:3000;
  proxy_http_version 1.1;
  proxy_set_header Host \$host;
  proxy_set_header X-Real-IP \$remote_addr;
  proxy_set_header X-Forwarded-For \$remote_addr;
  proxy_set_header X-Forwarded-Proto \$scheme;
  proxy_connect_timeout 5s;
  proxy_send_timeout 15s;
  proxy_read_timeout 20s;
 }
}
NGINX
  ln -sfn /etc/nginx/sites-available/sogol-date /etc/nginx/sites-enabled/sogol-date
  if command -v ufw >/dev/null && ufw status 2>/dev/null | grep -q 'Status: active'; then ufw allow 'Nginx Full' >/dev/null || true; fi
  nginx -t
  systemctl enable --now nginx; systemctl reload nginx
  URL="http://$DOMAIN"
  if [[ -n "$EMAIL" ]]; then
    apt-get install -y certbot python3-certbot-nginx
    if certbot --nginx --non-interactive --agree-tos --redirect -m "$EMAIL" -d "$DOMAIN"; then URL="https://$DOMAIN"; else echo '[هشدار] صدور HTTPS ناموفق بود؛ DNS و پورت‌های 80/443 را بررسی کن.'; fi
  fi
else
  URL="http://$(hostname -I | awk '{print $1}'):3000"
  if command -v ufw >/dev/null && ufw status 2>/dev/null | grep -q 'Status: active'; then ufw allow 3000/tcp >/dev/null || true; fi
fi
systemctl daemon-reload
systemctl enable --now "$SERVICE"
echo; echo "✅ نصب انجام شد: $URL"
echo 'وضعیت: systemctl status sogol-date'
echo 'لاگ: journalctl -u sogol-date -f'
echo 'سلامت: curl http://127.0.0.1:3000/api/health'
echo 'نکته: برای دامنه، DNS باید پیش از نصب به IP سرور اشاره کند؛ برای IP، پورت 3000 را در فایروال ارائه‌دهنده باز کن.'
