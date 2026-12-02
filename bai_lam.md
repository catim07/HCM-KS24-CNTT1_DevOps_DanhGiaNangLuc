# Bài làm DevOps – ShopLite

Họ tên: Lê Thanh Cường
Mã sinh viên: N24DTCN009
Lớp: HCM-KS24-CNTT1
Repository: https://github.com/catim07/HCM-KS24-CNTT1_DevOps_DanhGiaNangLuc

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [x] 4.1.1 Git  - [x] 4.1.2 Nginx  - [x] 4.1.3 PostgreSQL
- [x] 4.2.1 Dockerfile  - [x] 4.2.2 docker-compose  - [x] 4.2.3 CI

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | Container `db` thoát ngay khi khởi động, log `docker compose -f junior/docker-compose.yml logs db` báo `Error: Database is uninitialized and superuser password is not specified` | `junior/docker-compose.yml` dùng `${POSTGRES_PASSWORD}` nhưng tệp `junior/.env.example` định nghĩa khoá `DB_PASSWORD` | Đổi `POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}` thành `POSTGRES_PASSWORD: ${DB_PASSWORD}` trong `junior/docker-compose.yml` | `docker compose -f junior/docker-compose.yml ps` và `docker compose -f junior/docker-compose.yml logs db` |
| 2 | Container `app` không kết nối được CSDL, log `logs app` báo `UnknownHostException: postgres` | Dịch vụ PostgreSQL trong compose tên là `db` nhưng `app` cấu hình `DB_HOST: postgres` | Đổi `DB_HOST: postgres` thành `DB_HOST: db` (và thêm `DB_PORT: 5432`) trong `junior/docker-compose.yml` | `curl -s http://localhost:8080/actuator/health` trả `db: UP` |
| 3 | Container `proxy` khởi động lỗi ngay, log `logs proxy` báo `nginx: [emerg] "server" directive is not allowed here in /etc/nginx/nginx.conf:1` | Tệp `junior/nginx/default.conf` chỉ chứa block `server { ... }` nhưng bị gắn đè vào `/etc/nginx/nginx.conf` thay vì thư mục `conf.d` | Đổi đường dẫn mount thành `./nginx/default.conf:/etc/nginx/conf.d/default.conf:ro` | `docker compose -f junior/docker-compose.yml logs proxy` không còn lỗi cấu hình |
| 4 | Nginx báo `host not found in upstream "shop-app"` hoặc trả 502 Bad Gateway | Trong `junior/nginx/default.conf`, `proxy_pass` trỏ tới `http://shop-app:8080` trong khi tên dịch vụ trong compose là `app` | Đổi `proxy_pass http://shop-app:8080;` thành `proxy_pass http://app:8080;` | `curl -i http://localhost:8080/api/products` trả HTTP 200 |
| 5 | Khi chạy trên volume trống, `app` khởi động trước khi PostgreSQL sẵn sàng nên bị lỗi kết nối và phải khởi động lại; không có trạng thái `healthy` | Thiếu `healthcheck` cho `db` và `app`; `depends_on` chỉ chờ container chạy chứ không chờ `service_healthy` | Thêm `healthcheck` (`pg_isready` cho `db`, `wget /actuator/health` cho `app`), dùng `condition: service_healthy` cho `app` và `proxy`, thêm `restart: unless-stopped` và giới hạn bộ nhớ `512M` cho `app` | `docker compose -f junior/docker-compose.yml down -v && docker compose -f junior/docker-compose.yml up -d --build && docker compose -f junior/docker-compose.yml ps` (kiểm tra cả `db` và `app` đều `healthy`, `RestartCount` của `app` bằng 0) |

### Pipeline phát hành (release.yml): lỗi đã sửa

1. **Sai sự kiện kích hoạt (`branches` thay vì `tags`)**: Hiện tượng là khi push tag `release-1` thì workflow không chạy. Nguyên nhân do `on.push` khai báo `branches: ['release-*']`. Đã sửa thành `tags: ['release-*']`.
2. **Thiếu quyền `packages: write`**: Hiện tượng là bước đẩy image lên `ghcr.io` bị từ chối quyền (`permission_denied`). Đã thêm `permissions: { contents: read, packages: write }`.
3. **Sai phiên bản Java (11 thay vì 17)**: Dự án `app/build.gradle` yêu cầu JDK 17 nên `./gradlew test` báo lỗi toolchain. Đã sửa `java-version: '17'` và thêm cache Gradle với `gradle/actions/setup-gradle@v4`.
4. **Sai thư mục làm việc khi chạy `./gradlew test`**: Chạy ở thư mục gốc nên báo `./gradlew: No such file or directory`. Đã đặt `working-directory: app` và `chmod +x gradlew`.
5. **Sai Docker build context (`.` thay vì `./app`)**: Không tìm thấy `Dockerfile`. Đã sửa `context: ./app`.
6. **Chuẩn hoá chữ thường cho tên chủ repo & bổ sung tiêu chí nâng cao**: Chuyển `github.repository_owner` sang chữ thường, tách job `test` và job `image` (`needs: test`) để chỉ đẩy image khi test xanh, gắn thêm tag `latest`, và truyền `build-args: APP_VERSION=${{ github.ref_name }}` để `GET /api/version` trả đúng tên tag.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Mình chạy `docker compose -f junior/docker-compose.yml up` bị lỗi ở cả db lẫn nginx, gửi log và file compose hỏi xem sai ở đâu | AI chỉ ra mấy chỗ sai: db lấy nhầm biến `POSTGRES_PASSWORD` thay vì `DB_PASSWORD`, app trỏ `DB_HOST: postgres` không đúng tên service `db`, nginx mount đè lên `/etc/nginx/nginx.conf`, và `proxy_pass` ghi `shop-app` | Giữ hết mấy chỗ sửa này vì mình kiểm tra lại file `junior/.env.example` và log container thấy đúng lỗi thật, sửa xong cả 3 service chạy lên bình thường |
| 2 | Hỏi cách viết healthcheck cho postgres và app Spring Boot để app đợi db chạy xong hẳn mới khởi động, với giới hạn RAM cho app | AI đưa mẫu dùng `pg_isready` cho db, dùng `curl -f http://localhost:8080/actuator/health` cho app, `depends_on` kiểu `service_healthy`, và thêm `deploy.resources.limits.memory: 512M` | Giữ `pg_isready`, `service_healthy` và mức RAM `512M`. Bỏ `curl` ở healthcheck của app, sửa lại thành `wget -qO-` kèm `grep` vì mình chạy thử trong image `eclipse-temurin:17-jre-alpine` thì không có sẵn `curl`, chỉ có `wget` |
| 3 | Hỏi sao push tag `release-1` mà workflow `release.yml` không chạy, nhờ xem luôn file còn lỗi gì nữa không | AI bảo sửa `branches` thành `tags`, thêm quyền `packages: write`, nâng Java lên 17, thêm `working-directory: app` cho bước test, đổi Docker `context` sang `./app`, tách job `test` với `needs: test`, thêm tag `latest` và `build-args` cho `APP_VERSION` | Giữ các phần sửa lỗi đó vì đúng với cấu trúc project của mình; mình có thêm bước đổi `github.repository_owner` sang chữ thường bằng `tr` cho chắc ăn khi đẩy lên GHCR, và bỏ bớt phần cache Docker phức tạp AI gợi ý thêm vì không cần thiết cho bài này |
