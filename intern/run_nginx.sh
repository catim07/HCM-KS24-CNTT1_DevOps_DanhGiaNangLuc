#!/bin/sh
# Mục 4.1.2 – chạy trang tĩnh bằng image nginx có sẵn.
# Script chạy được nhiều lần liên tiếp mà không lỗi.
set -e

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

docker rm -f trang-gioi-thieu 2>/dev/null || true

docker run -d \
  --name trang-gioi-thieu \
  --restart unless-stopped \
  -p 8082:80 \
  -v "$SCRIPT_DIR/site:/usr/share/nginx/html:ro" \
  nginx:1.27-alpine
