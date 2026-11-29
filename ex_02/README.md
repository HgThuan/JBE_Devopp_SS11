# Bài 2 (SS11): Định tuyến Request đến API Gateway (Path-based Routing)

## 1. File cấu hình Nginx (`/etc/nginx/sites-available/default`)

Xem tệp cấu hình đầy đủ tại: [`default.conf`](./default.conf)

```nginx
server {
    listen 80;
    listen [::]:80;

    server_name domain.com www.domain.com;

    # Block 1: Request bắt đầu bằng /api/ -> Backend API Gateway (:8080)
    location /api/ {
        proxy_pass http://localhost:8080;
        proxy_http_version 1.1;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # Block 2: Các request còn lại -> Frontend React (:3000)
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

---

## 2. Cơ chế định tuyến & Ý nghĩa các Header

* **Longest-Prefix Matching (So khớp tiền tố dài nhất):** Khi client gửi `GET /api/products`, Nginx so sánh cả `/api/` và `/` rồi ưu tiên chọn `location /api/` vì có tiền tố dài hơn và khớp chính xác hơn; các đường dẫn như `/`, `/about`, `/products` sẽ rơi vào `location /`.
* **Giữ nguyên đường dẫn `/api/` với `proxy_pass http://localhost:8080;`:** Do không đặt dấu `/` ở cuối URL đích, đường dẫn `/api/products` được giữ nguyên vẹn khi chuyển sang API Gateway (`http://localhost:8080/api/products`). *(Nếu viết `http://localhost:8080/;` có dấu `/` cuối thì Nginx sẽ cắt bỏ `/api/`)*.
* **Các Header quan trọng:**
  - `Host $host`: Giữ nguyên tên miền gốc mà trình duyệt đã gọi.
  - `X-Real-IP $remote_addr`: Chuyển địa chỉ IP thực của người dùng tới Backend.
  - `X-Forwarded-For $proxy_add_x_forwarded_for`: Ghi nối chuỗi các IP mà request đã đi qua (IP client gốc + IP các proxy trung gian).
  - `X-Forwarded-Proto $scheme`: Cho Backend biết client ban đầu kết nối bằng `http` hay `https`.

---

## 3. Trả lời câu hỏi bẫy: Tại sao phải truyền Header `X-Forwarded-For`? Nếu không truyền, Backend sẽ thấy IP của ai?

* **Nếu không truyền `X-Forwarded-For` (và `X-Real-IP`):**
  Backend API Gateway chỉ tiếp nhận kết nối TCP trực tiếp từ Nginx đang chạy trên cùng máy chủ, nên với mọi request từ mọi khách hàng khác nhau, Backend sẽ **chỉ nhìn thấy IP của chính Nginx (`127.0.0.1`)**.
* **Hậu quả nghiêm trọng nếu thiếu `X-Forwarded-For`:**
  1. **Sai lệch nhật ký bảo mật (Audit Logs):** Toàn bộ truy cập hoặc hành vi tấn công đều ghi nhận IP nguồn là `127.0.0.1`, không thể truy vết IP kẻ tấn công thực sự.
  2. **Lỗi cơ chế Rate Limiting / Chống DDoS:** Nếu API Gateway giới hạn số request theo IP, một người spam có thể khiến Backend hiểu nhầm là `127.0.0.1` vượt ngưỡng và chặn toàn bộ người dùng khác.
  3. **Mất khả năng phân tích địa lý / kiểm soát truy cập (GeoIP / IP Whitelist):** Không phân biệt được quốc gia hoặc dải IP thực của người dùng cuối.
* **Cách biến `$proxy_add_x_forwarded_for` hoạt động:** Nếu request đã có sẵn header `X-Forwarded-For`, Nginx tự động nối thêm `$remote_addr` (IP client kết nối tới Nginx) vào cuối danh sách; nếu chưa có, nó khởi tạo bằng chính `$remote_addr`.
