# Homework Session 11 - Nginx Reverse Proxy, Path Routing, HTTPS & Production Optimization

Kho lưu trữ bài tập thực hành **Session 11 - DevOps** (triển khai Nginx Reverse Proxy, định tuyến API Gateway, bảo mật HTTPS với Let's Encrypt/Certbot và tối ưu hóa Zero-downtime Reload).

---

## Danh Mục Bài Tập

| Bài tập | Nội dung chính | Thư mục | Tệp nộp chính | Trạng thái |
| :--- | :--- | :--- | :--- | :---: |
| **Bài 1** | Cấu hình Nginx Reverse Proxy cơ bản (Port `80` $\rightarrow$ `localhost:3000`) & lỗi `502` | [`ex_01/`](ex_01/) | [`default.conf`](ex_01/default.conf), [`README.md`](ex_01/README.md) | Hoàn thành |
| **Bài 2** | Định tuyến Path-based (`/api/` $\rightarrow$ `:8080`, `/` $\rightarrow$ `:3000`) & `X-Forwarded-For` | [`ex_02/`](ex_02/) | [`default.conf`](ex_02/default.conf), [`README.md`](ex_02/README.md) | Hoàn thành |
| **Bài 3** | Tích hợp HTTPS Let's Encrypt (`Certbot`), Redirect 80 $\rightarrow$ 443 & Auto-renew 90 ngày | [`ex_03/`](ex_03/) | [`api.my-ecommerce.com.conf`](ex_03/api.my-ecommerce.com.conf), [`setup-ssl.sh`](ex_03/setup-ssl.sh), [`README.md`](ex_03/README.md) | Hoàn thành |
| **Bài 4** | Tối ưu `client_max_body_size 10M`, `gzip` & Zero-downtime `nginx -t` + `reload` | [`ex_04/`](ex_04/) | [`default.conf`](ex_04/default.conf), [`deploy-reload.sh`](ex_04/deploy-reload.sh), [`README.md`](ex_04/README.md) | Hoàn thành |

---

## Tóm tắt trọng tâm từng bài

1. **Bài 1 ([`ex_01/`](ex_01/)):** Cấu hình `proxy_pass http://localhost:3000;`; nếu ứng dụng React ở port `3000` bị sập, Nginx trả về **`502 Bad Gateway`**.
2. **Bài 2 ([`ex_02/`](ex_02/)):** Tách 2 block `location /api/` và `location /`; nếu thiếu `X-Forwarded-For`, Backend chỉ nhìn thấy IP của Nginx (**`127.0.0.1`**).
3. **Bài 3 ([`ex_03/`](ex_03/)):** Cài `certbot` + `python3-certbot-nginx`, chạy `certbot --nginx -d api.my-ecommerce.com --redirect`, và tự động gia hạn bằng `certbot.timer` (systemd) hoặc `crontab` + `--deploy-hook "systemctl reload nginx"`.
4. **Bài 4 ([`ex_04/`](ex_04/)):** Nâng `client_max_body_size 10M;`, bật nén `gzip`, kiểm tra cú pháp bằng `sudo nginx -t` trước tiên và dùng `sudo systemctl reload nginx` để không làm rớt kết nối khách hàng đang online.
