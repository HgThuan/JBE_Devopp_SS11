#!/bin/bash
# ==============================================================================
# Script: setup-ssl.sh (Exercise 03 - SS11)
# Mô tả : Cài đặt Certbot, cấp phát chứng chỉ SSL Let's Encrypt cho domain
#         api.my-ecommerce.com, cấu hình Nginx & kiểm tra gia hạn tự động.
# Yêu cầu: Domain api.my-ecommerce.com đã trỏ DNS (A record) về IP Public VPS
#          và tường lửa đã mở cổng 80, 443.
# Chạy   : sudo bash setup-ssl.sh
# ==============================================================================
set -euo pipefail

DOMAIN="api.my-ecommerce.com"

echo "=== [1/4] Cài đặt Certbot và plugin python3-certbot-nginx ==="
apt-get update
apt-get install -y certbot python3-certbot-nginx

echo "=== [2/4] Cấp phát chứng chỉ SSL và tự động cấu hình Nginx (kèm redirect HTTPS) ==="
certbot --nginx -d "$DOMAIN" --redirect

echo "=== [3/4] Kiểm tra thử quy trình gia hạn chứng chỉ (dry-run) ==="
certbot renew --dry-run

echo "=== [4/4] Kiểm tra systemd timer tự động gia hạn ==="
systemctl list-timers | grep certbot || true
echo "Nếu dùng cron thủ công, thêm dòng sau vào crontab (sudo crontab -e):"
echo '0 3 * * * /usr/bin/certbot renew --quiet --deploy-hook "systemctl reload nginx"'
