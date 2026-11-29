#!/bin/bash
# ==============================================================================
# Script: deploy-reload.sh (Exercise 04 - SS11)
# Mô tả : Kiểm tra cú pháp cấu hình Nginx trước tiên (nginx -t), sau đó reload
#         không gián đoạn (Zero-downtime) trên môi trường Production.
# Chạy  : sudo bash deploy-reload.sh
# ==============================================================================
set -euo pipefail

echo "=== [1/3] Kiểm tra cú pháp file cấu hình Nginx (bắt buộc chạy trước!) ==="
nginx -t

echo "=== [2/3] Reload cấu hình Nginx (Zero-downtime, không ngắt kết nối khách hàng) ==="
systemctl reload nginx

echo "=== [3/3] Kiểm tra trạng thái dịch vụ Nginx ==="
systemctl status nginx --no-pager
