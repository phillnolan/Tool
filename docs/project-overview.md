# Tool - Project Overview

**Ngày scan:** 2026-04-20  
**Revalidated:** 2026-04-20  
**Phân loại:** Monolith / Single-part Flutter application  
**Kiến trúc:** Desktop-first visual workflow builder (MVC)

## Executive Summary

`Tool` là một ứng dụng Flutter Desktop chuyên nghiệp dùng để xây dựng các pipeline media và tự động hóa thông qua hệ thống node-graph. Người dùng có thể kéo thả các node chức năng để tạo ra các luồng xử lý nội dung từ văn bản đến media (ảnh, video) và xuất bản lên các mạng xã hội.

Ứng dụng hiện tại đã hỗ trợ đầy đủ các tính năng của một trình biên tập workflow:
- **Canvas mượt mà:** Đạt 60 FPS ngay cả với đồ thị phức tạp.
- **Danh mục Node phong phú:** Bao gồm các nhóm Nhập dữ liệu (Prompt), Tạo nội dung (AI Gemini, Image/Video Gen), Điều khiển luồng (AWAIT), và Xuất bản (POST).
- **Tương tác chuyên nghiệp:** Hỗ trợ kéo thả, nối dây có kiểm tra kiểu dữ liệu, zoom/pan viewport và culling hiệu suất cao.

## Phạm vi hiện tại

### Những gì đã có

### Những gì chưa có (Kế hoạch tiếp theo)
- **Cấu hình Desktop native:** Ép full-screen, không đổi kích thước qua `window_manager`.
- **Theme Synthwave:** Giao diện Neon hiện đại được ánh xạ từ VS Code palette.
- **Persistence (Lưu trữ):** Chức năng lưu workflow ra file JSON đang ở mức khung giao diện.
- **Undo/Redo:** Đã có trong danh mục chức năng của PRD nhưng cần triển khai sâu vào controller.

## Phân loại dự án

| Hạng mục | Giá trị |
| --- | --- |
| Repository type | Monolith |
| Project type | Flutter App (Desktop-first) |
| Ngôn ngữ | Dart 3.11+ |
| Runner chính | Windows, macOS |

## Technology Stack

| Thành phần | Công nghệ | Ghi chú |
| --- | --- | --- |
| Framework | Flutter | Bản phát hành ổn định nhất |
| Window Manager | `window_manager` | Kiểm soát trạng thái cửa sổ Desktop |
| Math & Viewport | `vector_math` | Xử lý các phép tính tọa độ trong Canvas |
| Typography | `google_fonts` | Plus Jakarta Sans (Shell) & Space Grotesk (Title) |
| Linting | `flutter_lints` | Tuân thủ các tiêu chuẩn code sạch của Flutter |

## Lệnh phát triển chính

```bash
# Lấy thư viện
flutter pub get

# Kiểm tra code
flutter analyze

# Chạy kiểm thử
flutter test

# Chạy ứng dụng trên Windows
flutter run -d windows
```
