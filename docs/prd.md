---
stepsCompleted: [step-01-init, step-02-discovery, step-02b-vision, step-02c-executive-summary, step-03-success, step-04-journeys, step-05-domain, step-06-innovation, step-07-project-type, step-08-scoping, step-09-functional, step-10-nonfunctional, step-11-polish]
inputDocuments: [D:\Tool\_bmad-output\project-context.md, D:\Tool\docs\project-overview.md, D:\Tool\docs\source-tree-analysis.md, D:\Tool\docs\rule-patterns.md, D:\Tool\docs\vscode-theme-reference.md, D:\Tool\docs\index.md]
documentCounts:
  briefCount: 0
  researchCount: 0
  projectDocsCount: 6
classification:
  projectType: desktop_app
  domain: media_production
  complexity: high
  projectContext: brownfield
workflowType: 'prd'
---

# Product Requirements Document - Tool (Final)

**Author:** Nguyên  
**Date:** 2026-04-20

## Executive Summary

**Tool** là một nền tảng sáng tạo nội dung media chuyên nghiệp trên desktop, được thiết kế để chuyển đổi các quy trình phức tạp thành trải nghiệm kéo thả trực quan và hiệu suất cao. Sản phẩm giải quyết rào cản giữa ý tưởng sáng tạo và triển khai kỹ thuật bằng hệ thống workflow node-based mạnh mẽ, tích hợp các mô hình AI thực thụ (Gemini, fal.ai) trực tiếp vào luồng sản xuất. Với canvas được tối ưu hóa cho quy mô lớn và khả năng lưu trữ workflow, **Tool** giúp người sáng tạo nội dung hiện thực hóa tầm nhìn nghệ thuật mà không bị giới hạn bởi hiệu suất công cụ hay sự phức tạp của hạ tầng AI.

### What Makes This Special

- **Hiệu suất Canvas cực cao:** Duy trì 60 FPS trong môi trường desktop native cho các đồ thị node phức tạp.
- **Tích hợp AI thực thụ:** Khả năng kết nối và vận hành các mô hình AI trực tiếp trong pipeline, mang lại kết quả thực tế cho quy trình sản xuất media.
- **Lưu trữ & Tái sử dụng:** Hệ thống persistence cho phép quản lý, lưu trữ và chia sẻ các workflow phức tạp dưới dạng JSON/YAML.

---

## Success Criteria

### User Success
- **Sáng tạo liền mạch:** Người dùng hoàn thành pipeline từ Text đến Media hoàn chỉnh mà không cần rời khỏi ứng dụng.
- **An tâm tuyệt đối:** Không mất dữ liệu nhờ cơ chế Auto-save và hệ thống Undo/Redo tin cậy.
- **Tính di động:** Workflow dễ dàng chia sẻ giữa những người sáng tạo dưới dạng tệp nhẹ.

### Technical Success
- **Frame Rate:** Duy trì ổn định **60 FPS** với **200+ nodes** hiển thị đồng thời.
- **Interaction Latency:** Độ trễ tương tác (kéo thả, nối dây) duy trì **dưới 16ms**.
- **API Resilience:** Vận hành ổn định các kết nối Google Gemini và fal.ai, xử lý tốt các trạng thái chờ và lỗi.
- **State Integrity:** Hệ thống Undo/Redo và Auto-save đảm bảo tính nhất quán của dữ liệu workflow.

### Measurable Outcomes
- Tải workflow 200 nodes trong < 2 giây.
- 100% thay đổi thuộc tính được Auto-save thành công vào tệp local.
- Hệ thống Undo hỗ trợ ít nhất 20 thao tác gần nhất.

---

## User Journeys

### Alex - Nhà sáng tạo nội dung (The Visionary)
Alex cần tạo video quảng cáo ngắn nhưng thiếu footage. Alex mở Tool, dùng node **Gemini** viết kịch bản, nối sang node **fal.ai** để tạo video. Nhờ canvas 60 FPS và tính năng Undo, Alex thử nghiệm nhiều phương án mượt mà và hoàn thành bản thảo video chất lượng cao trong 10 phút.

### Minh - Kiến trúc sư Workflow (The Optimizer)
Minh xây dựng quy trình xử lý ảnh hàng loạt cho team marketing với hơn **200 nodes**. Dù đồ thị dày đặc, thao tác kéo thả vẫn phản hồi tức thì (<16ms). Minh xác thực logic kết nối, lưu workflow thành file JSON để chia sẻ cho team sử dụng đồng bộ.

### Resilience Path - Khôi phục lỗi API
Khi API fal.ai gặp lỗi 503, node tương ứng hiển thị trạng thái lỗi rõ ràng và cung cấp tùy chọn retry. Nhờ **Auto-save**, prompt mới nhất của người dùng được bảo vệ, cho phép tiếp tục pipeline ngay khi kết nối phục hồi mà không phải dựng lại đồ thị.

---

## Functional Requirements

### 1. Quản lý Canvas & Workflow
- **FR1**: Người dùng có thể tạo không gian làm việc vô hạn, kéo thả node và kết nối ports.
- **FR2**: Hệ thống tự động kiểm tra tính tương thích dữ liệu giữa các cổng khi nối dây.
- **FR3**: Người dùng có thể hoàn tác (undo) và làm lại (redo) các thao tác cấu trúc và thuộc tính.

### 2. Tích hợp AI
- **FR4**: Hệ thống gửi yêu cầu và nhận phản hồi từ Google Gemini API và fal.ai API.
- **FR5**: Hệ thống hiển thị kết quả media (văn bản, ảnh, video) trực tiếp trên node tương ứng.
- **FR6**: Người dùng có thể xem trước (preview) media và điều chỉnh tham số AI trên node.

### 3. Quản lý Dữ liệu
- **FR7**: Người dùng có thể Lưu/Mở workflow định dạng JSON/YAML cục bộ.
- **FR8**: Hệ thống tự động lưu trạng thái workflow định kỳ.
- **FR9**: Người dùng có thể quản lý và lưu trữ API Key an toàn trong ứng dụng.

---

## Non-Functional Requirements

### 1. Performance
- Duy trì **60 FPS** và độ trễ **<16ms** cho workflow 200+ nodes trên Windows/macOS.
- Ứng dụng khởi động và sẵn sàng thao tác trong < 3 giây.
- Xử lý các tác vụ API AI bất đồng bộ, không gây nghẽn UI (Main Thread).

### 2. Security & Reliability
- Mã hóa và lưu trữ API Key bằng cơ chế bảo mật của hệ điều hành (Keychain/Credential Manager).
- Auto-save với chu kỳ tối đa 30 giây để giảm thiểu mất mát dữ liệu.
- Cơ chế retry thông minh và thông báo lỗi chi tiết cho các dịch vụ API bên thứ ba.

---

## Project Scoping & Roadmap

### MVP (Phase 1)
- Canvas hiệu suất cao (60 FPS/16ms), Node Gemini & fal.ai cơ bản.
- Lưu/Mở JSON, Auto-save và chức năng Undo cơ bản.

### Growth (Phase 2)
- Node AI nâng cao (Upscale, Inpainting), Thư viện quản lý workflow, Undo/Redo toàn diện.

### Vision (Phase 3)
- GPU deep acceleration, Đồng bộ đám mây, Trợ lý AI gợi ý xây dựng workflow.
