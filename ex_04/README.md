# Bài 4 (SS11): Tối ưu hóa và Reload cấu hình không gián đoạn

## 1. File cấu hình Nginx tối ưu (`default.conf`)

Xem file cấu hình hoàn chỉnh tại: [`default.conf`](./default.conf) và script kiểm tra/reload an toàn tại [`deploy-reload.sh`](./deploy-reload.sh).

```nginx
server {
    listen 80;
    listen [::]:80;

    server_name domain.com www.domain.com;

    # 1. Nâng giới hạn upload lên 10MB (mặc định của Nginx chỉ là 1MB)
    client_max_body_size 10M;

    # 2. Bật nén Gzip cho các tài nguyên văn bản (HTML, CSS, JS, JSON...)
    gzip on;
    gzip_vary on;
    gzip_proxied any;
    gzip_comp_level 6;
    gzip_min_length 1024;
    gzip_types
        text/plain
        text/css
        text/xml
        application/json
        application/javascript
        application/x-javascript
        application/xml
        application/xml+rss
        image/svg+xml;

    location /api/ {
        proxy_pass http://localhost:8080;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
    }
}
```

### Giải thích cấu hình tối ưu:
1. **`client_max_body_size 10M;`:** Mặc định Nginx giới hạn kích thước body request là `1M`, khiến ảnh Avatar 3MB bị chặn với lỗi **`413 Request Entity Too Large`**. Nâng lên `10M` giúp người dùng upload file tối đa 10MB bình thường.
2. **Block `gzip`:**
   - `gzip on;`: Kích hoạt nén Gzip (mặc định đã bao gồm nén `text/html`, nên không liệt kê lại `text/html` trong `gzip_types` để tránh cảnh báo trùng MIME type).
   - `gzip_comp_level 6;`: Mức nén cân bằng tối ưu giữa tỉ lệ giảm dung lượng (~70%) và tải CPU.
   - `gzip_min_length 1024;`: Chỉ nén file có kích thước $\ge 1\text{KB}$ (file nhỏ hơn nén không hiệu quả).
   - `gzip_vary on;` & `gzip_proxied any;`: Thêm header `Vary: Accept-Encoding` và nén cả phản hồi qua proxy.
   - `gzip_types`: Nén CSS, JS, JSON, XML, SVG trước khi truyền qua mạng.

---

## 2. Trả lời câu hỏi bẫy: `systemctl reload nginx` vs `systemctl restart nginx` trên Production

### Lệnh BẮT BUỘC phải gõ trước tiên:
```bash
sudo nginx -t
```
* Kiểm tra toàn bộ cú pháp file cấu hình, đường dẫn chứng chỉ SSL và quyền đọc file **mà không làm ảnh hưởng** tới các tiến trình Nginx đang phục vụ khách hàng. Chỉ chạy bước tiếp theo khi thấy:
  `syntax is ok` và `test is successful`.

### Trên Production dùng lệnh nào?
👉 **Bắt buộc dùng:** `sudo systemctl reload nginx` (**KHÔNG** dùng `restart`).

### Sự khác biệt chí mạng đối với trải nghiệm khách hàng:

| Tiêu chí | `sudo systemctl reload nginx` (Khuyên dùng) | `sudo systemctl restart nginx` (Nguy hiểm) |
| :--- | :--- | :--- |
| **Cơ chế hoạt động** | Gửi tín hiệu `SIGHUP` tới tiến trình Master. Master kiểm tra config mới, **khởi tạo các Worker mới** nhận request mới, đồng thời giữ Worker cũ tiếp tục xử lý nốt các request đang dở rồi mới tắt êm (**graceful shutdown**). | **Tiêu diệt (kill)** toàn bộ tiến trình Master và Worker đang chạy rồi mới khởi động lại tiến trình mới từ đầu. |
| **Khách hàng đang online** | **Zero-downtime (0 giây gián đoạn):** Không bị rớt kết nối, không bị lỗi trang trắng hay đứt file đang tải. | **Ngắt kết nối hàng loạt:** Mọi khách hàng đang thanh toán, gọi API, tải file sẽ bị đứt kết nối giữa chừng (`Connection reset` / `502`). |
| **Rủi ro khi file config bị sai** | Master từ chối nạp config lỗi và **giữ nguyên hệ thống cũ tiếp tục chạy bình thường**. | Nginx tắt hẳn rồi khởi động lại thất bại $\rightarrow$ **Sập toàn bộ website (Downtime)**. |

### Quy trình chuẩn trên Production:
```bash
sudo nginx -t && sudo systemctl reload nginx
```
