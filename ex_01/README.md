# Bài 1 (SS11): Cấu hình Nginx Reverse Proxy Cơ Bản

## 1. File cấu hình Nginx (`/etc/nginx/sites-available/default`)

Xem tệp cấu hình đầy đủ tại: [`default.conf`](./default.conf)

```nginx
server {
    listen 80;
    listen [::]:80;

    server_name domain.com www.domain.com;

    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
    }
}
```

### Cách kích hoạt trên Ubuntu VPS
```bash
# 1. Copy cấu hình vào sites-available và tạo symlink sang sites-enabled (nếu chưa có)
sudo cp default.conf /etc/nginx/sites-available/default
sudo ln -sf /etc/nginx/sites-available/default /etc/nginx/sites-enabled/default

# 2. Kiểm tra cú pháp và reload Nginx
sudo nginx -t
sudo systemctl reload nginx
```

---

## 2. Giải thích khái niệm Reverse Proxy & chỉ thị `proxy_pass`

* **Reverse Proxy (Proxy ngược):** Là máy chủ trung gian đứng trước các ứng dụng backend/frontend nội bộ. Người dùng chỉ cần truy cập vào cổng chuẩn HTTP (`80`) hoặc HTTPS (`443`) của Nginx (`http://domain.com`), không cần biết hoặc mở trực tiếp các cổng nội bộ như `3000` ra ngoài Internet. Điều này giúp che giấu kiến trúc nội bộ, dễ gắn SSL tập trung và cân bằng tải.
* **Chỉ thị `proxy_pass http://localhost:3000;`:** Ra lệnh cho Nginx chuyển tiếp (forward) toàn bộ HTTP request nhận được ở `location /` (cổng `80`) tới ứng dụng React đang lắng nghe tại địa chỉ nội bộ `localhost:3000`, nhận phản hồi từ ứng dụng đó rồi trả lại cho trình duyệt của khách hàng.
* **Các header đi kèm (`Upgrade`, `Connection`, `Host`):** Hỗ trợ giao thức HTTP/1.1, WebSocket (hữu ích cho React dev server / hot reload hoặc realtime socket) và giữ nguyên tên miền gốc client gọi lên.

---

## 3. Trả lời câu hỏi bẫy: Nếu ứng dụng React ở port `3000` bị sập, Nginx sẽ trả về lỗi HTTP Code nào?

* **Mã lỗi HTTP trả về:** **`502 Bad Gateway`**
* **Giải thích nguyên nhân:**
  1. Khi ứng dụng React trên cổng `3000` bị tắt/sập, tiến trình không còn lắng nghe tại `127.0.0.1:3000`.
  2. Nginx đóng vai trò là Gateway/Proxy mở kết nối TCP tới upstream `localhost:3000` nhưng bị hệ điều hành từ chối ngay lập tức (`connect() failed (111: Connection refused) while connecting to upstream`).
  3. Vì Nginx hoạt động bình thường nhưng không nhận được phản hồi hợp lệ từ máy chủ upstream phía sau, Nginx trả về cho client mã trạng thái **`502 Bad Gateway`**.
  4. *(Phân biệt nhanh với `504 Gateway Timeout`: `502` xảy ra khi upstream chết/từ chối kết nối hoặc trả dữ liệu lỗi, còn `504` xảy ra khi kết nối được tới upstream nhưng upstream xử lý quá chậm vượt quá thời gian chờ `proxy_read_timeout`).*
