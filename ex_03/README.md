# Bài 3 (SS11): Bảo mật bằng HTTPS với Let's Encrypt

## 1. Chuỗi lệnh cài đặt `certbot` & `python3-certbot-nginx` trên Ubuntu

```bash
# Cập nhật danh sách gói và cài đặt Certbot kèm plugin tích hợp Nginx
sudo apt-get update
sudo apt-get install -y certbot python3-certbot-nginx
```

---

## 2. Lệnh cấp phát SSL tự động cho `api.my-ecommerce.com` & cấu hình Nginx

*(Điều kiện tiên quyết: Bản ghi DNS `A` của `api.my-ecommerce.com` đã trỏ về IP Public VPS và Firewall đã mở cổng `80`, `443`).*

```bash
sudo certbot --nginx -d api.my-ecommerce.com --redirect
```

* `--nginx`: Certbot tự động đọc file cấu hình Nginx, xác thực tên miền qua HTTP-01 challenge, tải chứng chỉ về `/etc/letsencrypt/live/api.my-ecommerce.com/` và chèn block SSL `443` vào file config.
* `--redirect`: Tự động thêm block `return 301 https://$host$request_uri;` ở cổng `80` để chuyển hướng toàn bộ HTTP sang HTTPS.

*(Script tự động hóa đầy đủ được lưu tại: [`setup-ssl.sh`](./setup-ssl.sh)).*

---

## 3. Mẫu cấu hình Nginx viết tay cho HTTPS (Port `443`)

Xem file cấu hình hoàn chỉnh tại: [`api.my-ecommerce.com.conf`](./api.my-ecommerce.com.conf)

```nginx
# Block 1: Redirect HTTP (80) -> HTTPS (443)
server {
    listen 80;
    listen [::]:80;

    server_name api.my-ecommerce.com;

    return 301 https://$host$request_uri;
}

# Block 2: HTTPS Server (443)
server {
    listen 443 ssl;
    listen [::]:443 ssl;
    http2 on;

    server_name api.my-ecommerce.com;

    # Trỏ tới Public Certificate Chain và Private Key của Let's Encrypt
    ssl_certificate /etc/letsencrypt/live/api.my-ecommerce.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/api.my-ecommerce.com/privkey.pem;

    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;

    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;

    location / {
        proxy_pass http://localhost:8080;
        proxy_http_version 1.1;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

* **`ssl_certificate` (`fullchain.pem`):** Chứa chứng chỉ SSL của domain kèm Intermediate CA certificates giúp trình duyệt xác minh chuỗi tin cậy.
* **`ssl_certificate_key` (`privkey.pem`):** Chứa khóa bí mật (Private Key) dùng để giải mã phiên TLS (cần bảo mật tuyệt đối).

---

## 4. Trả lời câu hỏi bẫy: Tự động gia hạn (Renew) chứng chỉ Let's Encrypt 90 ngày trên Linux

Chứng chỉ Let's Encrypt có thời hạn **90 ngày** (Certbot sẽ tự động gia hạn khi chứng chỉ còn dưới 30 ngày). Trên Linux Ubuntu có 2 cách thiết lập:

### Cách 1: Kiểm tra Systemd Timer mặc định (Khuyên dùng trên Ubuntu hiện đại)
Khi cài gói `certbot` qua `apt`, Ubuntu tự động tạo sẵn `certbot.timer` chạy 2 lần/ngày:
```bash
# Kiểm tra trạng thái timer tự động gia hạn
sudo systemctl status certbot.timer
sudo systemctl list-timers | grep certbot
```

### Cách 2: Thiết lập bằng Cronjob (`crontab`)
Mở trình chỉnh sửa crontab của `root` (`sudo crontab -e`) và thêm lịch chạy kiểm tra lúc 03:00 sáng mỗi ngày, đồng thời reload Nginx sau khi gia hạn thành công:
```cron
0 3 * * * /usr/bin/certbot renew --quiet --deploy-hook "systemctl reload nginx"
```
* **`--quiet`**: Không xuất log dư thừa nếu chưa cần gia hạn.
* **`--deploy-hook "systemctl reload nginx"`**: Chỉ reload Nginx (zero-downtime) khi có chứng chỉ mới được cấp, giúp Nginx nạp chứng chỉ mới ngay lập tức.

### Kiểm thử gia hạn giả lập (`--dry-run`)
```bash
sudo certbot renew --dry-run
```
*(Lệnh này mô phỏng quá trình gia hạn mà không làm ảnh hưởng chứng chỉ đang chạy, xác nhận pipeline renew hoạt động không lỗi).*
