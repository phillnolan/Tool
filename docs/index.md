# Tool Documentation Index

**Loại dự án:** Monolith Flutter Desktop App  
**Ngôn ngữ chính:** Dart / Flutter  
**Kiến trúc:** Lightweight MVC (Models-Controller-Views)  
**Cập nhật lần cuối:** 2026-04-20 (Exhaustive Scan)

## 📋 Tổng quan nhanh
`Tool` là trình biên tập workflow trực quan dành cho Desktop, hỗ trợ xây dựng các pipeline media phức tạp tích hợp AI. Hệ thống mới được nâng cấp với các năng lực điều khiển luồng và xuất bản mạng xã hội.

## 🚀 Tài liệu dự án
- [PRD](./prd.md) - Tổng quan, ngữ cảnh cho dự án.
- [Project Overview](./project-overview.md) - Mục tiêu, phạm vi và ngăn xếp công nghệ.
- [Rule Patterns](./rule-patterns.md) - Các quy ước, mẫu thiết kế và checklist phát triển.
- [Theme Reference](./synthwave-84-theme-rule.md) - Hướng dẫn về bảng màu và theme Synthwave.
- [Theme Node Reference](./workflow-node-synthwave-84-spec.md) - Hướng dẫn về theme và các node trong dự án.
- [Design](./UI/) - Các hình ảnh tham khảo về UI cho dự án.
- [Context7](./use-context7.md) - Cách sử dụng context7.
- [List Node](./node.md) - Danh sách các node.

## 🛠 Hướng dẫn vận hành

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

## 🤖 Thông tin cho AI Agent
- Tuân thủ nghiêm ngặt **Rule Patterns** trước khi thực hiện bất kỳ thay đổi mã nguồn nào.
- Luôn chọn ít nhất một Flutter skill chuyên biệt (`bloc`, `provider`, `testing`, v.v.) khi sửa code.

## 📈 Lộ trình phát triển (Roadmap)
1. **Hoàn thiện:** Tích hợp API thực tế cho Gemini và fal.ai.
2. **Nâng cấp:** Triển khai hệ thống Persistence (Lưu/Mở JSON thật).
3. **Mở rộng:** Hỗ trợ Undo/Redo sâu vào Controller.
