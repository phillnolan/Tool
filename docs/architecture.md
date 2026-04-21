# Tool - Architecture Documentation

**Ngày scan:** 2026-04-20  
**Trạng thái:** Monolith Flutter Application

## 1. Executive Summary
Kiến trúc của `Tool` được thiết kế tập trung vào tính tương tác trực quan cao trên nền tảng Desktop. Hệ thống sử dụng mẫu MVC nhẹ để tách biệt logic xử lý đồ thị (Graph) khỏi các thành phần hiển thị, đảm bảo khả năng mở rộng dễ dàng khi có thêm các nhóm node mới.

## 2. Technology Stack
- **UI:** Flutter Material 3
- **Engine:** `InteractiveViewer` cho zoom/pan, `CustomPainter` cho rendering đường nối và lưới.
- **Window Management:** `window_manager` cho native desktop control.
- **Math:** `vector_math` cho xử lý viewport culling.

